import Foundation

/// Supabase Auth (email + password) over REST. Keeps the signed-in session.
enum AuthAPI {
    struct Session: Decodable {
        let accessToken: String
        let refreshToken: String
        let user: User
    }
    struct User: Decodable {
        let id: String
        let email: String?
    }

    enum AuthError: LocalizedError {
        case failed(String)
        var errorDescription: String? {
            switch self { case .failed(let m): m }
        }
    }

    /// Token sent on every database request while signed in.
    nonisolated(unsafe) static var accessToken: String?

    private static let refreshKey = "supabase.refreshToken"
    private static let base = Secrets.supabaseURL.appendingPathComponent("auth/v1")

    static var hasStoredSession: Bool { UserDefaults.standard.string(forKey: refreshKey) != nil }

    static func signIn(email: String, password: String) async throws -> Session {
        try await token(grant: "password", body: ["email": email, "password": password])
    }

    /// Create an account. Needs "Confirm email" turned off in Supabase so it signs in right away.
    static func signUp(email: String, password: String) async throws -> Session {
        var req = URLRequest(url: base.appendingPathComponent("signup"))
        req.httpMethod = "POST"
        req.setValue(Secrets.supabaseKey, forHTTPHeaderField: "apikey")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(["email": email, "password": password])
        let (data, response) = try await URLSession.shared.data(for: req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else { throw AuthError.failed(message(from: data) ?? "Sign-up failed (\(code))") }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let session = try? decoder.decode(Session.self, from: data) else {
            throw AuthError.failed("Account created, but Supabase wants email confirmation. Turn off \"Confirm email\" in Supabase, then sign in.")
        }
        accessToken = session.accessToken
        UserDefaults.standard.set(session.refreshToken, forKey: refreshKey)
        return session
    }

    private static func message(from data: Data) -> String? {
        (try? JSONSerialization.jsonObject(with: data) as? [String: Any])
            .flatMap { $0["error_description"] as? String ?? $0["msg"] as? String ?? $0["message"] as? String }
    }

    /// Restore the last session (app relaunch) or renew an expired access token.
    @discardableResult
    static func refreshStored() async throws -> Session {
        guard let refresh = UserDefaults.standard.string(forKey: refreshKey) else {
            throw AuthError.failed("Not signed in")
        }
        return try await token(grant: "refresh_token", body: ["refresh_token": refresh])
    }

    static func signOut() async {
        if let token = accessToken {
            var req = URLRequest(url: base.appendingPathComponent("logout"))
            req.httpMethod = "POST"
            req.setValue(Secrets.supabaseKey, forHTTPHeaderField: "apikey")
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            _ = try? await URLSession.shared.data(for: req)
        }
        accessToken = nil
        UserDefaults.standard.removeObject(forKey: refreshKey)
    }

    private static func token(grant: String, body: [String: String]) async throws -> Session {
        var components = URLComponents(url: base.appendingPathComponent("token"), resolvingAgainstBaseURL: false)!
        components.queryItems = [.init(name: "grant_type", value: grant)]
        var req = URLRequest(url: components.url!)
        req.httpMethod = "POST"
        req.setValue(Secrets.supabaseKey, forHTTPHeaderField: "apikey")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await URLSession.shared.data(for: req)
        let code = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(code) else {
            throw AuthError.failed(message(from: data) ?? "Sign-in failed (\(code))")
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let session = try decoder.decode(Session.self, from: data)
        accessToken = session.accessToken
        UserDefaults.standard.set(session.refreshToken, forKey: refreshKey)
        return session
    }
}
