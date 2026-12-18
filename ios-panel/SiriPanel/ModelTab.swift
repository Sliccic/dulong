import SwiftUI
import UIKit

struct ModelTab: View {
    @ObservedObject var store: PanelStore

    @State private var pickTarget: ModelPickTarget?
    @State private var showTemplates = false
    @State private var advancedOpen = false
    @State private var deleteCandidateCid: String?

    var body: some View {
        NavigationView {
            Form {
                if let v = store.view {
                    chatSection(v)
                    webSearchSection()
                    testSection()
                    imageSection(v)
                }
            }
            .navigationTitle("模型")
            .sheet(item: $pickTarget) { target in
                ModelPickerSheet(store: store, target: target)
            }
            .sheet(isPresented: $showTemplates) {
                TemplatePickerSheet(store: store)
            }
            .alert("删除这个自定义服务商？", isPresented: Binding(
                get: { deleteCandidateCid != nil },
                set: { if !$0 { deleteCandidateCid = nil } }
            )) {
                Button("取消", role: .cancel) {}
                Button("删除", role: .destructive) {
                    if let cid = deleteCandidateCid {
                        store.deleteCustomProvider(cid: cid)
                    }
                }
            } message: {
                Text("删除后会在点击「保存」时生效。")
            }
        }
        .navigationViewStyle(.stack)
    }

    // MARK: - Chat Provider Section

    @ViewBuilder
    private func chatSection(_ v: PanelView) -> some View {
        let currentId = store.val("Provider")
        let customs = store.customProviders()

        Section {
            Picker("服务商", selection: Binding(
                get: { currentId },
                set: { newVal in
                    if newVal == "__add__" {
                        showTemplates = true
                    } else {
                        store.edit("Provider", newVal)
                    }
                }
            )) {
                ForEach(v.providers) { p in
                    Text(p.label).tag(p.id)
                }
                ForEach(customs) { c in
                    Text(c.label).tag(c.id)
                }
                if currentId.hasPrefix("custom:") && !customs.contains(where: { $0.id == currentId }) {
                    Text("（已删除，请重选）").tag(currentId)
                }
                Text("+ 添加服务商……").tag("__add__")
            }

            if currentId == "relay" {
                relayFields()
            } else if currentId.hasPrefix("custom:") {
                let cid = String(currentId.dropFirst("custom:".count))
                if customs.contains(where: { $0.cid == cid }) {
                    customFields(v, cid: cid)
                }
            } else if let builtin = v.providers.first(where: { $0.id == currentId }) {
                builtinFields(builtin)
            }
        } header: {
            Text("对话模型")
        } footer: {
            Text("对话和视觉智能默认使用这里的服务商与密钥。")
        }
    }

    @ViewBuilder
    private func builtinFields(_ p: ProviderInfo) -> some View {
        let mName = "\(p.arg)Model"
        let kName = "\(p.arg)Key"
        HStack {
            Text("模型")
            TextField(p.model, text: binding(mName))
                .multilineTextAlignment(.trailing)
                .autocapitalization(.none)
                .disableAutocorrection(true)
            Button("选择") { pickTarget = .chat }
                .font(.subheadline)
        }
        secretFieldRow(title: "密钥", name: kName, fallbackPlaceholder: "必填")
    }

    @ViewBuilder
    private func relayFields() -> some View {
        HStack {
            Text("地址")
            TextField("https://example.com/v1", text: binding("RelayURL"))
                .multilineTextAlignment(.trailing)
                .keyboardType(.URL)
                .autocapitalization(.none)
                .disableAutocorrection(true)
        }
        Picker("接口格式", selection: binding("RelayFormat", fallback: "openai")) {
            Text("OpenAI 兼容").tag("openai")
            Text("OpenAI Responses").tag("responses")
            Text("Claude 格式").tag("anthropic")
        }
        HStack {
            Text("模型")
            TextField("必填", text: binding("RelayModel"))
                .multilineTextAlignment(.trailing)
                .autocapitalization(.none)
                .disableAutocorrection(true)
            Button("选择") { pickTarget = .chat }
                .font(.subheadline)
        }
        secretFieldRow(title: "密钥", name: "RelayKey", fallbackPlaceholder: "没有可以留空")
    }

