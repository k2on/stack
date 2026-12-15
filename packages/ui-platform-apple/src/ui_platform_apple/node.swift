// Views as the core gives them, for an app drawn as its views come (see nodes.nim): a view's kind, props, children
// and modifiers, as ui has them, read from data's binary format.

/// A view: what NodeView draws.
struct Node {
    let kind: String
    let props: [(String, String)]
    let children: [Node]
    let modifiers: [NodeModifier]

    init(_ r: inout Reader) {
        kind = r.string()
        props = r.list { (r: inout Reader) in (r.string(), r.string()) }
        children = r.list { (r: inout Reader) in Node(&r) }
        modifiers = r.list { (r: inout Reader) in NodeModifier(&r) }
    }

    /// The value of a prop, or "" if it has none.
    func prop(_ name: String) -> String { props.first { $0.0 == name }?.1 ?? "" }
}

/// A modifier on a view: its name and props.
struct NodeModifier {
    let name: String
    let props: [(String, String)]
    let inherited: Bool

    init(_ r: inout Reader) {
        name = r.string()
        props = r.list { (r: inout Reader) in (r.string(), r.string()) }
        inherited = r.bool()
    }

    func prop(_ name: String) -> String { props.first { $0.0 == name }?.1 ?? "" }
}
