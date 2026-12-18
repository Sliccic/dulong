import Foundation

struct PanelView: Codable {
    let ok: Bool
    let version: String?
    var values: [String: String]
    var secrets: [String: SecretInfo?]
    let saved: [String]
    let providers: [ProviderInfo]
    let builtin: BuiltinPrompts
    let limits: LimitsInfo
    let defaults: DefaultsInfo
    let formats: [FormatInfo]
    let customFields: [String]
    let templates: [TemplateInfo]
    let features: [FeatureInfo]
    let stats: StatsInfo
    let history: [HistoryEntry]
    let config: ConfigSummary
    var status: StatusInfo
}

struct SecretInfo: Codable {
    let hint: String
}

struct ProviderInfo: Codable, Identifiable {
    let id: String
    let label: String
    let arg: String
    let model: String
    let relay: Bool
    let balance: Bool
    let image: ImageDefault?
}

struct ImageDefault: Codable {
    let model: String
}

struct BuiltinPrompts: Codable {
    let plain: String
    let draw: String
    let compose: String
    let vision: String
}

struct LimitsInfo: Codable {
    let timeout: TimeoutLimits
    let custom: Int
}

struct TimeoutLimits: Codable {
    let `default`: Int
    let min: Int
    let max: Int
}

struct DefaultsInfo: Codable {
    let userAgent: String
}

struct FormatInfo: Codable, Identifiable {
    let id: String
    let label: String
    let urlPlaceholder: String
    let modelTitle: String
    let note: String
}

struct TemplateInfo: Codable, Identifiable {
    let id: String
    let group: String
    let name: String
    let format: String
    let url: String
    let note: String
}

struct FeatureInfo: Codable, Identifiable {
    let id: String
    let arg: String
    let name: String
    let summary: String
    let on: String
    let off: String
    let basis: String
    let enabled: Bool
}

struct StatsInfo: Codable {
    let ok: Int
    let fail: Int
    let passed: Int
    let total: Int
    let rate: Int?
    let average: String
}

struct HistoryEntry: Codable, Identifiable {
    var id: String { "\(when)-\(feature)-\(kind)-\(seconds)-\(chars)-\(ok)-\(pass)" }
    let when: String
    let feature: String
    let pass: Bool
    let ok: Bool
    let kind: String
    let seconds: String
    let chars: Int
    let label: String
    let model: String
    let error: String
}

struct ConfigSummary: Codable {
    let ok: Bool
    let error: String?
    let label: String?
    let model: String?
    let image: ImageConfigSummary?
}

struct ImageConfigSummary: Codable {
    let ok: Bool
    let label: String?
    let model: String?
    let error: String?
}

struct StatusInfo: Codable {
    let test: String
    let testOk: Bool?
    var balance: String?
    let balanceSupported: Bool
    var accountName: String
}

struct BalanceResponse: Codable {
    let ok: Bool
    let balance: String?
    let accountName: String?
    let error: String?
}

struct TestResponse: Codable {
    let ok: Bool
    let label: String?
    let model: String?
    let ms: Int?
    let reply: String?
    let error: String?
}

struct ModelsResponse: Codable {
    let ok: Bool
    let models: [String]?
    let hidden: [String]?
    let error: String?
}

struct DrawResponse: Codable {
    let ok: Bool
    let label: String?
    let model: String?
    let ms: Int?
    let mime: String?
    let width: Int?
    let height: Int?
    let size: Int?
    let b64: String?
    let error: String?
}

struct ApiErrorResponse: Codable {
    let ok: Bool?
    let error: String?
}

struct CustomProviderItem: Identifiable {
    let id: String // "custom:<cid>"
    let cid: String
    let label: String
    let format: String
    let supportsImage: Bool
}