    @ViewBuilder
    private func customFields(_ v: PanelView, cid: String) -> some View {
        let f = { (name: String) in store.customField(cid, name) }
        let format = store.val(f("Format")).isEmpty ? "openai" : store.val(f("Format"))
        let info = v.formats.first(where: { $0.id == format }) ?? v.formats[0]

        HStack {
            Text("名称")
            TextField("给它起个名字", text: binding(f("Name")))
                .multilineTextAlignment(.trailing)
        }
        Picker("接口格式", selection: binding(f("Format"), fallback: "openai")) {
            ForEach(v.formats) { fmt in
                Text(fmt.label).tag(fmt.id)
            }
        }
        HStack {
            Text("地址")
            TextField(info.urlPlaceholder, text: binding(f("URL")))
                .multilineTextAlignment(.trailing)
                .keyboardType(.URL)
                .autocapitalization(.none)
                .disableAutocorrection(true)
        }
        HStack {
            Text(info.modelTitle)
            TextField("必填", text: binding(f("Model")))
                .multilineTextAlignment(.trailing)
                .autocapitalization(.none)
                .disableAutocorrection(true)
            if format != "azure" {
                Button("选择") { pickTarget = .chat }
                    .font(.subheadline)
            }
        }
        secretFieldRow(title: "密钥", name: f("Key"), fallbackPlaceholder: "没有可以留空")

        DisclosureGroup("高级选项", isExpanded: $advancedOpen) {
            Picker("识图能力", selection: binding(f("Vision"), fallback: "auto")) {
                Text("自动（按能识图处理）").tag("auto")
                Text("能识图").tag("yes")
                Text("不能识图").tag("no")
            }
            HStack {
                Text("User-Agent")
                TextField(v.defaults.userAgent, text: binding(f("UserAgent")))
                    .multilineTextAlignment(.trailing)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("额外请求头（一行一个 名称: 值）")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextEditor(text: binding(f("Headers")))
                    .frame(minHeight: 68)
                    .font(.system(.footnote, design: .monospaced))
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("额外请求体参数（JSON 对象）")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextEditor(text: binding(f("Body")))
                    .frame(minHeight: 68)
                    .font(.system(.footnote, design: .monospaced))
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
            if format == "openai" || format == "azure" {
                Picker("回答长度字段", selection: binding(f("TokensField"))) {
                    Text("默认（max_tokens）").tag("")
                    Text("max_tokens").tag("max_tokens")
                    Text("max_completion_tokens").tag("max_completion_tokens")
                }
            }
        }

        Button("删除此服务商", role: .destructive) {
            deleteCandidateCid = cid
        }
    }

    // MARK: - Web Search Section

    @ViewBuilder
    private func webSearchSection() -> some View {
        if let cap = store.searchCapability() {
            Section {
                Toggle("联网搜索", isOn: Binding(
                    get: { store.val("WebSearch") == "1" },
                    set: { store.edit("WebSearch", $0 ? "1" : "0") }
                ))
            } header: {
                Text("联网搜索")
            } footer: {
                let extra = cap.exclusive ? "；开启期间不会调用画图工具。" : "；可与画图同时使用。"
                Text("\(cap.hint)\(extra)")
            }
        }
    }

    // MARK: - Test Section

    private func testSection() -> some View {
        Section {
            TextField("问点什么，不填就问「只回复：pong」", text: $store.testPrompt)
            Button {
                Task { await store.runTest() }
            } label: {
                HStack {
                    Text(store.testBusy ? "正在测试……" : "发送测试")
                    if store.testBusy {
                        Spacer()
                        ProgressView()
                    }
                }
            }
            .disabled(store.testBusy)

            if let res = store.testResult {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(res.ok ? "成功" : "失败")
                            .fontWeight(.semibold)
                            .foregroundColor(res.ok ? .green : .red)
                        if let ms = res.ms {
                            Text(String(format: "%.1f 秒", Double(ms) / 1000.0))
                                .foregroundColor(.secondary)
                        }
                        if let label = res.label, let model = res.model {
                            Text("· \(label) · \(model)")
                                .foregroundColor(.secondary)
                        }
                    }
                    .font(.caption)

                    Text(res.ok ? (res.reply ?? "") : (res.error ?? "测试失败"))
                        .font(.subheadline)
                        .foregroundColor(res.ok ? .primary : .red)
                }
                .padding(.vertical, 4)
            }
        } header: {
            Text("测试连接")
        } footer: {
            Text("直接试用上方未保存的设置。")
        }
    }

    // MARK: - Image Section

    @ViewBuilder
    private func imageSection(_ v: PanelView) -> some View {
        let imgId = store.val("ImageProvider")
        let chatId = store.val("Provider")
        let customs = store.customProviders().filter { $0.supportsImage }
        let imageBuiltins = v.providers.filter { $0.image != nil }

        Section {
            Picker("服务商", selection: binding("ImageProvider")) {
                Text("不画图").tag("")
                ForEach(imageBuiltins) { p in
                    Text(p.label).tag(p.id)
                }
                ForEach(customs) { c in
                    Text(c.label).tag(c.id)
                }
                if imgId.hasPrefix("custom:") && !customs.contains(where: { $0.id == imgId }) {
                    Text("（已删除，请重选）").tag(imgId)
                }
            }

            if !imgId.isEmpty {
                let defaultModel = v.providers.first(where: { $0.id == imgId })?.image?.model ?? ""
                HStack {
                    Text("模型")
                    TextField(defaultModel.isEmpty ? "必填" : defaultModel, text: binding("ImageModel"))
                        .multilineTextAlignment(.trailing)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    Button("选择") { pickTarget = .image }
                        .font(.subheadline)
                }

                let sharedKeyName = store.keyName(for: imgId)
                let sharedInfo = sharedKeyName.flatMap { store.secretInfo($0) }
                let sharedDraft = sharedKeyName.flatMap { store.draft[$0] }
                let label = store.providerLabel(for: imgId)
                let imgFallback: String = {
                    if let draftVal = sharedDraft, !draftVal.isEmpty {
                        return "留空则共用上方所填密钥"
                    }
                    if let info = sharedInfo {
                        return info.hint.isEmpty ? "留空则共用 \(label) 密钥" : "留空则共用 \(label) 密钥（\(info.hint)）"
                    }
                    return "留空则共用对应服务商密钥"
                }()
                secretFieldRow(title: "密钥", name: "ImageKey", fallbackPlaceholder: imgFallback)

                TextField("画什么，不填就画一只小企鹅", text: $store.drawPrompt)

                Button {
                    Task { await store.runDraw() }
                } label: {
                    HStack {
                        Text(store.drawBusy ? "正在等待画图（最多 55 秒）……" : "画一张试试")
                        if store.drawBusy {
                            Spacer()
                            ProgressView()
                        }
                    }
                }
                .disabled(store.drawBusy)

                if let res = store.drawResult {
                    drawResultView(res)
                }
            }
        } header: {
            Text("绘图")
        } footer: {
            let ownKeyActive = (store.secretInfo("ImageKey") != nil && store.draft["ImageKey"] == nil) || !(store.draft["ImageKey"] ?? "").isEmpty
            let keyNote: String = {
                if imgId.isEmpty { return "选一家，就能让 Siri 画图；支持单独设置绘图密钥。" }
                if ownKeyActive { return "已单独设置绘图密钥，不与对话/视觉共用。" }
                if imgId == chatId { return "留空时与对话共用同一把密钥；填了上面的密钥就单独使用。" }
                return "留空时共用 \(store.providerLabel(for: imgId)) 密钥；填了上面的密钥就单独使用。"
            }()
            let searchNote = (!imgId.isEmpty && store.searchExclusiveOn()) ? "联网搜索打开着，这时不能画图。\n" : ""
            Text("\(searchNote)\(keyNote)\n图片要小于 9 MB。")
        }
    }

    @ViewBuilder
    private func drawResultView(_ res: DrawResponse) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(res.ok ? "成功" : "失败")
                    .fontWeight(.semibold)
                    .foregroundColor(res.ok ? .green : .red)
                if let ms = res.ms {
                    Text(String(format: "%.1f 秒", Double(ms) / 1000.0))
                        .foregroundColor(.secondary)
                }
                if let label = res.label, let model = res.model {
                    Text("· \(label) · \(model)")
                        .foregroundColor(.secondary)
                }
                if res.ok, let w = res.width, let h = res.height, let size = res.size {
                    Text("· \(w)×\(h) · \(Int((Double(size) / 1024.0).rounded())) KB")
                        .foregroundColor(.secondary)
                }
            }
            .font(.caption)

            if res.ok, let b64 = res.b64, let data = Data(base64Encoded: b64), let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .cornerRadius(10)
            } else if let err = res.error {
                Text(err)
                    .font(.subheadline)
                    .foregroundColor(.red)
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Helpers

    private func binding(_ name: String, fallback: String = "") -> Binding<String> {
        Binding(
            get: {
                let v = store.val(name)
                return v.isEmpty ? fallback : v
            },
            set: { store.edit(name, $0) }
        )
    }

    @ViewBuilder
    private func secretFieldRow(title: String, name: String, fallbackPlaceholder: String) -> some View {
        let savedInfo = store.secretInfo(name)
        let clearing = store.draft[name] == ""
        let placeholder: String = {
            if clearing { return "保存后会清除" }
            if let info = savedInfo {
                return info.hint.isEmpty ? "已填写" : "已填写 \(info.hint)"
            }
            return fallbackPlaceholder
        }()

        HStack {
            Text(title)
            SecureField(placeholder, text: Binding(
                get: { store.draft[name] ?? "" },
                set: { store.edit(name, $0) }
            ))
            .multilineTextAlignment(.trailing)
            .autocapitalization(.none)
            .disableAutocorrection(true)
        }

        if savedInfo != nil && store.draft[name] == nil {
            Button("清除密钥", role: .destructive) {
                store.clearSecret(name)
            }
            .font(.subheadline)
        }
    }
}

