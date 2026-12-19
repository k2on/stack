// Facts for the running app from outside it, in debug builds: to navigate it and change its state from a script or
// a terminal, as if someone had used it. Read into the generated Swift by core.nim; CoreView starts it. Its requests
// are the protocol every platform's app takes, which a tool's side of is platform/protocol.nim.
//
//   curl localhost:8765 -d '{"a": "router/location", "v": "/spacer"}'        one fact, of the app (entity 0)
//   curl localhost:8765 -d '[{"e": 0, "a": "docs/chosenTheme", "v": "mono"}]' several, as one message
//   curl localhost:8765                                                      the path shown
//   curl -o p.png localhost:8765/screenshot/example?scale=2 -d '...'        a screenshot of a view, after the facts
//                                                                            (its pixels to a point in X-Scale)
//   curl -o p.png localhost:8765/screenshot                                  of the whole window
//   curl localhost:8765/appearance/dark                                      the app dark (or light, or system),
//                                                                            the system's own left as it is
//
// A screenshot is of a view with an accessibility identifier (see .identified), drawn by the app itself, so it
// needs no screen, and is taken once the view's images have loaded and two screenshots 0.1s apart are the same, as
// when an animation is over: a script can send a page's facts and have its screenshot in one request.
//
// It listens on localhost only, on port 8765 or STACK_FACTS_PORT (SIMCTL_CHILD_STACK_FACTS_PORT for a simulator,
// which shares the Mac's localhost), and the app opens with the facts in STACK_FACTS, if any, the same JSON.
// Release builds have none of it.

#if DEBUG
import Network
#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// What the fact server's screenshots need of the views: where those with an identifier are in their window, and how
/// many images are loading (see .identified and ImageLoading).
@MainActor enum Screenshots {
    static var frames: [String: CGRect] = [:]
    static var loading = 0

