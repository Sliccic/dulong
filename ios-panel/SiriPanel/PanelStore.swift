import Foundation
import SwiftUI

enum ModelPickTarget: String, Identifiable {
    case chat
    case image
    var id: String { rawValue }
}

enum ActiveSheet: Identifiable, Equatable {
    case modelPicker(ModelPickTarget)
    case templatePicker

    var id: String {
        switch self {
        case .modelPicker(let target): return "model-\(target.rawValue)"
        case .templatePicker: return "templates"
        }
    }
}

@MainActor
final class PanelStore: ObservableObject {
    @Published var view: PanelView?
    @Published var draft: [String: String] = [:]
    @Published var loading = true
    @Published var loadError: String?
    @Published var saving = false
    @Published var balanceBusy = false
    @Published var testBusy = false
    @Published var testPrompt = ""
    @Published var testResult: TestResponse?
    @Published var drawBusy = false
    @Published var drawPrompt = ""
    @Published var drawResult: DrawResponse?
    @Published var toastMessage: String?
    @Published var toastIsError = false
    @Published var activeSheet: ActiveSheet?

    private let api = PanelAPI()
    private var toastTask: Task<Void, Never>?

    var hasUnsaved: Bool { !draft.isEmpty }
    var unsavedCount: Int { draft.count }

