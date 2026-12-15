import SwiftUI

/// Shows `fallback` (your compiled-in root view) and, in debug builds, replaces
/// it with each new build pushed by `hotswift` on your laptop.
///
///     WindowGroup {
///         HotReloadView { HotRoot() }
///     }
///
/// In release builds this is just `fallback`: no networking, no code loading.
public struct HotReloadView<Fallback: View>: View {
    private let fallback: Fallback
    #if DEBUG
    @StateObject private var client: HotReloadClient
    #endif

    /// - Parameters:
    ///   - host: laptop address. `nil` finds it over Bonjour (works for the
    ///     Simulator and for a phone on the same Wi-Fi).
    ///   - port: must match `hotswift --port` (default 8899).
    public init(host: String? = nil, port: UInt16 = 8899, @ViewBuilder fallback: () -> Fallback) {
        self.fallback = fallback()
        #if DEBUG
        _client = StateObject(wrappedValue: HotReloadClient(host: host, port: port))
        #endif
    }

    public var body: some View {
        #if DEBUG
        ZStack(alignment: .bottom) {
            if let root = client.root {
                root.id(client.loadCount) // fresh state for each build
            } else {
                fallback
            }
            if let error = client.error {
                ScrollView {
                    Text(error)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
                .frame(maxHeight: 260)
                .background(Color.red.opacity(0.9))
            }
        }
        #else
        fallback
        #endif
    }
}

#if DEBUG
import Network
import Darwin

@MainActor
final class HotReloadClient: ObservableObject {
    @Published private(set) var root: AnyView?
    @Published private(set) var error: String?
    @Published private(set) var loadCount = 0

    private let host: String?
    private let port: UInt16
    private let queue = DispatchQueue(label: "hotswift")
    private var connection: NWConnection?
    private var browser: NWBrowser?

    init(host: String?, port: UInt16) {
        self.host = host
        self.port = port
        start()
    }

    private func start() {
        if let host, let port = NWEndpoint.Port(rawValue: port) {
            connect(to: .hostPort(host: NWEndpoint.Host(host), port: port))
        } else {
            browse()
        }
    }

    private func browse() {
        let browser = NWBrowser(for: .bonjour(type: "_hotswift._tcp", domain: nil), using: .tcp)
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            guard let endpoint = results.first?.endpoint else { return }
            Task { @MainActor in
                guard let self, self.browser != nil else { return }
                self.browser?.cancel()
                self.browser = nil
                self.connect(to: endpoint)
            }
        }
        self.browser = browser
        browser.start(queue: queue)
    }

    private func connect(to endpoint: NWEndpoint) {
        let connection = NWConnection(to: endpoint, using: .tcp)
        connection.stateUpdateHandler = { [weak self] state in
            Task { @MainActor in self?.stateChanged(state, of: connection) }
        }
        self.connection = connection
        connection.start(queue: queue)
        readFrame(from: connection)
    }

    private func stateChanged(_ state: NWConnection.State, of connection: NWConnection) {
        guard connection === self.connection else { return }
        switch state {
        case .ready:
            print("[HotReload] connected to hotswift")
        case .failed, .waiting:
            // Laptop not running or went away: retry shortly.
            connection.cancel()
            self.connection = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.start() }
        default:
            break
        }
    }

    /// Frame: [kind: u8][length: u32 big-endian][payload]. kind 0 = dylib, 1 = error text.
    private nonisolated func readFrame(from connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 5, maximumLength: 5) { [weak self] header, _, _, error in
            guard let header, header.count == 5, error == nil else { return }
            let bytes = [UInt8](header)
            let kind = bytes[0]
            let length = bytes[1...].reduce(0) { $0 << 8 | Int($1) }
            let handle: (Data) -> Void = { body in
                Task { @MainActor in self?.received(kind: kind, body: body) }
                self?.readFrame(from: connection)
            }
            if length == 0 {
                handle(Data())
                return
            }
            connection.receive(minimumIncompleteLength: length, maximumLength: length) { body, _, _, error in
                guard let body, body.count == length, error == nil else { return }
                handle(body)
            }
        }
    }

    private func received(kind: UInt8, body: Data) {
        switch kind {
        case 0: load(body)
        case 1: error = String(decoding: body, as: UTF8.self)
        default: break
        }
    }

    private func load(_ dylib: Data) {
        // Every build gets a new file name: dlopen caches by path, and old
        // builds are never unloaded (unloading Swift code is not safe).
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("hotswift-\(getpid())-\(loadCount + 1).dylib")
        do {
            try dylib.write(to: url)
        } catch {
            self.error = "HotReload: could not write dylib: \(error)"
            return
        }
        guard let handle = dlopen(url.path, RTLD_NOW) else {
            error = "HotReload: dlopen failed: \(String(cString: dlerror()))"
            return
        }
        guard let symbol = dlsym(handle, "hotswift_root") else {
            error = "HotReload: hotswift_root not found in build"
            return
        }
        typealias Entry = @convention(c) () -> UnsafeMutableRawPointer
        let makeRoot = unsafeBitCast(symbol, to: Entry.self)
        let object = Unmanaged<AnyObject>.fromOpaque(makeRoot()).takeRetainedValue()
        guard let view = object as? AnyView else {
            error = "HotReload: build did not return a view"
            return
        }
        loadCount += 1
        root = view
        error = nil
        print("[HotReload] loaded build \(loadCount)")
    }
}
#endif
