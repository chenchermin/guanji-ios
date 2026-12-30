import Foundation

// MARK: - DeepSeek API 服务（兼容 OpenAI chat/completions 格式）
final class DeepSeekService {
    static let shared = DeepSeekService()
    private init() {}

    private let baseURL = "https://api.deepseek.com/v1/chat/completions"

    enum APIError: LocalizedError {
        case noKey
        case badStatus(Int)
        case noContent
        case network(String)

        var errorDescription: String? {
            switch self {
            case .noKey:
                return "尚未填写 DeepSeek API Key，请在「我的 → 设置」中填入。"
            case .badStatus(let code):
                switch code {
                case 401: return "API Key 无效或已过期，请在「我的 → 设置」重新填写。"
                case 402: return "DeepSeek 账户余额不足，请充值后再试。"
                case 403: return "当前账户无访问权限，请检查 DeepSeek 控制台。"
                case 429: return "请求过于频繁或触及限额，请稍等片刻再试。"
                case 400: return "请求参数未被接口接受，请切换模型或稍后重试。"
                case 500..<600: return "DeepSeek 服务暂时繁忙（\(code)），请稍后重试。"
                default: return "接口返回异常状态码 \(code)，请稍后重试。"
                }
            case .noContent:
                return "AI 未返回内容，请重试。"
            case .network(let m):
                return "网络异常：\(m)，请检查连接后重试。"
            }
        }
    }

    private func buildRequest(messages: [[String: String]], model: String, stream: Bool, key: String) throws -> URLRequest {
        guard !key.trimmingCharacters(in: .whitespaces).isEmpty else { throw APIError.noKey }
        guard let url = URL(string: baseURL) else { throw APIError.network("无效地址") }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.timeoutInterval = 120
        var body: [String: Any] = [
            "model": model,
            "messages": messages,
            "stream": stream,
            "max_tokens": 3000
        ]
        // deepseek-reasoner 不接受采样温度参数
        if model == "deepseek-chat" { body["temperature"] = 0.75 }
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        return req
    }

    /// 非流式请求
    func complete(system: String, user: String, model: String, key: String) async throws -> String {
        let req = try buildRequest(
            messages: [["role": "system", "content": system], ["role": "user", "content": user]],
            model: model, stream: false, key: key
        )
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw APIError.noContent }
        if http.statusCode != 200 { throw APIError.badStatus(http.statusCode) }
        let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let choices = obj?["choices"] as? [[String: Any]]
        let content = (choices?.first?["message"] as? [String: Any])?["content"] as? String
        guard let text = content, !text.isEmpty else { throw APIError.noContent }
        return text
    }

    /// 连接自检：用极短请求验证 Key 是否有效、余额是否充足
    func testConnection(model: String, key: String) async throws {
        _ = try await complete(system: "你是连接测试助手。", user: "只回复：正常", model: model, key: key)
    }

    /// 多轮流式请求（传入完整 messages 上下文）
    func stream(messages: [[String: String]], model: String, key: String) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let req = try buildRequest(messages: messages, model: model, stream: true, key: key)
                    let (bytes, resp) = try await URLSession.shared.bytes(for: req)
                    guard let http = resp as? HTTPURLResponse else { throw APIError.noContent }
                    if http.statusCode != 200 {
                        for try await _ in bytes.lines {}
                        throw APIError.badStatus(http.statusCode)
                    }
                    for try await line in bytes.lines {
                        if Task.isCancelled { break }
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
                    if Task.isCancelled {
                        continuation.finish()
                    } else {
                        continuation.finish(throwing: error)
                    }
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// 单轮流式请求（兼容简单调用）
    func stream(system: String, user: String, model: String, key: String) -> AsyncThrowingStream<String, Error> {
        stream(
            messages: [["role": "system", "content": system], ["role": "user", "content": user]],
            model: model, key: key
        )
    }
}
