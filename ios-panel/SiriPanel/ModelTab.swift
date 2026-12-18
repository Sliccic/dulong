import SwiftUI
import UIKit

struct ModelTab: View {
    @ObservedObject var store: PanelStore
    @Environment(\.colorScheme) private var scheme

    @State private var advancedOpen = false
    @State private var deleteCandidateCid: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let v = store.view {
                    chatCard(v)
                    if let cap = store.searchCapability() {
                        webSearchCard(cap)
                    }
                    testCard()
                    imageCard(v)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, store.hasUnsaved ? 76 : 24)
            .frame(maxWidth: 740)
            .frame(maxWidth: .infinity)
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

    // MARK: - Chat Model Card

    private func chatCard(_ v: PanelView) -> some View {
        let currentId = store.val("Provider")
        let customs = store.customProviders()

        return GlassCard {
            GlassCardHead(title: "对话模型")
            GlassDivider()

            pickerRow(
                title: "服务商",
                display: store.providerLabel(for: currentId),
                selection: Binding(
                    get: { currentId },
                    set: { newVal in
                        if newVal == "__add__" {
                            withAnimation(.easeOut(duration: 0.2)) {
                                store.activeSheet = .templatePicker
                            }
                        } else {
                            store.edit("Provider", newVal)
                        }
                    }
                )
            ) {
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

            GlassDivider()
            GlassSectionFoot(text: "对话和视觉智能默认使用这里的服务商与密钥。")
        }
    }

    @ViewBuilder
    private func builtinFields(_ p: ProviderInfo) -> some View {
        let mName = "\(p.arg)Model"
        let kName = "\(p.arg)Key"
        GlassDivider()
        textInputRow(title: "模型", name: mName, placeholder: p.model, trailingTitle: "选择") {
            withAnimation(.easeOut(duration: 0.2)) {
                store.activeSheet = .modelPicker(.chat)
            }
        }
        GlassDivider()
        secretFieldRow(title: "密钥", name: kName, fallbackPlaceholder: "必填")
    }

    @ViewBuilder
    private func relayFields() -> some View {
        GlassDivider()
        textInputRow(title: "地址", name: "RelayURL", placeholder: "https://example.com/v1", keyboard: .URL)
        GlassDivider()
        HStack(spacing: 8) {
            Text("接口格式")
                .font(.system(size: 14.5))
                .frame(width: 84, alignment: .leading)
            Picker("接口格式", selection: binding("RelayFormat", fallback: "openai")) {
                Text("OpenAI").tag("openai")
                Text("Responses").tag("responses")
                Text("Claude").tag("anthropic")
            }
            .pickerStyle(.segmented)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
        GlassDivider()
        textInputRow(title: "模型", name: "RelayModel", placeholder: "必填", trailingTitle: "选择") {
            withAnimation(.easeOut(duration: 0.2)) {
                store.activeSheet = .modelPicker(.chat)
            }
        }
        GlassDivider()
        secretFieldRow(title: "密钥", name: "RelayKey", fallbackPlaceholder: "没有可以留空")
    }

    @ViewBuilder
    private func customFields(_ v: PanelView, cid: String) -> some View {
        let f = { (name: String) in store.customField(cid, name) }
        let format = store.val(f("Format")).isEmpty ? "openai" : store.val(f("Format"))
        let info = v.formats.first(where: { $0.id == format }) ?? v.formats[0]

        GlassDivider()
        textInputRow(title: "名称", name: f("Name"), placeholder: "给它起个名字")
        GlassDivider()
        pickerRow(title: "接口格式", display: info.label, selection: binding(f("Format"), fallback: "openai")) {
            ForEach(v.formats) { fmt in
                Text(fmt.label).tag(fmt.id)
            }
        }
        GlassDivider()
        textInputRow(title: "地址", name: f("URL"), placeholder: info.urlPlaceholder, keyboard: .URL)
        GlassDivider()
        textInputRow(
            title: info.modelTitle,
            name: f("Model"),
            placeholder: "必填",
            trailingTitle: format == "azure" ? nil : "选择",
            trailingAction: format == "azure" ? nil : {
                withAnimation(.easeOut(duration: 0.2)) {
                    store.activeSheet = .modelPicker(.chat)
                }
            }
        )
        GlassDivider()
        secretFieldRow(title: "密钥", name: f("Key"), fallbackPlaceholder: "没有可以留空")

        GlassDivider()
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                advancedOpen.toggle()
            }
        } label: {
            HStack {
                Text("高级选项")
                    .font(.system(size: 14.5))
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                    .rotationEffect(.degrees(advancedOpen ? 90 : 0))
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 46)
        }
        .buttonStyle(.plain)

        if advancedOpen {
            GlassDivider()
            let vision = store.val(f("Vision")).isEmpty ? "auto" : store.val(f("Vision"))
            let visionLabel = vision == "yes" ? "能识图" : (vision == "no" ? "不能识图" : "自动（按能识图处理）")
            pickerRow(title: "识图能力", display: visionLabel, selection: binding(f("Vision"), fallback: "auto")) {
                Text("自动（按能识图处理）").tag("auto")
                Text("能识图").tag("yes")
                Text("不能识图").tag("no")
            }

            GlassDivider()
            textInputRow(title: "User-Agent", name: f("UserAgent"), placeholder: v.defaults.userAgent)

            GlassDivider()
            VStack(alignment: .leading, spacing: 6) {
                Text("额外请求头（一行一个 名称: 值）")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(.secondary)
                glassTextArea(text: binding(f("Headers")), placeholder: "HTTP-Referer: https://example.com\nX-Title: Siri", minHeight: 72)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            GlassDivider()
            VStack(alignment: .leading, spacing: 6) {
                Text("额外请求体参数（JSON 对象）")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(.secondary)
                glassTextArea(text: binding(f("Body")), placeholder: "{\"enable_thinking\": false}", minHeight: 72)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            if format == "openai" || format == "azure" {
                GlassDivider()
                let tf = store.val(f("TokensField"))
                pickerRow(title: "回答长度字段", display: tf.isEmpty ? "默认（max_tokens）" : tf, selection: binding(f("TokensField"))) {
                    Text("默认（max_tokens）").tag("")
                    Text("max_tokens").tag("max_tokens")
                    Text("max_completion_tokens").tag("max_completion_tokens")
                }
            }
        }

        GlassDivider()
        HStack {
            GlassSecondaryButton(title: "删除此服务商", danger: true, small: true) {
                deleteCandidateCid = cid
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Web Search Card

    private func webSearchCard(_ cap: (hint: String, exclusive: Bool)) -> some View {
        let extra = cap.exclusive ? "；开启期间不会调用画图工具。" : "；可与画图同时使用。"
        return GlassCard {
            HStack {
                Text("联网搜索")
                    .font(.system(size: 14.5))
                Spacer()
                Toggle("", isOn: Binding(
                    get: { store.val("WebSearch") == "1" },
                    set: { store.edit("WebSearch", $0 ? "1" : "0") }
                ))
                .labelsHidden()
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
            GlassDivider()
            GlassSectionFoot(text: "\(cap.hint)\(extra)")
        }
    }

    // MARK: - Test Card

    private func testCard() -> some View {
        GlassCard {
            GlassCardHead(title: "测试连接", hint: "直接试用上方未保存的设置。")
            GlassDivider()
            VStack(spacing: 10) {
                glassTextArea(text: $store.testPrompt, placeholder: "问点什么，不填就问「只回复：pong」", minHeight: 54)
                GlassPrimaryButton(title: "发送测试", busy: store.testBusy) {
                    Task { await store.runTest() }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)

            if store.testBusy {
                GlassDivider()
                HStack(spacing: 10) {
                    ProgressView()
                    Text("正在等待模型回答，最多 50 秒。")
                        .font(.system(size: 13.5))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            } else if let res = store.testResult {
                GlassDivider()
                let meta = [
                    res.ok ? "成功" : "失败",
                    res.ms.map { String(format: "%.1f 秒", Double($0) / 1000.0) } ?? "",
                    (res.label != nil && res.model != nil) ? "\(res.label!) · \(res.model!)" : ""
                ].filter { !$0.isEmpty }.joined(separator: " · ")

                VStack(alignment: .leading, spacing: 5) {
                    Text(meta)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(res.ok ? ThemePalette.goodFg(scheme) : ThemePalette.badFg(scheme))
                    Text(res.ok ? (res.reply ?? "") : (res.error ?? "测试失败"))
                        .font(.system(size: 14))
                        .foregroundColor(res.ok ? .primary : ThemePalette.badFg(scheme))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            GlassDivider()
            GlassSectionFoot(text: "会带上 Siri 对话的系统提示词。")
        }
    }

    // MARK: - Image Card

    private func imageCard(_ v: PanelView) -> some View {
        let imgId = store.val("ImageProvider")
        let chatId = store.val("Provider")
        let customs = store.customProviders().filter { $0.supportsImage }
        let imageBuiltins = v.providers.filter { $0.image != nil }
        let displayProvider = imgId.isEmpty ? "不画图" : store.providerLabel(for: imgId)
        let ownKeyActive = (store.secretInfo("ImageKey") != nil && store.draft["ImageKey"] == nil) || !(store.draft["ImageKey"] ?? "").isEmpty

        return GlassCard {
            GlassCardHead(title: "绘图")
            GlassDivider()

            pickerRow(title: "服务商", display: displayProvider, selection: binding("ImageProvider")) {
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
                GlassDivider()
                textInputRow(title: "模型", name: "ImageModel", placeholder: defaultModel.isEmpty ? "必填" : defaultModel, trailingTitle: "选择") {
                    withAnimation(.easeOut(duration: 0.2)) {
                        store.activeSheet = .modelPicker(.image)
                    }
                }

                GlassDivider()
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

                GlassDivider()
                VStack(spacing: 10) {
                    glassTextArea(text: $store.drawPrompt, placeholder: "画什么，不填就画一只小企鹅", minHeight: 54)
                    GlassPrimaryButton(title: "画一张试试", busy: store.drawBusy) {
                        Task { await store.runDraw() }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)

                if store.drawBusy {
                    GlassDivider()
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("正在等待画图，最多 55 秒。")
                            .font(.system(size: 13.5))
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                } else if let res = store.drawResult {
                    GlassDivider()
                    drawResultView(res)
                }
            }

            GlassDivider()
            let keyNote: String = {
                if imgId.isEmpty { return "选一家，就能让 Siri 画图；支持单独设置绘图密钥。" }
                if ownKeyActive { return "已单独设置绘图密钥，不与对话/视觉共用。" }
                if imgId == chatId { return "留空时与对话共用同一把密钥；填了上面的密钥就单独使用。" }
                return "留空时共用 \(store.providerLabel(for: imgId)) 密钥；填了上面的密钥就单独使用。"
            }()
            let searchNote = (!imgId.isEmpty && store.searchExclusiveOn()) ? "联网搜索打开着，这时不能画图。\n" : ""
            GlassSectionFoot(text: "\(searchNote)\(keyNote)\n对话模型需要支持工具调用，才能自己决定要不要画图。\n图片要小于 9 MB。")
        }
    }

    @ViewBuilder
    private func drawResultView(_ res: DrawResponse) -> some View {
        let meta = [
            res.ok ? "成功" : "失败",
            res.ms.map { String(format: "%.1f 秒", Double($0) / 1000.0) } ?? "",
            (res.label != nil && res.model != nil) ? "\(res.label!) · \(res.model!)" : "",
            (res.ok && res.width != nil && res.height != nil && res.size != nil)
                ? "\(res.width!)×\(res.height!) · \(Int((Double(res.size!) / 1024.0).rounded())) KB"
                : ""
        ].filter { !$0.isEmpty }.joined(separator: " · ")

        VStack(alignment: .leading, spacing: 8) {
            Text(meta)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(res.ok ? ThemePalette.goodFg(scheme) : ThemePalette.badFg(scheme))

            if res.ok, let b64 = res.b64, let data = Data(base64Encoded: b64), let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            } else if let err = res.error {
                Text(err)
                    .font(.system(size: 14))
                    .foregroundColor(ThemePalette.badFg(scheme))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Glass Row Helpers

    private func binding(_ name: String, fallback: String = "") -> Binding<String> {
        Binding(
            get: {
                let v = store.val(name)
                return v.isEmpty ? fallback : v
            },
            set: { store.edit(name, $0) }
        )
    }

    private func pickerRow<Content: View>(title: String, display: String, selection: Binding<String>, @ViewBuilder options: () -> Content) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 14.5))
                .frame(width: 84, alignment: .leading)
            Spacer()
            Picker("", selection: selection) {
                options()
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .accentColor(.primary)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
    }

    private func textInputRow(
        title: String,
        name: String,
        placeholder: String,
        keyboard: UIKeyboardType = .default,
        trailingTitle: String? = nil,
        trailingAction: (() -> Void)? = nil
    ) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 14.5))
                .frame(width: 84, alignment: .leading)
            TextField(placeholder, text: binding(name))
                .font(.system(size: 15.5))
                .keyboardType(keyboard)
                .autocapitalization(.none)
                .disableAutocorrection(true)
            if let tTitle = trailingTitle, let tAction = trailingAction {
                Button(tTitle, action: tAction)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(ThemePalette.link(scheme))
            }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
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

        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 14.5))
                .frame(width: 84, alignment: .leading)
            SecureField(placeholder, text: Binding(
                get: { store.draft[name] ?? "" },
                set: { store.edit(name, $0) }
            ))
            .font(.system(size: 15.5))
            .autocapitalization(.none)
            .disableAutocorrection(true)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)

        if savedInfo != nil && store.draft[name] == nil {
            GlassDivider()
            HStack {
                GlassSecondaryButton(title: "清除密钥", danger: true, small: true) {
                    store.clearSecret(name)
                }
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    private func glassTextArea(text: Binding<String>, placeholder: String, minHeight: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            if text.wrappedValue.isEmpty {
                Text(placeholder)
                    .font(.system(size: 15))
                    .foregroundColor(Color(.placeholderText))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
            }
            TextEditor(text: text)
                .font(.system(size: 15))
                .frame(minHeight: minHeight)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .hideEditorBackground()
                .onAppear {
                    UITextView.appearance().backgroundColor = .clear
                }
        }
        .background(ThemePalette.fieldBg(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(ThemePalette.line(scheme), lineWidth: 0.8)
        )
    }
}

struct ModelPickerSheetContent: View {
    @ObservedObject var store: PanelStore
    let target: ModelPickTarget
    let onClose: () -> Void
    @Environment(\.colorScheme) private var scheme

    @State private var loading = true
    @State private var errorText: String?
    @State private var models: [String] = []
    @State private var hidden: [String] = []
    @State private var showHidden = false
    @State private var search = ""

    var body: some View {
        VStack(spacing: 0) {
            if loading {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("正在向服务商获取模型列表……")
                        .font(.system(size: 13.5))
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
            } else if let error = errorText {
                VStack(alignment: .leading, spacing: 12) {
                    Text(error)
                        .font(.system(size: 13.5))
                        .foregroundColor(ThemePalette.badFg(scheme))
                    GlassSecondaryButton(title: "重试", small: true) {
                        Task { await fetchModels() }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)
                    TextField("搜索模型", text: $search)
                        .font(.system(size: 16))
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    if !search.isEmpty {
                        Button {
                            search = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 15))
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 44)
                .liquidGlassCapsule(interactive: true)
                .padding(.horizontal, 16)
                .padding(.bottom, 12)

                ScrollView {
                    let pool = showHidden ? (models + hidden).sorted() : models
                    let q = search.trimmingCharacters(in: .whitespacesAndNewlines)
                    let shown = q.isEmpty ? pool : pool.filter { $0.localizedCaseInsensitiveContains(q) }

                    GlassBoxedList {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            if shown.isEmpty {
                                Text(pool.isEmpty && hidden.isEmpty ? "服务商没有返回任何模型" : "没有匹配的模型")
                                    .font(.system(size: 13.5))
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal, 16)
                                    .frame(minHeight: 46, alignment: .leading)
                            } else {
                                ForEach(Array(shown.prefix(200).enumerated()), id: \.offset) { idx, id in
                                    if idx > 0 {
                                        GlassDivider()
                                    }
                                    Button {
                                        pick(id)
                                    } label: {
                                        Text(id)
                                            .font(.system(size: 14.5))
                                            .foregroundColor(.primary)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .padding(.horizontal, 16)
                                            .frame(minHeight: 46)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            if !hidden.isEmpty && !showHidden {
                                GlassDivider()
                                Button {
                                    showHidden = true
                                } label: {
                                    Text("显示另外 \(hidden.count) 个（嵌入、语音、画图等）")
                                        .font(.system(size: 13.5, weight: .medium))
                                        .foregroundColor(ThemePalette.link(scheme))
                                        .frame(maxWidth: .infinity, alignment: .center)
                                        .padding(.horizontal, 16)
                                        .frame(minHeight: 46)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 18)
                }
            }
        }
        .task(id: target) {
            await fetchModels()
        }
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
        onClose()
    }
}

struct TemplatePickerSheetContent: View {
    @ObservedObject var store: PanelStore
    let onClose: () -> Void

    var body: some View {
        let templates = store.view?.templates ?? []
        let formats = store.view?.formats ?? []
        let groups = templates.reduce(into: [String]()) { acc, item in
            if !acc.contains(item.group) { acc.append(item.group) }
        }

        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(groups.enumerated()), id: \.offset) { gIdx, group in
                    Text(group)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 20)
                        .padding(.top, gIdx == 0 ? 2 : 16)
                        .padding(.bottom, 6)

                    let items = templates.filter { $0.group == group }
                    GlassBoxedList {
                        ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                            if idx > 0 {
                                GlassDivider()
                            }
                            let fmtLabel = formats.first(where: { $0.id == item.format })?.label ?? item.format
                            let host = item.url.replacingOccurrences(of: #"^https?://"#, with: "", options: .regularExpression)
                            let detailParts = [
                                item.name == fmtLabel ? "" : fmtLabel,
                                item.note.isEmpty ? host : item.note
                            ].filter { !$0.isEmpty }

                            Button {
                                store.addCustomProvider(from: item)
                                onClose()
                            } label: {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.name)
                                            .font(.system(size: 14.5, weight: .medium))
                                            .foregroundColor(.primary)
                                        if !detailParts.isEmpty {
                                            Text(detailParts.joined(separator: " · "))
                                                .font(.system(size: 12))
                                                .foregroundColor(.secondary)
                                                .lineLimit(2)
                                        }
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.secondary)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 9)
                                .frame(minHeight: 46)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            .padding(.bottom, 18)
        }
    }
}
