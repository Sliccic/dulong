import Foundation

enum PanelAPIError: LocalizedError {
    case mitmNotActive(String)
    case badResponse(String)
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .mitmNotActive(let detail):
            return "未检测到代理工具拦截。\n请确认 Surge / Loon / Quantumult X / Stash 已开启，已安装模块，且已信任 oauth2-open.qianwen.com 的 MITM 证书。\n\n诊断信息：\n\(detail)"
        case .badResponse(let msg):
            return msg
        case .apiError(let msg):
            return msg
        }
    }
}

actor PanelAPI {
    private let entryURL = URL(string: "https://oauth2-open.qianwen.com/gateway/oauth/banned")!
    private let apiBase = "https://oauth2-open.qianwen.com/siri-llm/api/"
    private let browserUA = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"
    private var token: String?

    private let decoder = JSONDecoder()

    func fetchToken() async throws -> String {
        var request = URLRequest(url: entryURL)
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 15
        request.setValue(browserUA, forHTTPHeaderField: "User-Agent")
        request.setValue("text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8", forHTTPHeaderField: "Accept")

        let (data, response) = try await URLSession.shared.data(for: request)
        let http = response as? HTTPURLResponse
        let headerLocation = http?.value(forHTTPHeaderField: "Location").flatMap { URL(string: $0, relativeTo: entryURL)?.absoluteURL }
        let targetURL = headerLocation ?? http?.url ?? response.url

        if let url = targetURL,
           (url.path == "/siri-llm" || url.path.hasPrefix("/siri-llm/")),
           let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let issued = components.queryItems?.first(where: { $0.name == "t" })?.value,
           !issued.isEmpty {
            self.token = issued
            return issued
        }

        let status = http?.statusCode ?? -1
        let finalUrl = targetURL?.absoluteString ?? "无"
        let loc = http?.value(forHTTPHeaderField: "Location") ?? "无"
        let ctype = http?.value(forHTTPHeaderField: "Content-Type") ?? "无"
        let snippet = String(data: data.prefix(120), encoding: .utf8)?
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ") ?? ""
        let detail = "HTTP \(status)\nURL: \(finalUrl)\nLocation: \(loc)\nType: \(ctype)\nBody: \(snippet)"
        throw PanelAPIError.mitmNotActive(detail)
    }

    func call<T: Decodable>(_ action: String, body: [String: Any] = [:], allowRetry: Bool = true) async throws -> T {
        let currentToken: String
        if let existing = token {
            currentToken = existing
        } else {
            currentToken = try await fetchToken()
        }

        guard let url = URL(string: apiBase + action) else {
            throw PanelAPIError.badResponse("接口地址无效：\(action)")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 60
        request.setValue(browserUA, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(currentToken, forHTTPHeaderField: "X-Siri-Token")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw PanelAPIError.badResponse("网络返回格式异常。")
        }

        if http.statusCode == 401 && allowRetry {
            self.token = nil
            _ = try await fetchToken()
            return try await call(action, body: body, allowRetry: false)
        }

        if http.statusCode >= 400 {
            if let err = try? decoder.decode(ApiErrorResponse.self, from: data),
               let msg = err.error, !msg.isEmpty {
                throw PanelAPIError.apiError(msg)
            }
            if http.statusCode == 404 {
                throw PanelAPIError.mitmNotActive("接口返回 HTTP 404（\(url.absoluteString)）")
            }
            throw PanelAPIError.badResponse("请求失败（HTTP \(http.statusCode)）。")
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw PanelAPIError.badResponse("返回数据解析失败：\(error.localizedDescription)")
        }
    }
}
