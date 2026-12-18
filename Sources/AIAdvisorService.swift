import Foundation

enum AIProviderPreset: String, CaseIterable, Identifiable, Sendable {
    case ollama = "本地 Ollama（免费离线）"
    case deepseek = "DeepSeek"
    case openai = "OpenAI"
    case custom = "自定义 OpenAI 兼容接口"

    var id: String { rawValue }

    var defaultBaseURL: String {
        switch self {
        case .ollama: return "http://127.0.0.1:11434/v1/chat/completions"
        case .deepseek: return "https://api.deepseek.com/v1/chat/completions"
        case .openai: return "https://api.openai.com/v1/chat/completions"
        case .custom: return "https://api.openai.com/v1/chat/completions"
        }
    }

    var defaultModel: String {
        switch self {
        case .ollama: return "qwen2.5:7b"
        case .deepseek: return "deepseek-chat"
        case .openai: return "gpt-4o-mini"
        case .custom: return "gpt-4o-mini"
        }
    }

    var requiresAPIKey: Bool {
        self != .ollama
    }
}

struct AIConfig: Sendable {
    var preset: AIProviderPreset
    var endpointURL: String
    var modelName: String
    var apiKey: String

    private static let presetKey = "clearspark.ai.preset"
    private static let urlKey = "clearspark.ai.url"
    private static let modelKey = "clearspark.ai.model"
    private static let apiKeyKey = "clearspark.ai.apikey"

    static func load() -> AIConfig {
        let defaults = UserDefaults.standard
        let presetRaw = defaults.string(forKey: presetKey) ?? AIProviderPreset.ollama.rawValue
        let preset = AIProviderPreset(rawValue: presetRaw) ?? .ollama
        let url = defaults.string(forKey: urlKey) ?? preset.defaultBaseURL
        let model = defaults.string(forKey: modelKey) ?? preset.defaultModel
        let key = defaults.string(forKey: apiKeyKey) ?? ""
        return AIConfig(preset: preset, endpointURL: url, modelName: model, apiKey: key)
    }

    func save() {
        let defaults = UserDefaults.standard
        defaults.set(preset.rawValue, forKey: Self.presetKey)
        defaults.set(endpointURL, forKey: Self.urlKey)
        defaults.set(modelName, forKey: Self.modelKey)
        defaults.set(apiKey, forKey: Self.apiKeyKey)
    }
}

enum AIAdvisorError: LocalizedError {
    case invalidURL
    case missingAPIKey
    case httpError(Int, String)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "API 地址格式无效，请检查设置。"
        case .missingAPIKey:
            return "当前所选云端服务需要填写 API Key（若想免费本地运行，可切换为「本地 Ollama」）。"
        case let .httpError(code, body):
            let preview = String(body.prefix(180))
            return "请求失败（HTTP \(code)）：\(preview)"
        case .invalidResponse:
            return "未能解析模型返回的内容，请确认接口兼容 OpenAI Chat Completions 格式。"
        }
    }
}

enum AIAdvisorService {
    private struct ChatRequest: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }
        let model: String
        let messages: [Message]
        let temperature: Double
    }

    private struct ChatResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let content: String?
            }
            let message: Message
        }
        let choices: [Choice]
    }

    static func analyze(item: CleanItem, config: AIConfig) async throws -> String {
        let trimmedURL = config.endpointURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmedURL) else {
            throw AIAdvisorError.invalidURL
        }

        let trimmedKey = config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if config.preset.requiresAPIKey && trimmedKey.isEmpty {
            throw AIAdvisorError.missingAPIKey
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 35
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !trimmedKey.isEmpty {
            request.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")
        }

        let systemPrompt = """
        你是 ClearSpark 的 macOS 系统安全清理顾问。你的职责是用简洁、准确、通俗的中文帮助用户判断指定目录是否可以安全移入废纸篓，消除误删焦虑。
        请严格按以下 4 点输出（总字数不超过 220 字）：
        1. 【所属软件/组件】：说明它由谁产生。
        2. 【删除影响】：说明移入废纸篓后是否影响登录态、个人数据或已下载模型。
        3. 【安全评级】：给出「推荐清理 / 谨慎清理 / 不建议清理」之一。
        4. 【一句话建议】：给出最直接的操作建议。
        """

        let userPrompt = """
        请评估以下 macOS 目录：
        - 名称：\(item.name)
        - 路径：\(item.path)
        - 分类：\(item.category.rawValue)
        - 体积：\(item.formattedSize)
        - 本地初步分级：\(item.risk.rawValue)
        """

        let payload = ChatRequest(
            model: config.modelName.trimmingCharacters(in: .whitespacesAndNewlines),
            messages: [
                .init(role: "system", content: systemPrompt),
                .init(role: "user", content: userPrompt),
            ],
            temperature: 0.2
        )
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw AIAdvisorError.invalidResponse
        }
        guard (200 ... 299).contains(http.statusCode) else {
            let errBody = String(data: data, encoding: .utf8) ?? ""
            throw AIAdvisorError.httpError(http.statusCode, errBody)
        }

        let decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
        guard let text = decoded.choices.first?.message.content?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else {
            throw AIAdvisorError.invalidResponse
        }
        return text
    }
}
