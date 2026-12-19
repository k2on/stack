// The SwiftUI shell's side of the core: the only Swift that touches the C functions (core.h) or bytes.
// Read into the generated Swift by core.nim, after the app's Model.

/// Reads the binary format (see data): varints, zigzag ints, length-prefixed UTF-8, lists, and models' fields in
/// order. It reads the core's bytes in place, copying only strings out.
struct Reader {
    private let bytes: UnsafeRawBufferPointer
    private var at = 0

    init(_ bytes: UnsafeRawBufferPointer) { self.bytes = bytes }

    private mutating func byte() -> UInt8 {
        guard at < bytes.count else { return 0 }
        defer { at += 1 }
        return bytes[at]
    }

    mutating func varint() -> UInt64 {
        var result: UInt64 = 0
        var shift: UInt64 = 0
        while shift < 64 {
            let b = byte()
            result |= UInt64(b & 0x7f) << shift
            if b & 0x80 == 0 { break }
            shift += 7
        }
        return result
    }

    mutating func int() -> Int {
        let z = varint()
        return Int(truncatingIfNeeded: Int64(bitPattern: z >> 1) ^ -Int64(bitPattern: z & 1))
    }

    mutating func bool() -> Bool { byte() != 0 }

    /// A length in points, from an int; Int.max (ui's infinity) is .infinity.
    mutating func length() -> CGFloat {
        let i = int()
        return i == Int.max ? .infinity : CGFloat(i)
    }

    mutating func string() -> String {
        let n = Int(clamping: min(varint(), UInt64(bytes.count - at)))
        defer { at += n }
        return String(decoding: UnsafeRawBufferPointer(rebasing: bytes[at ..< at + n]), as: UTF8.self)
    }

    mutating func list<T>(_ item: (inout Reader) -> T) -> [T] {
        let n = Int(clamping: min(varint(), UInt64(bytes.count - at)))
        var items: [T] = []
        items.reserveCapacity(n)
        for _ in 0 ..< n { items.append(item(&self)) }
        return items
    }
}

/// A message for the core: facts to record, each an entity, an attribute and a value.
struct Msg {
    enum Value {
        case string(String), int(Int), bool(Bool)
    }

    var facts: [(entity: UInt64, attribute: String, value: Value)] = []

    /// The message that sets an attribute of the app (entity 0).
    static func set(_ attribute: String, _ value: String) -> Msg {
        Msg(facts: [(0, attribute, .string(value))])
    }

    /// The message in the binary format.
    var bytes: [UInt8] {
        var w: [UInt8] = []
        w.varint(UInt64(facts.count))
        for f in facts {
            w.varint(f.entity)
            w.string(f.attribute)
            switch f.value {
            case .string(let s): w.append(0); w.string(s)
            case .int(let i): w.append(1); w.varint(UInt64(bitPattern: Int64(i) << 1 ^ Int64(i) >> 63))
            case .bool(let b): w.append(2); w.append(b ? 1 : 0)
            }
        }
        return w
    }
}

private extension Array where Element == UInt8 {
    mutating func varint(_ x: UInt64) {
        var x = x
        while x >= 0x80 {
            append(UInt8(truncatingIfNeeded: x) | 0x80)
            x >>= 7
        }
        append(UInt8(x))
    }

    mutating func string(_ s: String) {
        varint(UInt64(s.utf8.count))
        append(contentsOf: s.utf8)
    }
}

/// The core, as the shell sees it: the model to show, and update to send it a message. The model changes only
/// when the core asks the shell to render.
@MainActor @Observable final class Core {
    private(set) var model: Model

    /// The Nim runtime, started the first time a core is made.
    private static let started: Void = NimMain()

    init() {
        _ = Core.started
        model = Core.view()
        applyLaunchFacts()
    }

    /// Sends the core a message, and does what it asks: each request, by its kind (render: show the view model).
    func update(_ msg: Msg) {
        var len = 0
        let bytes = msg.bytes.withUnsafeBufferPointer { core_update($0.baseAddress, $0.count, &len) }
        var r = Reader(UnsafeRawBufferPointer(start: bytes, count: len))
        for kind in r.list({ $0.string() }) {
            switch kind {
            case "render": model = Core.view()
            default: break  // a request this shell doesn't know yet
            }
        }
    }

    private static func view() -> Model {
        var len = 0
        let bytes = core_view(&len)
        var r = Reader(UnsafeRawBufferPointer(start: bytes, count: len))
        return Model(&r)
    }
}
