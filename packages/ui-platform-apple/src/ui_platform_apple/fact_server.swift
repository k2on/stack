// Facts for the running app from outside it, in debug builds: to navigate it and change its state from a script or
// a terminal, as if someone had used it. Read into the generated Swift by core.nim; CoreView starts it.
//
//   curl localhost:8765 -d '{"a": "router/location", "v": "/spacer"}'        one fact, of the app (entity 0)
//   curl localhost:8765 -d '[{"e": 0, "a": "docs/chosenTheme", "v": "mono"}]' several, as one message
//   curl localhost:8765                                                      the path shown
//
// It listens on localhost only, on port 8765 or STACK_FACTS_PORT (SIMCTL_CHILD_STACK_FACTS_PORT for a simulator,
// which shares the Mac's localhost). Release builds have none of it.

#if DEBUG
import Network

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
                respond(connection, answer(Data(body.prefix(length)), core))
            }
        }
    }

    /// Sends the facts in the body, if any, and gives the path shown, or what's wrong with the body.
    private static func answer(_ body: Data, _ core: Core) -> (status: String, text: String) {
        if !body.isEmpty {
            guard let json = try? JSONSerialization.jsonObject(with: body),
                  let items = (json as? [[String: Any]]) ?? (json as? [String: Any]).map({ [$0] }) else {
                return ("400 Bad Request", "expected a fact, {\"a\": attribute, \"v\": value}, or a list of them\n")
            }
            var msg = Msg()
            for item in items {
                guard let attribute = item["a"] as? String, let value = value(item["v"]) else {
                    return ("400 Bad Request", "a fact needs \"a\", a string, and \"v\", a string, an int or a bool\n")
                }
                let entity = (item["e"] as? NSNumber)?.uint64Value ?? 0
                msg.facts.append((entity, attribute, value))
            }
            core.update(msg)
        }
        return ("200 OK", core.model.path + "\n")
    }

    private static func value(_ v: Any?) -> Msg.Value? {
        if let s = v as? String { return .string(s) }
        guard let n = v as? NSNumber else { return nil }
        if CFGetTypeID(n) == CFBooleanGetTypeID() { return .bool(n.boolValue) }
        return .int(n.intValue)
    }

    private static func respond(_ connection: NWConnection, _ answer: (status: String, text: String)) {
        let response = "HTTP/1.1 \(answer.status)\r\nContent-Type: text/plain; charset=utf-8\r\n" +
            "Content-Length: \(answer.text.utf8.count)\r\nConnection: close\r\n\r\n\(answer.text)"
        connection.send(content: Data(response.utf8), completion: .contentProcessed { _ in connection.cancel() })
    }
}
#endif

extension Core {
    /// Starts the fact server in a debug build (see FactServer); does nothing in a release build.
    func serveFacts() {
        #if DEBUG
        FactServer.start(self)
        #endif
    }
}
