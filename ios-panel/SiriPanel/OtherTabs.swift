import SwiftUI

struct PromptsTab: View {
    @ObservedObject var store: PanelStore

    var body: some View {
        NavigationView {
            Form {
                if let v = store.view {
                    promptSection(
                        title: "Siri 对话提示词",
                        name: "SystemPrompt",
                        builtin: store.val("ImageProvider").isEmpty ? v.builtin.plain : v.builtin.draw,
                        footer: "每次提问，手机上的当前时间会自动附在最后。"
                    )
                    promptSection(
                        title: "写作工具提示词",
                        name: "ComposePrompt",
                        builtin: v.builtin.compose,
                        footer: "输出格式要求（正文加三条修改建议）会自动附在后面。"
                    )
                    promptSection(
                        title: "视觉智能提示词",
                        name: "VisionPrompt",
                        builtin: v.builtin.vision,
                        footer: "相机识图时使用。"
                    )
                }
            }
            .navigationTitle("提示词")
        }
        .navigationViewStyle(.stack)
    }

    private func promptSection(title: String, name: String, builtin: String, footer: String) -> some View {
        let current = store.val(name)
        let isCustom = !current.isEmpty

        return Section {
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
                .frame(minHeight: 130)
                .font(.subheadline)
            } else {
                Text(builtin)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(5)
            }
        } header: {
            Text(title)
        } footer: {
            Text(footer)
        }
    }
}

struct TakeoverTab: View {
    @ObservedObject var store: PanelStore

    var body: some View {
        NavigationView {
            Form {
                if let v = store.view {
                    ForEach(v.features) { feature in
                        let isOn = store.val(feature.arg) != "0"
                        Section {
                            Toggle(feature.name, isOn: Binding(
                                get: { isOn },
                                set: { store.edit(feature.arg, $0 ? "1" : "0") }
                            ))
                        } footer: {
                            Text("\(feature.summary)\n\(isOn ? feature.on : feature.off)\n识别方式：\(feature.basis)")
                        }
                    }
                }
            }
            .navigationTitle("接管")
        }
        .navigationViewStyle(.stack)
    }
}

struct SettingsTab: View {
    @ObservedObject var store: PanelStore
    @State private var confirmClear = false
    @State private var confirmReset = false

    var body: some View {
        NavigationView {
            Form {
                if let v = store.view {
                    Section {
                        HStack {
                            Text("最多等待（秒）")
                            TextField("\(v.limits.timeout.default)", text: binding("Timeout"))
                                .multilineTextAlignment(.trailing)
                                .keyboardType(.numberPad)
                        }
                        HStack {
                            Text("回答长度上限")
                            TextField("留空由服务商决定", text: binding("MaxTokens"))
                                .multilineTextAlignment(.trailing)
                                .keyboardType(.numberPad)
                        }
                        HStack {
                            Text("请求策略")
                            TextField("留空按规则自动选", text: binding("Policy"))
                                .multilineTextAlignment(.trailing)
                        }
                        HStack {
                            Text("账号名格式")
                            TextField("{model} · {balance}", text: binding("AccountText"))
                                .multilineTextAlignment(.trailing)
                                .autocapitalization(.none)
                        }
                        Picker("日志等级", selection: binding("LogLevel", fallback: "WARN")) {
                            ForEach(["OFF", "ERROR", "WARN", "INFO", "DEBUG", "ALL"], id: \.self) { level in
                                Text(level).tag(level)
                            }
                        }
                    } header: {
                        Text("通用")
                    } footer: {
                        Text("账号名支持 {provider}、{model}、{balance}，用「 · 」隔开。")
                    }

                    Section {
                        Button("清除统计与最近请求") {
                            confirmClear = true
                        }
                        Button("恢复为模块参数", role: .destructive) {
                            confirmReset = true
                        }
                    } header: {
                        Text("维护")
                    } footer: {
                        Text("恢复为模块参数会清掉面板里保存的改动，自定义服务商会被保留。")
                    }

                    Section("关于") {
                        HStack {
                            Text("脚本版本")
                            Spacer()
                            Text(v.version.flatMap { $0.isEmpty ? nil : $0 } ?? "开发版")
                                .foregroundColor(.secondary)
                        }
                        HStack {
                            Text("App 类型")
                            Spacer()
                            Text("SwiftUI 原生控制端")
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("设置")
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
        .navigationViewStyle(.stack)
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
