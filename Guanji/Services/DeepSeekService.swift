import Foundation

// MARK: - DeepSeek API 服务（兼容 OpenAI chat/completions 格式）
final class DeepSeekService {
    static let shared = DeepSeekService()
    private init() {}

    private let baseURL = "https://api.deepseek.com/v1/chat/completions"

    enum APIError: LocalizedError {
        case noKey
        case badStatus(Int, String)
        case noContent
        case network(String)

        var errorDescription: String? {
            switch self {
            case .noKey: return "尚未填写 DeepSeek API Key，请在「我的 → 设置」中填入。"
            case .badStatus(let code, let msg): return "接口返回 \(code)：\(msg)"
            case .noContent: return "AI 未返回内容，请重试。"
            case .network(let m): return "网络错误：\(m)"
            }
        }
    }

    /// 构建请求体
    private func buildRequest(system: String, user: String, model: String, stream: Bool, key: String) throws -> URLRequest {
        guard !key.trimmingCharacters(in: .whitespaces).isEmpty else { throw APIError.noKey }
        guard let url = URL(string: baseURL) else { throw APIError.network("无效地址") }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": user]
            ],
            "stream": stream,
            "temperature": 0.75,
            "max_tokens": 3000
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        return req
    }

    /// 非流式请求（一次性返回完整文本）
    func complete(system: String, user: String, model: String, key: String) async throws -> String {
        let req = try buildRequest(system: system, user: user, model: model, stream: false, key: key)
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw APIError.noContent }
        if http.statusCode != 200 {
            let msg = String(data: data, encoding: .utf8) ?? "未知错误"
            throw APIError.badStatus(http.statusCode, String(msg.prefix(200)))
        }
        let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let choices = obj?["choices"] as? [[String: Any]]
        let message = choices?.first?["message"] as? [String: Any]
        let content = message?["content"] as? String
        guard let text = content, !text.isEmpty else { throw APIError.noContent }
        return text
    }

    /// 流式请求：逐块 yield 文本，实现打字机效果
    func stream(system: String, user: String, model: String, key: String) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            Task {
                do {
                    let req = try buildRequest(system: system, user: user, model: model, stream: true, key: key)
                    let (bytes, resp) = try await URLSession.shared.bytes(for: req)
                    guard let http = resp as? HTTPURLResponse else { throw APIError.noContent }
                    if http.statusCode != 200 {
                        var raw = ""
                        for try await line in bytes.lines { raw += line }
                        throw APIError.badStatus(http.statusCode, String(raw.prefix(200)))
                    }
                    for try await line in bytes.lines {
                        guard line.hasPrefix("data:") else { continue }
                        let payload = String(line.dropFirst(5)).trimmingCharacters(in: .whitespaces)
                        if payload == "[DONE]" { break }
                        guard let d = payload.data(using: .utf8),
                              let json = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                              let choices = json["choices"] as? [[String: Any]],
                              let delta = choices.first?["delta"] as? [String: Any],
                              let content = delta["content"] as? String else { continue }
                        continuation.yield(content)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
}
