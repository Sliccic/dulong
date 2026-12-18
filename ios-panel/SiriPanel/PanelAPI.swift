import Foundation

enum PanelAPIError: LocalizedError {
    case mitmNotActive
    case badResponse(String)
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .mitmNotActive:
            return "未检测到代理工具拦截。\n请确认 Surge / Loon / Quantumult X / Stash 已开启，已安装模块，且已信任 oauth2-open.qianwen.com 的 MITM 证书。"
        case .badResponse(let msg):
            return msg
        case .apiError(let msg):
            return msg
        }
    }
}

private final class RedirectCaptureDelegate: NSObject, URLSessionTaskDelegate {
    var capturedLocation: URL?

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping (URLRequest?) -> Void
    ) {
        capturedLocation = request.url
        completionHandler(nil)
    }
}

actor PanelAPI {
    private let entryURL = URL(string: "https://oauth2-open.qianwen.com/gateway/oauth/banned")!
    private let apiBase = "https://oauth2-open.qianwen.com/siri-llm/api/"
    private var token: String?

    private let decoder = JSONDecoder()

    func fetchToken() async throws -> String {
        let delegate = RedirectCaptureDelegate()
        let config = URLSessionConfiguration.ephemeral
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.timeoutIntervalForRequest = 15
        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }

        var request = URLRequest(url: entryURL)
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (_, response) = try await session.data(for: request)
        let http = response as? HTTPURLResponse
        let headerLocation = http?.value(forHTTPHeaderField: "Location").flatMap { URL(string: $0, relativeTo: entryURL)?.absoluteURL }
        let targetURL = delegate.capturedLocation ?? headerLocation ?? http?.url
        guard let url = targetURL,
              url.path.hasPrefix("/siri-llm/"),
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let issued = components.queryItems?.first(where: { $0.name == "t" })?.value,
              !issued.isEmpty else {
            throw PanelAPIError.mitmNotActive
        }
        self.token = issued
        return issued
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
                throw PanelAPIError.mitmNotActive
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