    func showToast(_ message: String, isError: Bool = false) {
        toastTask?.cancel()
        toastMessage = message
        toastIsError = isError
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if !Task.isCancelled {
                toastMessage = nil
            }
        }
    }

    func loadInitial() async {
        guard view == nil else { return }
        await reloadAll()
    }

    func reloadAll() async {
        loading = view == nil
        loadError = nil
        do {
            let loaded: PanelView = try await api.call("state")
            self.view = loaded
            self.loading = false
            if loaded.status.balanceSupported {
                await refreshBalance()
            }
        } catch {
            self.loading = false
            if self.view == nil {
                self.loadError = error.localizedDescription
            } else {
                showToast(error.localizedDescription, isError: true)
            }
        }
    }

    func refreshBalance() async {
        guard let v = view, v.status.balanceSupported else { return }
        balanceBusy = true
        defer { balanceBusy = false }
        do {
            let res: BalanceResponse = try await api.call("balance")
            if res.ok, var current = self.view {
                current.status.balance = res.balance
                if let name = res.accountName {
                    current.status.accountName = name
                }
                self.view = current
            }
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
    }

    func saved(_ name: String) -> String {
        view?.values[name] ?? ""
    }

    func val(_ name: String) -> String {
        if let d = draft[name] { return d }
        return saved(name)
    }

    func isSecret(_ name: String) -> Bool {
        guard let secrets = view?.secrets else { return false }
        return secrets.keys.contains(name)
    }

    func secretInfo(_ name: String) -> SecretInfo? {
        view?.secrets[name] ?? nil
    }

    func edit(_ name: String, _ value: String) {
        if isSecret(name) {
            if value.isEmpty {
                draft.removeValue(forKey: name)
            } else {
                draft[name] = value
            }
        } else {
            if value == saved(name) {
                draft.removeValue(forKey: name)
            } else {
                draft[name] = value
            }
        }
    }

    func clearSecret(_ name: String) {
        draft[name] = ""
    }

    func discard() {
        draft.removeAll()
    }

    func save() async {
        guard !saving, !draft.isEmpty else { return }
        saving = true
        defer { saving = false }
        do {
            let updated: PanelView = try await api.call("save", body: ["set": draft])
            self.view = updated
            self.draft.removeAll()
            showToast("已保存")
            if updated.status.balanceSupported {
                await refreshBalance()
            }
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
    }

    func runTest() async {
        guard !testBusy else { return }
        testBusy = true
        testResult = nil
        defer { testBusy = false }
        do {
            var body: [String: Any] = ["values": draft]
            let trimmed = testPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { body["prompt"] = trimmed }
            let res: TestResponse = try await api.call("test", body: body)
            self.testResult = res
            if let freshState: PanelView = try? await api.call("state") {
                self.view = freshState
            }
        } catch {
            self.testResult = TestResponse(ok: false, label: nil, model: nil, ms: nil, reply: nil, error: error.localizedDescription)
        }
    }

    func runDraw() async {
        guard !drawBusy else { return }
        drawBusy = true
        drawResult = nil
        defer { drawBusy = false }
        do {
            var body: [String: Any] = ["values": draft]
            let trimmed = drawPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { body["prompt"] = trimmed }
            let res: DrawResponse = try await api.call("draw", body: body)
            self.drawResult = res
        } catch {
            self.drawResult = DrawResponse(ok: false, label: nil, model: nil, ms: nil, mime: nil, width: nil, height: nil, size: nil, b64: nil, error: error.localizedDescription)
        }
    }

    func loadModels(target: ModelPickTarget) async throws -> ModelsResponse {
        try await api.call("models", body: ["values": draft, "target": target.rawValue])
    }

    func clearStats() async {
        do {
            let updated: PanelView = try await api.call("clear-stats")
            self.view = updated
            showToast("统计已清除")
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
    }

    func resetToModuleArgs() async {
        do {
            let updated: PanelView = try await api.call("reset")
            self.view = updated
            self.draft.removeAll()
            showToast("已恢复为模块参数")
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
    }

    // MARK: - Providers & Custom Providers

    func customIds() -> [String] {
        val("CustomIds").split(separator: ",").map(String.init).filter { !$0.isEmpty }
    }

    func customField(_ cid: String, _ field: String) -> String {
        "Custom_\(cid)_\(field)"
    }

    func customProviders() -> [CustomProviderItem] {
        customIds().map { cid in
            let format = val(customField(cid, "Format"))
            let resolvedFormat = format.isEmpty ? "openai" : format
            let rawName = val(customField(cid, "Name")).trimmingCharacters(in: .whitespacesAndNewlines)
            return CustomProviderItem(
                id: "custom:\(cid)",
                cid: cid,
                label: rawName.isEmpty ? "未命名服务商" : rawName,
                format: resolvedFormat,
                supportsImage: resolvedFormat == "openai" || resolvedFormat == "responses"
            )
        }
    }

    func providerLabel(for id: String) -> String {
        if let builtin = view?.providers.first(where: { $0.id == id }) {
            return builtin.label
        }
        if let custom = customProviders().first(where: { $0.id == id }) {
            return custom.label
        }
        if id.hasPrefix("custom:") {
            return "已删除的服务商"
        }
        return id
    }

    func providerArgPrefix(for id: String) -> String? {
        if let builtin = view?.providers.first(where: { $0.id == id }) {
            return builtin.arg
        }
        if id.hasPrefix("custom:") {
            let cid = String(id.dropFirst("custom:".count))
            return "Custom_\(cid)_"
        }
        return nil
    }

    func keyName(for providerId: String) -> String? {
        guard let prefix = providerArgPrefix(for: providerId) else { return nil }
        return "\(prefix)Key"
    }

    func modelName(for providerId: String) -> String? {
        guard let prefix = providerArgPrefix(for: providerId) else { return nil }
        return "\(prefix)Model"
    }

    func addCustomProvider(from template: TemplateInfo) {
        let maxCustom = view?.limits.custom ?? 20
        let existing = customIds()
        guard existing.count < maxCustom else {
            showToast("最多添加 \(maxCustom) 个自定义服务商。", isError: true)
            return
        }
        let cid = randomCustomId(excluding: Set(existing))
        if var current = view {
            current.secrets.updateValue(nil, forKey: customField(cid, "Key"))
            view = current
        }
        edit("CustomIds", (existing + [cid]).joined(separator: ","))
        edit(customField(cid, "Name"), template.name)
        edit(customField(cid, "Format"), template.format)
        edit(customField(cid, "URL"), template.url)
        edit(customField(cid, "Model"), "")
        edit("Provider", "custom:\(cid)")
    }

    func deleteCustomProvider(cid: String) {
        let next = customIds().filter { $0 != cid }
        edit("CustomIds", next.joined(separator: ","))
        let prefix = "Custom_\(cid)_"
        for field in (view?.customFields ?? ["Name", "Format", "URL", "Key", "Model", "Vision", "UserAgent", "Headers", "Body", "TokensField"]) {
            draft.removeValue(forKey: prefix + field)
        }
        let targetId = "custom:\(cid)"
        if val("Provider") == targetId {
            edit("Provider", view?.providers.first?.id ?? "grok")
        }
        if val("ImageProvider") == targetId {
            edit("ImageProvider", "")
        }
    }

    private func randomCustomId(excluding existing: Set<String>) -> String {
        let chars = Array("abcdefghijklmnopqrstuvwxyz0123456789")
        while true {
            let candidate = String((0..<6).map { _ in chars.randomElement()! })
            if !existing.contains(candidate) { return candidate }
        }
    }

    func chatFormat() -> String {
        let id = val("Provider")
        if id == "relay" {
            let fmt = val("RelayFormat")
            return fmt.isEmpty ? "openai" : fmt
        }
        if id.hasPrefix("custom:") {
            let cid = String(id.dropFirst("custom:".count))
            let fmt = val(customField(cid, "Format"))
            return fmt.isEmpty ? "openai" : fmt
        }
        return id == "claude" ? "anthropic" : "openai"
    }

    func searchCapability() -> (hint: String, exclusive: Bool)? {
        let id = val("Provider")
        let format = chatFormat()
        let model = modelName(for: id).map { val($0) } ?? ""
        if id == "deepseek" {
            return ("只有 deepseek-flash 支持", true)
        }
        if format == "responses" {
            return ("使用 Responses 原生 web_search", false)
        }
        if format == "anthropic" {
            let isGemini = model.range(of: "gemini", options: .caseInsensitive) != nil
            return (isGemini ? "经 Claude 接口触发 Google 搜索" : "使用 Claude 原生 web_search", isGemini)
        }
        return nil
    }

    func searchExclusiveOn() -> Bool {
        guard val("WebSearch") == "1" else { return false }
        return searchCapability()?.exclusive == true
    }

    func overallStatusBadge() -> (text: String, color: Color) {
        guard let v = view else { return ("加载中", .secondary) }
        if !v.config.ok { return ("未配置", .red) }
        let disabled = v.features.filter { !$0.enabled }.count
        if disabled == 0 { return ("运行中", .green) }
        if disabled == v.features.count { return ("已全部关闭", .secondary) }
        return ("部分已关闭", .orange)
    }
}