    /// A screenshot of the view with the identifier, as PNG, and its pixels to a point: scale's on iOS, and on a Mac
    /// its screen's.
    /// nil when the view isn't in a window.
    /// The app drawn dark, light, or as the system is ("system"), without changing the system's.
    static func appearance(_ name: String) -> Bool {
        guard ["dark", "light", "system"].contains(name) else { return false }
        #if os(macOS)
        NSApp.appearance = name == "system" ? nil : NSAppearance(named: name == "dark" ? .darkAqua : .aqua)
        #else
        let style: UIUserInterfaceStyle = name == "dark" ? .dark : name == "light" ? .light : .unspecified
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            for window in scene.windows { window.overrideUserInterfaceStyle = style }
        }
        #endif
        return true
    }

    /// The app in front and its window key, so its controls are drawn as an active window's, not dimmed.
    static func bringToFront() {
        #if os(macOS)
        NSApp.activate(ignoringOtherApps: true)
        (NSApp.mainWindow ?? NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }))?.makeKeyAndOrderFront(nil)
        #endif
    }

    #if os(macOS)
    /// Overlay scroll bars in the view as they are at rest, hidden; a legacy scroll bar, always shown, is left.
    static func hideOverlayScrollers(_ view: NSView) {
        for child in view.subviews {
            if let scroller = child as? NSScroller, scroller.scrollerStyle == .overlay { scroller.alphaValue = 0 }
            hideOverlayScrollers(child)
        }
    }
    #endif

    #if os(macOS)
    /// The screenshot with the arrow pointer drawn over the button tagged with the value (a link to its path), as
    /// where the mouse rests; as it is without one. A Mac's sidebar draws no hover of its own.
    static func pointed(_ image: (png: Data, scale: CGFloat), _ identifier: String, _ value: String) -> (png: Data, scale: CGFloat) {
        guard let target = frames["tag:" + value],
              let source = NSBitmapImageRep(data: image.png)?.cgImage,
              let arrow = NSCursor.arrow.image.cgImage(forProposedRect: nil, context: nil, hints: nil),
              let context = CGContext(data: nil, width: source.width, height: source.height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            print("FactServer: no pointer over \(value)")
            return image
        }
        // the screenshot's top left in SwiftUI's global space, the window's from its top left, and its pixels a point
        let shot = identifier.isEmpty ? nil : frames[identifier]
        let origin = shot?.origin ?? .zero
        let s = image.scale
        let at = CGPoint(x: target.minX + min(target.width / 3, 40) - origin.x, y: target.midY - origin.y)
        let cursor = NSCursor.arrow
        let size = cursor.image.size
        context.draw(source, in: CGRect(x: 0, y: 0, width: source.width, height: source.height))
        // the context's space from its bottom left, in pixels; the arrow's hot spot at the point
        context.draw(arrow, in: CGRect(x: (at.x - cursor.hotSpot.x) * s,
                                       y: CGFloat(source.height) - (at.y - cursor.hotSpot.y + size.height) * s,
                                       width: size.width * s, height: size.height * s))
        guard let drawn = context.makeImage(),
              let png = NSBitmapImageRep(cgImage: drawn).representation(using: .png, properties: [:]) else { return image }
        return (png, image.scale)
    }
    #endif

    /// The page scrolled down by the points, as a reader would: the window's widest scroll view (the page's, not a
    /// sidebar's), from its top, as far as it goes.
    static func scroll(_ points: CGFloat) {
        #if os(macOS)
        guard let window = NSApp.mainWindow ?? NSApp.keyWindow ?? NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }),
              let root = window.contentView?.superview ?? window.contentView else { return }
        var views: [NSScrollView] = []
        func find(_ v: NSView) { for c in v.subviews { if let s = c as? NSScrollView { views.append(s) }; find(c) } }
        find(root)
        guard let page = views.max(by: { $0.frame.width < $1.frame.width }), let document = page.documentView else { return }
        let top = -page.contentInsets.top
        let most = max(top, document.frame.height - page.contentView.bounds.height)
        page.contentView.scroll(to: NSPoint(x: page.contentView.bounds.origin.x, y: min(top + points, most)))
        page.reflectScrolledClipView(page.contentView)
        #else
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        guard let window = windows.first(where: \.isKeyWindow) ?? windows.first else { return }
        var views: [UIScrollView] = []
        func find(_ v: UIView) { for c in v.subviews { if let s = c as? UIScrollView, !s.isHidden, s.window != nil { views.append(s) }; find(c) } }
        find(window)
        guard let page = views.max(by: { $0.bounds.width * $0.bounds.height < $1.bounds.width * $1.bounds.height })
        else { return }
        let top = -page.adjustedContentInset.top
        let most = max(top, page.contentSize.height + page.adjustedContentInset.bottom - page.bounds.height)
        page.setContentOffset(CGPoint(x: page.contentOffset.x, y: min(top + points, most)), animated: false)
        #endif
    }

    /// How far to scroll for a view from top to bottom (in the window) to be in the room between its bars, top to
    /// bottom: down, its bottom a little above the room's, or up, its top a little under the room's; its top
    /// first, if it's taller than the room; nothing if it's in it.
    static func moved(_ minY: CGFloat, _ maxY: CGFloat, _ top: CGFloat, _ bottom: CGFloat) -> CGFloat {
        if minY < top { return minY - top - 16 }
        if maxY > bottom { return min(maxY - bottom + 16, minY - top - 16) }
        return 0
    }

    /// The view with the identifier scrolled into the window, above or below it: the window server has only what's
    /// in the window to take, on a Mac and an iPhone alike, and a page scrolled for one view stays so for the next.
    #if os(macOS)
    /// The window at STACK_WINDOW_SIZE ("900x450", in points), if the app was started with one, and not where it was
    /// last left (a window the user maximized): a tool's screenshots are the same size each time. Its size isn't
    /// saved, so the user's own window is left as it was. (The driver also starts the app ignoring its saved
    /// windows; a window made not restorable would have it open the next time with none.)
    static func sizeWindow() {
        let parts = (ProcessInfo.processInfo.environment["STACK_WINDOW_SIZE"] ?? "").split(separator: "x")
        guard parts.count == 2, let w = Double(parts[0]), let h = Double(parts[1]), w > 0, h > 0,
              let window = NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }) else { return }
        window.setFrameAutosaveName("")
        window.setContentSize(NSSize(width: w, height: h))
        window.center()
    }
    #endif

    @discardableResult static func reveal(_ identifier: String) -> Bool {
        #if os(macOS)
        guard let frame = frames[identifier],
              let window = NSApp.mainWindow ?? NSApp.keyWindow ?? NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }),
              let view = window.contentView,
              let root = window.contentView?.superview ?? window.contentView else { return false }
        var views: [NSScrollView] = []
        func find(_ v: NSView) { for c in v.subviews { if let s = c as? NSScrollView { views.append(s) }; find(c) } }
        find(root)
        guard let page = views.max(by: { $0.frame.width < $1.frame.width }) else { return false }
        let scrolled = page.contentView.bounds.origin.y + page.contentInsets.top
        let by = moved(frame.minY, frame.maxY, page.contentInsets.top, view.bounds.height)
        if by != 0 { scroll(max(0, scrolled + by)) }
        return by != 0
        #else
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        guard let frame = frames[identifier], let window = windows.first(where: \.isKeyWindow) ?? windows.first
        else { return false }
        var views: [UIScrollView] = []
        func find(_ v: UIView) { for c in v.subviews { if let s = c as? UIScrollView, !s.isHidden, s.window != nil { views.append(s) }; find(c) } }
        find(window)
        guard let page = views.max(by: { $0.bounds.width * $0.bounds.height < $1.bounds.width * $1.bounds.height })
        else { return false }
        let scrolled = page.contentOffset.y + page.adjustedContentInset.top
        let top = page.adjustedContentInset.top, bottom = window.bounds.height - page.adjustedContentInset.bottom
        let by = moved(frame.minY, frame.maxY, top, bottom)
        if by != 0 { scroll(max(0, scrolled + by)) }
        return by != 0
        #endif
    }

    /// With no identifier, the screenshot is of the whole window.
    static func screenshot(_ identifier: String, scale: CGFloat) -> (png: Data, scale: CGFloat)? {
        let frame = identifier.isEmpty ? nil : frames[identifier]
        if !identifier.isEmpty {
            guard let frame, frame.width > 0, frame.height > 0 else { return nil }
        }
        #if os(macOS)
        // the window as the window server has it: AppKit's own drawing (cacheDisplay) leaves out SwiftUI's text. An
        // app may screenshot its own windows without asking; the SDK hides the function, which is still there.
        guard let window = NSApp.mainWindow ?? NSApp.keyWindow ?? NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }),
              let view = window.contentView, let screen = window.screen ?? NSScreen.main,
              let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { return nil }
        // the window at rest: a Mac flashes a scroll view's overlay scroll bar for a moment as its window opens
        hideOverlayScrollers(window.contentView?.superview ?? view)
        window.displayIfNeeded()
        typealias Create = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
        let create = unsafeBitCast(symbol, to: Create.self)
        // SwiftUI's global space is the window's, from its top left; the image's, the screen's, from the top left
        let inWindow = frame.map { view.isFlipped ? $0 : CGRect(x: $0.minX, y: view.bounds.height - $0.maxY,
                                                                width: $0.width, height: $0.height) } ?? view.bounds
        let rect = inWindow.intersection(view.bounds).integral
        guard !rect.isEmpty else { return nil }
        // convert takes the view's flip into account itself
        let onScreen = window.convertToScreen(view.convert(rect, to: nil))
        let fromTop = CGRect(x: onScreen.minX, y: screen.frame.maxY - onScreen.maxY, width: rect.width, height: rect.height)
        // kCGWindowListOptionIncludingWindow, kCGWindowImageBoundsIgnoreFraming | kCGWindowImageBestResolution
        guard let image = create(fromTop, 1 << 3, UInt32(window.windowNumber), 1 | 1 << 3)?.takeRetainedValue()
        else { return nil }
        guard let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { return nil }
        return (png, CGFloat(image.width) / rect.width)
        #else
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        guard let window = windows.first(where: \.isKeyWindow) ?? windows.first else { return nil }
        // in to whole pixels: a view in a scroll view may sit between them, and rounding out takes in the one above
        let r = (frame ?? window.bounds).intersection(window.bounds)
        let px = { (v: CGFloat, up: Bool) in (up ? (v * scale).rounded(.up) : (v * scale).rounded(.down)) / scale }
        let rect = CGRect(x: px(r.minX, true), y: px(r.minY, true),
                          width: px(r.maxX, false) - px(r.minX, true), height: px(r.maxY, false) - px(r.minY, true))
        guard !rect.isEmpty else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        let png = UIGraphicsImageRenderer(bounds: rect, format: format).pngData { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        return (png, scale)
        #endif
    }
}