struct ModelPickerSheet: View {
    @ObservedObject var store: PanelStore
    let target: ModelPickTarget
    @Environment(\.dismiss) private var dismiss

    @State private var loading = true
    @State private var errorText: String?
    @State private var models: [String] = []
    @State private var hidden: [String] = []
    @State private var showHidden = false
    @State private var search = ""

    var body: some View {
        NavigationView {
            Group {
                if loading {
                    ProgressView("正在拉取模型列表……")
                } else if let error = errorText {
                    VStack(spacing: 12) {
                        Text(error)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        Button("重试") {
                            Task { await fetchModels() }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else {
                    List {
                        let visible = filtered(models)
                        ForEach(visible, id: \.self) { id in
                            Button(id) {
                                pick(id)
                            }
                        }
                        if !hidden.isEmpty {
                            if showHidden {
                                Section("其它类型（嵌入 / 语音等）") {
                                    ForEach(filtered(hidden), id: \.self) { id in
                                        Button(id) {
                                            pick(id)
                                        }
                                    }
                                }
                            } else {
                                Button("显示其它 \(hidden.count) 个非对话模型") {
                                    showHidden = true
                                }
                                .foregroundColor(.secondary)
                            }
                        }
                    }
                    .searchable(text: $search, prompt: "搜索模型名称")
                }
            }
            .navigationTitle(target == .image ? "选择绘图模型" : "选择对话模型")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .task {
                await fetchModels()
            }
        }
        .navigationViewStyle(.stack)
    }

    private func filtered(_ items: [String]) -> [String] {
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return items }
        return items.filter { $0.localizedCaseInsensitiveContains(q) }
    }

    private func fetchModels() async {
        loading = true
        errorText = nil
        do {
            let res = try await store.loadModels(target: target)
            if res.ok {
                models = res.models ?? []
                hidden = res.hidden ?? []
                if models.isEmpty && !hidden.isEmpty {
                    showHidden = true
                }
            } else {
                errorText = res.error ?? "获取模型列表失败。"
            }
        } catch {
            errorText = error.localizedDescription
        }
        loading = false
    }

    private func pick(_ id: String) {
        if target == .image {
            store.edit("ImageModel", id)
        } else if let name = store.modelName(for: store.val("Provider")) {
            store.edit(name, id)
        }
        dismiss()
    }
}

struct TemplatePickerSheet: View {
    @ObservedObject var store: PanelStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let templates = store.view?.templates ?? []
        let groups = templates.reduce(into: [String]()) { acc, item in
            if !acc.contains(item.group) { acc.append(item.group) }
        }
        return NavigationView {
            List {
                ForEach(groups, id: \.self) { group in
                    Section(group) {
                        ForEach(templates.filter { $0.group == group }) { item in
                            Button {
                                store.addCustomProvider(from: item)
                                dismiss()
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.name)
                                        .foregroundColor(.primary)
                                    if !item.note.isEmpty {
                                        Text(item.note)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("添加服务商")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}
