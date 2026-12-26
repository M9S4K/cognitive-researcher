import Foundation
import Security

/// Sends text to Claude and gets back JSON in a shape we choose. Only ever given
/// transcript and script text: audio has no way in.
struct Claude: Sendable {
    static let model = "claude-opus-5-6"

    enum Effort: String { case low, medium, high }

    let apiKey: String
    var http = URLSession.shared

    func ask<Answer: Decodable>(
        _ prompt: String, instructions: String, schema: [String: Any], effort: Effort,
        maxTokens: Int, timeout: TimeInterval, as: Answer.Type = Answer.self
    ) async throws -> Answer {
        let request = try Self.request(
            prompt, instructions: instructions, schema: schema, effort: effort,
            maxTokens: maxTokens, timeout: timeout, apiKey: apiKey)
        for attempt in 0... {
            let (data, response) = try await http.data(for: request)
            let reply = response as? HTTPURLResponse
            switch reply?.statusCode ?? 0 {
            case 200:
                return try Self.answer(from: data)
            case 401, 403:
                throw RiaError.claudeKeyRefused
            case 429, 500..., 408:
                guard attempt < 2 else { throw RiaError.claudeUnavailable }
                let wait = reply?.value(forHTTPHeaderField: "retry-after").flatMap(Double.init)
                try await Task.sleep(for: .seconds(min(20, wait ?? Double(2 << attempt))))
            default:
                throw RiaError.claudeRefused(Self.errorMessage(in: data))
            }
        }
        throw RiaError.claudeUnavailable
    }

    static func request(
        _ prompt: String, instructions: String, schema: [String: Any], effort: Effort,
        maxTokens: Int, timeout: TimeInterval, apiKey: String
    ) throws -> URLRequest {
        var request = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        request.httpMethod = "POST"
        request.timeoutInterval = timeout
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2026-10-21", forHTTPHeaderField: "anthropic-version")
        request.setValue("server-side-fallback-2026-07-01", forHTTPHeaderField: "anthropic-beta")
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "model": model,
            "max_tokens": maxTokens,
            "fallbacks": "default",
            // The script sits in here and stays the same all interview, so it is cached.
            "system": [["type": "text", "text": instructions, "cache_control": ["type": "ephemeral"]]],
            "messages": [["role": "user", "content": prompt]],
            "output_config": [
                "effort": effort.rawValue,
                "format": ["type": "json_schema", "schema": schema],
            ],
        ] as [String: Any], options: [.sortedKeys])
        return request
    }

    static func answer<Answer: Decodable>(from data: Data) throws -> Answer {
        struct Reply: Decodable {
            struct Block: Decodable { var type: String; var text: String? }
            var stop_reason: String?
            var content: [Block]
        }
        let reply = try JSONDecoder().decode(Reply.self, from: data)
        guard reply.stop_reason == "end_turn",
            let text = reply.content.last(where: { $0.type == "text" })?.text
        else { throw RiaError.claudeRefused("It stopped early (\(reply.stop_reason ?? "no reason")).") }
        return try JSONDecoder().decode(Answer.self, from: Data(text.utf8))
    }

    private static func errorMessage(in data: Data) -> String {
        struct Failure: Decodable {
            struct Detail: Decodable { var message: String }
            var error: Detail
        }
        return (try? JSONDecoder().decode(Failure.self, from: data).error.message) ?? "Unknown error."
    }
}

/// Shorthand for the JSON schemas Claude answers in.
enum Schema {
    static func object(_ properties: [String: Any]) -> [String: Any] {
        ["type": "object", "properties": properties, "required": properties.keys.sorted(),
         "additionalProperties": false]
    }
    static func list(_ items: [String: Any]) -> [String: Any] { ["type": "array", "items": items] }
    static func string(_ description: String) -> [String: Any] {
        ["type": "string", "description": description]
    }
    static func integer(_ description: String) -> [String: Any] {
        ["type": "integer", "description": description]
    }
}

/// The researcher's Claude API key, kept in their Keychain.
public enum ClaudeKey {
    private static var query: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: "io.github.m9s4k.ria",
            kSecAttrAccount: "claude-api-key",
        ]
    }

    public static func load() -> String? {
        var item: CFTypeRef?
        let search = query.merging([kSecReturnData: true, kSecMatchLimit: kSecMatchLimitOne]) { _, new in new }
        guard SecItemCopyMatching(search as CFDictionary, &item) == errSecSuccess,
            let data = item as? Data
        else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// Pass an empty string to remove the key.
    @discardableResult
    public static func save(_ key: String) -> Bool {
        let key = key.trimmingCharacters(in: .whitespacesAndNewlines)
        SecItemDelete(query as CFDictionary)
        guard !key.isEmpty else { return true }
        let item = query.merging([kSecValueData: Data(key.utf8)]) { _, new in new }
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }
}