@MainActor enum FactServer {
    private static var listener: NWListener?

    static func start(_ core: Core) {
        guard listener == nil else { return }
        let port = UInt16(ProcessInfo.processInfo.environment["STACK_FACTS_PORT"] ?? "") ?? 8765
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: .ipv4(.loopback), port: NWEndpoint.Port(rawValue: port)!)
        parameters.allowLocalEndpointReuse = true
        guard let l = try? NWListener(using: parameters) else {
            print("FactServer: can't listen on port \(port)")
            return
        }
        l.stateUpdateHandler = { state in
            switch state {
            case .ready: print("FactServer: facts on http://localhost:\(port)")
            case .failed(let error): print("FactServer: \(error)")
            default: break
            }
        }
        l.newConnectionHandler = { connection in
            connection.start(queue: .main)
            MainActor.assumeIsolated { receive(connection, Data(), core) }
        }
        l.start(queue: .main)
        listener = l
    }

    /// Reads one HTTP request, then answers it.
    private static func receive(_ connection: NWConnection, _ received: Data, _ core: Core) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 16) { data, _, done, error in
            MainActor.assumeIsolated {
                var request = received
                if let data { request.append(data) }
                guard let end = request.range(of: Data("\r\n\r\n".utf8)) else {
                    if done || error != nil { connection.cancel() } else { receive(connection, request, core) }
                    return
                }
                let head = String(decoding: request[..<end.lowerBound], as: UTF8.self)
                let length = head.split(separator: "\r\n").compactMap { line -> Int? in
                    let parts = line.split(separator: ":", maxSplits: 1)
                    guard parts.count == 2, parts[0].lowercased() == "content-length" else { return nil }
                    return Int(parts[1].trimmingCharacters(in: .whitespaces))
                }.first ?? 0
                let body = request[end.upperBound...]
                if body.count < length && !done && error == nil {
                    receive(connection, request, core)
                    return
                }
                let answered = answer(Data(body.prefix(length)), core)
                // GET or POST /screenshot/<identifier>?scale=<n>: after the facts, a screenshot of the view;
                // /screenshot, of the whole window; &pointer=<path>, on a Mac, with the pointer over its link;
                // &scroll=<points>, the page scrolled down that far
                let target = head.split(separator: "\r\n").first?.split(separator: " ").dropFirst().first ?? "/"
                // /appearance/<dark|light|system>: the app's own
                if target.hasPrefix("/appearance/") {
                    let ok = Screenshots.appearance(String(target.dropFirst("/appearance/".count)))
                    respond(connection, ok ? "200 OK" : "400 Bad Request", "text/plain; charset=utf-8",
                            Data((ok ? answered.text : "expected /appearance/dark, light or system\n").utf8))
                    return
                }
                guard let url = URLComponents(string: String(target)),
                      url.path == "/screenshot" || url.path.hasPrefix("/screenshot/"), answered.status.hasPrefix("200") else {
                    respond(connection, answered.status, "text/plain; charset=utf-8", Data(answered.text.utf8))
                    return
                }
                let identifier = String(url.path.dropFirst("/screenshot".count).drop { $0 == "/" })
                let scale = url.queryItems?.first { $0.name == "scale" }?.value.flatMap { Double($0) } ?? 2
                Screenshots.bringToFront()
                let pointer = url.queryItems?.first { $0.name == "pointer" }?.value ?? ""
                if let points = url.queryItems?.first(where: { $0.name == "scroll" })?.value.flatMap({ Double($0) }) {
                    Screenshots.scroll(CGFloat(points))
                }
                // a view scrolled into the window for its screenshot, the page put back at its top after, so the
                // next view's page isn't left scrolled (scrolling one back up as its images load can hang it)
                let revealed = !identifier.isEmpty && Screenshots.reveal(identifier)
                screenshot(identifier, scale: CGFloat(scale)) { settled in
                    var image = settled
                    if revealed { Screenshots.scroll(0) }
                    #if os(macOS)
                    if let shot = image, !pointer.isEmpty { image = Screenshots.pointed(shot, identifier, pointer) }
                    #endif
                    if let image {
                        respond(connection, "200 OK", "image/png", image.png,
                                ["X-Scale: \(Int(image.scale.rounded()))"])
                    }
                    else { respond(connection, "404 Not Found", "text/plain; charset=utf-8",
                                   Data((identifier.isEmpty ? "no window\n" : "no view \(identifier) in a window\n").utf8)) }
                }
            }
        }
    }

    /// Sends the facts in the body, if any, and gives the path shown, or what's wrong with the body.
    private static func answer(_ body: Data, _ core: Core) -> (status: String, text: String) {
        if !body.isEmpty {
            switch message(body) {
            case .success(let msg): core.update(msg)
            case .failure(let wrong): return ("400 Bad Request", wrong.text + "\n")
            }
        }
        return ("200 OK", core.model.path + "\n")
    }

    struct Wrong: Error { let text: String }

    /// The facts in a body, or in STACK_FACTS at launch, as one message: a fact, {"a": attribute, "v": value}, or
    /// a list of them.
    static func message(_ body: Data) -> Result<Msg, Wrong> {
        guard let json = try? JSONSerialization.jsonObject(with: body),
              let items = (json as? [[String: Any]]) ?? (json as? [String: Any]).map({ [$0] }) else {
            return .failure(Wrong(text: "expected a fact, {\"a\": attribute, \"v\": value}, or a list of them"))
        }
        var msg = Msg()
        for item in items {
            guard let attribute = item["a"] as? String, let value = value(item["v"]) else {
                return .failure(Wrong(text: "a fact needs \"a\", a string, and \"v\", a string, an int or a bool"))
            }
            let entity = (item["e"] as? NSNumber)?.uint64Value ?? 0
            msg.facts.append((entity, attribute, value))
        }
        return .success(msg)
    }

    private static func value(_ v: Any?) -> Msg.Value? {
        if let s = v as? String { return .string(s) }
        guard let n = v as? NSNumber else { return nil }
        if CFGetTypeID(n) == CFBooleanGetTypeID() { return .bool(n.boolValue) }
        return .int(n.intValue)
    }

    /// The screenshot of the view once it's settled: its images loaded and two screenshots 0.1s apart the same, or
    /// what there is after 10s. Its scale is in the answer's X-Scale.
    private static func screenshot(_ identifier: String, scale: CGFloat, tries: Int = 0, last: Data? = nil,
                                 done: @escaping ((png: Data, scale: CGFloat)?) -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            MainActor.assumeIsolated {
                let image = Screenshots.loading > 0 ? nil : Screenshots.screenshot(identifier, scale: scale)
                if let image, image.png == last {
                    done(image)
                } else if tries >= 100 {
                    done(image ?? Screenshots.screenshot(identifier, scale: scale))
                } else {
                    screenshot(identifier, scale: scale, tries: tries + 1, last: image?.png, done: done)
                }
            }
        }
    }

    private static func respond(_ connection: NWConnection, _ status: String, _ type: String, _ body: Data,
                                _ headers: [String] = []) {
        var response = Data(("HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\n" + headers.map { $0 + "\r\n" }.joined() +
            "Content-Length: \(body.count)\r\nConnection: close\r\n\r\n").utf8)
        response.append(body)
        connection.send(content: response, completion: .contentProcessed { _ in connection.cancel() })
    }
}
#endif

extension Core {
    /// Starts the fact server in a debug build (see FactServer); does nothing in a release build.
    func serveFacts() {
        #if DEBUG
        FactServer.start(self)
        #if os(macOS)
        DispatchQueue.main.async { Screenshots.sizeWindow() }
        #endif
        #endif
    }

    /// In a debug build, the facts in STACK_FACTS, if the app was started with any (SIMCTL_CHILD_STACK_FACTS in a
    /// simulator), before anything is drawn: the app opened as they say, as a tool's screenshot of a window wants
    /// it, since SwiftUI keeps the first split view's toolbar for one that replaces it.
    func applyLaunchFacts() {
        #if DEBUG
        if let facts = ProcessInfo.processInfo.environment["STACK_FACTS"],
           case .success(let msg) = FactServer.message(Data(facts.utf8)) {
            update(msg)
        }
        #endif
    }
}
