import Foundation

/// Tiny Supabase (PostgREST) client over URLSession. No package dependency.
struct SupabaseAPI {
    enum APIError: LocalizedError {
        case http(Int, String)
        var errorDescription: String? {
            switch self {
            case .http(let code, let body): "Supabase error \(code): \(body)"
            }
        }
    }

    private let base = Secrets.supabaseURL.appendingPathComponent("rest/v1")

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        d.dateDecodingStrategy = .custom { decoder in
            let string = try decoder.singleValueContainer().decode(String.self)
            if let date = parseDate(string) { return date }
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "Bad date \(string)"))
        }
        return d
    }()

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        e.dateEncodingStrategy = .custom { date, encoder in
            var c = encoder.singleValueContainer()
            try c.encode(isoFractional.string(from: date))
        }
        return e
    }()

    private static let isoFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static let isoPlain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    /// Postgres returns microseconds ("...:00.123456+00:00"); trim to milliseconds.
    static func parseDate(_ raw: String) -> Date? {
        var s = raw
        if let dot = s.firstIndex(of: ".") {
            let fracStart = s.index(after: dot)
            let fracEnd = s[fracStart...].firstIndex(where: { !$0.isNumber }) ?? s.endIndex
            let digits = s[fracStart..<fracEnd]
            let ms = String(digits.prefix(3)).padding(toLength: 3, withPad: "0", startingAt: 0)
            s.replaceSubrange(fracStart..<fracEnd, with: ms)
            return isoFractional.date(from: s)
        }
        return isoPlain.date(from: s)
    }

    private func request(_ path: String, query: [URLQueryItem] = [], method: String = "GET",
                         body: Data? = nil, prefer: String = "return=representation",
                         retried: Bool = false) async throws -> Data {
        var components = URLComponents(url: base.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        if !query.isEmpty { components.queryItems = query }
        var req = URLRequest(url: components.url!)
        req.httpMethod = method
        req.setValue(Secrets.supabaseKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(AuthAPI.accessToken ?? Secrets.supabaseKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(prefer, forHTTPHeaderField: "Prefer")
        req.httpBody = body
        let (data, response) = try await URLSession.shared.data(for: req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        // Access tokens last an hour: refresh once and retry.
        if code == 401, !retried, (try? await AuthAPI.refreshStored()) != nil {
            return try await request(path, query: query, method: method, body: body, prefer: prefer, retried: true)
        }
        guard (200..<300).contains(code) else {
            throw APIError.http(code, String(data: data, encoding: .utf8) ?? "")
        }
        return data
    }

    static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        try decoder.decode(type, from: data)
    }

    // MARK: Technicians

    func fetchTechnicians() async throws -> [Technician] {
        let data = try await request("technicians", query: [.init(name: "order", value: "name")])
        return try Self.decoder.decode([Technician].self, from: data)
    }

    /// Add a new person to the staff list (or update them if the email is already there).
    func upsert(_ tech: Technician) async throws -> Technician {
        let data = try await request("technicians", method: "POST", body: try Self.encoder.encode(tech),
                                     prefer: "return=representation,resolution=merge-duplicates")
        return try Self.decoder.decode([Technician].self, from: data)[0]
    }

    func update(_ tech: Technician) async throws -> Technician {
        let data = try await request("technicians",
                                     query: [.init(name: "email", value: "eq.\(tech.email)")],
                                     method: "PATCH", body: try Self.encoder.encode(tech))
        return try Self.decoder.decode([Technician].self, from: data)[0]
    }

    // MARK: Work Orders

    func fetchWorkOrders() async throws -> [WorkOrder] {
        let data = try await request("work_orders", query: [
            .init(name: "is_archived", value: "eq.false"),
            .init(name: "order", value: "created_at.desc"),
        ])
        return try Self.decoder.decode([WorkOrder].self, from: data)
    }

    func insert(_ order: WorkOrder) async throws -> WorkOrder {
        let data = try await request("work_orders", method: "POST", body: try Self.encoder.encode(order))
        return try Self.decoder.decode([WorkOrder].self, from: data)[0]
    }

    func update(_ order: WorkOrder) async throws -> WorkOrder {
        let data = try await request("work_orders",
                                     query: [.init(name: "id", value: "eq.\(order.id.uuidString)")],
                                     method: "PATCH", body: try Self.encoder.encode(order))
        return try Self.decoder.decode([WorkOrder].self, from: data)[0]
    }

    // MARK: Log Entries

    func fetchLog(for orderID: UUID) async throws -> [LogEntry] {
        let data = try await request("log_entries", query: [
            .init(name: "work_order_id", value: "eq.\(orderID.uuidString)"),
            .init(name: "order", value: "created_at.desc"),
        ])
        return try Self.decoder.decode([LogEntry].self, from: data)
    }

    func insert(_ entry: LogEntry) async throws -> LogEntry {
        let data = try await request("log_entries", method: "POST", body: try Self.encoder.encode(entry))
        return try Self.decoder.decode([LogEntry].self, from: data)[0]
    }
}
