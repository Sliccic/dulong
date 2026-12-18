import SwiftUI

struct PromptsTab: View {
    @ObservedObject var store: PanelStore
    @State private var openMap: [String: Bool] = [:]

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let v = store.view {
                    promptCard(
                        title: "Siri 对话提示词",
                        name: "SystemPrompt",
                        builtin: store.val("ImageProvider").isEmpty ? v.builtin.plain : v.builtin.draw,
                        footer: "每次提问，手机上的当前时间会自动附在最后。"
                    )
                    promptCard(
                        title: "写作工具提示词",
                        name: "ComposePrompt",
                        builtin: v.builtin.compose,
                        footer: "输出格式要求（正文加三条修改建议）会自动附在后面。"
                    )
                    promptCard(
                        title: "视觉智能提示词",
                        name: "VisionPrompt",
                        builtin: v.builtin.vision,
                        footer: "相机识图时使用。"
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, store.hasUnsaved ? 76 : 24)
            .frame(maxWidth: 740)
            .frame(maxWidth: .infinity)
        }
    }

    private func promptCard(title: String, name: String, builtin: String, footer: String) -> some View {
        let current = store.val(name)
        let isCustom = !current.isEmpty
        let expanded = openMap[name] ?? false

        return GlassCard {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    openMap[name] = !expanded
                }
            } label: {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.primary)
                        Text(isCustom ? "自定义 · \(current.count) 字" : "使用内置")
                            .font(.system(size: 12.5))
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    StatusBadge(text: isCustom ? "自定义" : "内置", tone: isCustom ? .accent : .neutral)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .buttonStyle(.plain)

            if expanded {
                GlassDivider()
                VStack(spacing: 10) {
                    Picker("方式", selection: Binding(
                        get: { isCustom },
                        set: { useCustom in
                            if useCustom {
                                if store.val(name).isEmpty {
                                    store.edit(name, builtin)
                                }
                            } else {
                                store.edit(name, "")
                            }
                        }
                    )) {
                        Text("使用内置").tag(false)
                        Text("自定义").tag(true)
                    }
                    .pickerStyle(.segmented)

                    if isCustom {
                        TextEditor(text: Binding(
                            get: { store.val(name) },
                            set: { store.edit(name, $0) }
                        ))
                        .font(.system(size: 15))
                        .frame(minHeight: 140)
                        .padding(6)
                        .background(Color(.systemBackground).opacity(0.35))
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .hideEditorBackground()
                        .onAppear {
                            UITextView.appearance().backgroundColor = .clear
                        }
                    } else {
                        Text(builtin)
                            .font(.system(size: 13.5))
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(Color.primary.opacity(0.04))
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                GlassDivider()
                GlassSectionFoot(text: footer)
            }
        }
    }
}

struct TakeoverTab: View {
    @ObservedObject var store: PanelStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("每一项都可以单独开关；关闭后对应请求原样交给千问。")
                    .font(.system(size: 12.5))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 4)

                if let v = store.view {
                    ForEach(v.features) { feature in
                        let isOn = store.val(feature.arg) != "0"
                        GlassCard {
                            HStack(spacing: 12) {
                                GlassChip(systemName: iconFor(feature.id), tone: isOn ? .accent : .neutral)
                                    .opacity(isOn ? 1 : 0.6)
                                Text(feature.name)
                                    .font(.system(size: 15, weight: .semibold))
                                Spacer()
                                Toggle("", isOn: Binding(
                                    get: { isOn },
                                    set: { store.edit(feature.arg, $0 ? "1" : "0") }
                                ))
                                .labelsHidden()
                            }
                            .padding(.horizontal, 16)
                            .frame(minHeight: 54)

                            GlassDivider()
                            VStack(alignment: .leading, spacing: 4) {
                                Text(feature.summary)
                                    .font(.system(size: 13.5))
                                Text(isOn ? feature.on : feature.off)
                                    .font(.system(size: 12.5))
                                    .foregroundColor(.secondary)
                                Text("识别方式：\(feature.basis)")
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, store.hasUnsaved ? 76 : 24)
            .frame(maxWidth: 740)
            .frame(maxWidth: .infinity)
        }
    }

    private func iconFor(_ id: String) -> String {
        switch id {
        case "vision": return "eye"
        case "compose": return "pencil.line"
        case "account": return "person"
        default: return "message"
        }
    }
}

