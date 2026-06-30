import Foundation

struct AIService {
    static let proxyURL = "https://openrouter-proxy.shimondeitel.workers.dev/chat"

    static func weeklyInsight(habits: [(name: String, pattern: String, streak: Int)]) async throws -> String {
        guard let url = URL(string: proxyURL) else { throw URLError(.badURL) }

        let summary = habits.map { "\($0.name): last 7 days = \($0.pattern), current streak = \($0.streak)" }.joined(separator: "\n")
        let prompt = """
        You are a behavior coach. Here is a user's habit data for the past week (1 = done, 0 = missed, oldest to newest):
        \(summary)
        In 3 short sentences: identify the single biggest pattern (e.g. a weekday they consistently miss), give one concrete, specific suggestion to fix it, and one encouraging note. No fluff, no headers.
        """

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "model": "anthropic/claude-haiku-4-5",
            "messages": [["role": "user", "content": prompt]]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, _) = try await URLSession.shared.data(for: request)
        if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let choices = json["choices"] as? [[String: Any]],
           let message = choices.first?["message"] as? [String: Any],
           let content = message["content"] as? String {
            return content.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        throw NSError(domain: "AIService", code: -1)
    }
}
