import SwiftUI

struct ContentView: View {
    @ObservedObject var store: PanelStore
    @Environment(\.colorScheme) private var scheme
    @AppStorage("siriPanelLook") private var lookRaw: String = PanelLook.glass.rawValue
    @State private var selectedTab = 0

    private var look: PanelLook { PanelLook(rawValue: lookRaw) ?? .glass }

    var body: some View {
        ZStack(alignment: .top) {
            AmbientBackground(look: look)

            contentBody

            if let toast = store.toastMessage {
                Text(toast)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .liquidGlassCapsule()
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
            await store.loadInitial()
        }
        .animation(.easeInOut(duration: 0.2), value: store.toastMessage)
        .sheet(item: $store.activeSheet) { sheet in
            SheetContainer(title: sheet == .templatePicker ? "添加服务商" : "选择模型") {
                store.activeSheet = nil
            } content: {
                switch sheet {
                case .modelPicker(let target):
                    ModelPickerSheetContent(store: store, target: target) {
                        store.activeSheet = nil
                    }
                case .templatePicker:
                    TemplatePickerSheetContent(store: store) {
                        store.activeSheet = nil
                    }
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }

    @ViewBuilder
    private var contentBody: some View {
        if let error = store.loadError, store.view == nil {
            ScrollView {
                GlassCard {
                    VStack(spacing: 14) {
                        Image("BrandIcon")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 56, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                            .shadow(color: .black.opacity(0.18), radius: 4, y: 2)

                        Text("打不开设置面板")
                            .font(.system(size: 19, weight: .semibold))

                        Text(error)
                            .font(.system(size: 13.5))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)

                        GlassPrimaryButton(title: "重新连接") {
                            Task { await store.reloadAll() }
                        }
                        .padding(.top, 6)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 28)
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 16)
                .padding(.top, 64)
            }
        } else if let v = store.view {
            let badge = store.overallStatusBadge()
            let subtitle: String = {
                if let label = v.config.label, let model = v.config.model, !model.isEmpty {
                    return "\(label) · \(model)"
                }
                return v.config.label ?? "还没选好服务商"
            }()

            VStack(spacing: 0) {
                GlassHeaderBar(subtitle: subtitle, statusText: badge.text, statusColor: badge.color)

                TabView(selection: $selectedTab) {
                    OverviewTab(store: store, onJumpToModels: { selectedTab = 1 }, onJumpToTakeover: { selectedTab = 3 })
                        .ambientBackdrop(look: look)
                        .tabItem {
                            Label("概览", systemImage: "house")
                        }
                        .tag(0)

                    ModelTab(store: store)
                        .ambientBackdrop(look: look)
                        .tabItem {
                            Label("模型", systemImage: "cpu")
                        }
                        .tag(1)

                    PromptsTab(store: store)
                        .ambientBackdrop(look: look)
                        .tabItem {
                            Label("提示词", systemImage: "doc.text")
                        }
                        .tag(2)

                    TakeoverTab(store: store)
                        .ambientBackdrop(look: look)
                        .tabItem {
                            Label("接管", systemImage: "switch.2")
                        }
                        .tag(3)

                    SettingsTab(store: store)
                        .ambientBackdrop(look: look)
                        .tabItem {
                            Label("设置", systemImage: "slider.horizontal.3")
                        }
                        .tag(4)
                }
                .safeAreaInset(edge: .bottom) {
                    if store.hasUnsaved {
                        unsavedBar
                            .padding(.horizontal, 16)
                            .padding(.bottom, 8)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.28, dampingFraction: 0.85), value: store.hasUnsaved)
            }
        } else {
            VStack {
                GlassCard {
                    VStack(spacing: 16) {
                        Image("BrandIcon")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 56, height: 56)
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        ProgressView()
                        Text("正在连接 Siri 大模型……")
                            .font(.system(size: 14.5, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 32)
                    .padding(.horizontal, 24)
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, 24)
                .padding(.top, 90)
                Spacer()
            }
        }
    }

    @ViewBuilder
    private var unsavedBar: some View {
        let barContent = HStack(spacing: 8) {
            Text("\(store.unsavedCount) 项未保存")
                .font(.system(size: 13.5, weight: .medium))
                .padding(.leading, 10)
            Spacer()
            GlassSecondaryButton(title: "放弃", small: true) {
                store.discard()
            }
            .disabled(store.saving)

            #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                Button {
                    Task { await store.save() }
                } label: {
                    HStack(spacing: 5) {
                        if store.saving {
                            ProgressView()
                                .scaleEffect(0.75)
                        }
                        Text("保存")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .frame(height: 24)
                }
                .buttonStyle(.glassProminent)
                .tint(ThemePalette.accent(scheme))
                .disabled(store.saving)
            } else {
                legacySaveButton
            }
            #else
            legacySaveButton
            #endif
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .liquidGlassCapsule()

        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 10) {
                barContent
            }
        } else {
            barContent
        }
        #else
        barContent
        #endif
    }

    private var legacySaveButton: some View {
        Button {
            Task { await store.save() }
        } label: {
            HStack(spacing: 5) {
                if store.saving {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.75)
                }
                Text("保存")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(ThemePalette.accent(scheme))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(store.saving)
    }
}

private struct SheetContainer<Content: View>: View {
    let title: String
    let onClose: () -> Void
    let content: Content

    init(title: String, onClose: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.title = title
        self.onClose = onClose
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(title)
                    .font(.system(size: 18, weight: .semibold))
                Spacer()
                closeButton
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 12)

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var closeButton: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.glass)
        } else {
            Button("取消", action: onClose)
                .font(.system(size: 15, weight: .medium))
        }
        #else
        Button("取消", action: onClose)
            .font(.system(size: 15, weight: .medium))
        #endif
    }
}