struct SettingsTab: View {
    @ObservedObject var store: PanelStore
    @AppStorage("siriPanelLook") private var lookRaw: String = PanelLook.glass.rawValue
    @State private var confirmClear = false
    @State private var confirmReset = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let v = store.view {
                    GlassCard {
                        GlassCardHead(title: "外观")
                        GlassDivider()
                        HStack(spacing: 12) {
                            Text("主题")
                                .font(.system(size: 14.5))
                                .frame(width: 84, alignment: .leading)
                            Picker("主题", selection: $lookRaw) {
                                ForEach(PanelLook.allCases, id: \.rawValue) { item in
                                    Text(item.label).tag(item.rawValue)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 48)
                        GlassDivider()
                        GlassSectionFoot(text: "液态玻璃采用系统原生 Liquid Glass 卡片和冷暖流光背景；简约是纯色分组卡片。")
                    }

                    GlassCard {
                        GlassCardHead(title: "通用")
                        GlassDivider()
                        fieldRow("最多等待（秒）", name: "Timeout", placeholder: "\(v.limits.timeout.default)", keyboard: .numberPad)
                        GlassDivider()
                        fieldRow("回答长度上限", name: "MaxTokens", placeholder: "留空由服务商决定", keyboard: .numberPad)
                        GlassDivider()
                        fieldRow("请求策略", name: "Policy", placeholder: "留空按规则自动选")
                        GlassDivider()
                        fieldRow("账号名格式", name: "AccountText", placeholder: "{model} · {balance}")
                        GlassDivider()
                        HStack {
                            Text("日志等级")
                                .font(.system(size: 14.5))
                                .frame(width: 96, alignment: .leading)
                            Spacer()
                            Picker("", selection: binding("LogLevel", fallback: "WARN")) {
                                ForEach(["OFF", "ERROR", "WARN", "INFO", "DEBUG", "ALL"], id: \.self) { level in
                                    Text(level).tag(level)
                                }
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .accentColor(.primary)
                        }
                        .padding(.horizontal, 16)
                        .frame(minHeight: 48)
                        GlassDivider()
                        GlassSectionFoot(text: "账号名支持 {provider}、{model}、{balance}，用「 · 」隔开。")
                    }

                    GlassCard {
                        GlassCardHead(title: "维护")
                        GlassDivider()
                        HStack(spacing: 10) {
                            GlassSecondaryButton(title: "清除统计") {
                                confirmClear = true
                            }
                            GlassSecondaryButton(title: "恢复为模块参数", danger: true) {
                                confirmReset = true
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        GlassDivider()
                        GlassSectionFoot(text: "恢复为模块参数会清掉面板里保存的改动，自定义服务商会被保留。")
                    }

                    GlassCard {
                        GlassCardHead(title: "关于")
                        GlassDivider()
                        GlassKeyValueRow(
                            label: "版本",
                            value: v.version.flatMap { $0.isEmpty ? nil : $0 } ?? "开发版"
                        )
                        GlassDivider()
                        GlassKeyValueRow(label: "运行模式", value: "SwiftUI 原生控制端")
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, store.hasUnsaved ? 76 : 24)
            .frame(maxWidth: 740)
            .frame(maxWidth: .infinity)
        }
        .alert("清除统计与最近请求？", isPresented: $confirmClear) {
            Button("取消", role: .cancel) {}
            Button("清除", role: .destructive) {
                Task { await store.clearStats() }
            }
        }
        .alert("恢复为模块参数？", isPresented: $confirmReset) {
            Button("取消", role: .cancel) {}
            Button("恢复", role: .destructive) {
                Task { await store.resetToModuleArgs() }
            }
        } message: {
            Text("自定义服务商不会被删除。")
        }
    }

    private func fieldRow(_ title: String, name: String, placeholder: String, keyboard: UIKeyboardType = .default) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 14.5))
                .frame(width: 96, alignment: .leading)
            TextField(placeholder, text: binding(name))
                .font(.system(size: 15.5))
                .multilineTextAlignment(.trailing)
                .keyboardType(keyboard)
                .autocapitalization(.none)
                .disableAutocorrection(true)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
    }

    private func binding(_ name: String, fallback: String = "") -> Binding<String> {
        Binding(
            get: {
                let v = store.val(name)
                return v.isEmpty ? fallback : v
            },
            set: { store.edit(name, $0) }
        )
    }
}
