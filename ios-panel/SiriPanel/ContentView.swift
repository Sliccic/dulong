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

            if let sheet = store.activeSheet {
                let close = {
                    withAnimation(.easeOut(duration: 0.18)) {
                        store.activeSheet = nil
                    }
                }
                GlassBottomSheet(title: sheet == .templatePicker ? "添加服务商" : "选择模型", onDismiss: close) {
                    switch sheet {
                    case .modelPicker(let target):
                        ModelPickerSheetContent(store: store, target: target, onClose: close)
                    case .templatePicker:
                        TemplatePickerSheetContent(store: store, onClose: close)
                    }
                }
                .transition(.opacity)
                .zIndex(15)
            }

            if let toast = store.toastMessage {
                Text(toast)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(
                        Group {
                            if store.toastIsError {
                                Color(red: 180/255, green: 35/255, blue: 24/255).opacity(0.93)
                            } else {
                                Color(red: 24/255, green: 27/255, blue: 34/255).opacity(0.88)
                            }
                        }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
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

                ZStack(alignment: .bottom) {
                    Group {
                        switch selectedTab {
                        case 0:
                            OverviewTab(store: store, onJumpToModels: { selectedTab = 1 }, onJumpToTakeover: { selectedTab = 3 })
                        case 1:
                            ModelTab(store: store)
                        case 2:
                            PromptsTab(store: store)
                        case 3:
                            TakeoverTab(store: store)
                        default:
                            SettingsTab(store: store)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    if store.hasUnsaved {
                        unsavedBar
                            .padding(.horizontal, 14)
                            .padding(.bottom, 10)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.28, dampingFraction: 0.85), value: store.hasUnsaved)

                glassTabBar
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

    private var unsavedBar: some View {
        HStack(spacing: 8) {
            Text("\(store.unsavedCount) 项未保存")
                .font(.system(size: 13.5, weight: .medium))
                .padding(.leading, 8)
            Spacer()
            GlassSecondaryButton(title: "放弃", small: true) {
                store.discard()
            }
            .disabled(store.saving)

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
                .clipShape(RoundedRectangle(cornerRadius: 7.5, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(store.saving)
        }
        .padding(8)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(scheme == .dark ? 0.16 : 0.60), lineWidth: 0.8)
        )
        .shadow(color: .black.opacity(scheme == .dark ? 0.55 : 0.15), radius: 14, y: 6)
    }

    private var glassTabBar: some View {
        HStack(spacing: 0) {
            tabItem(index: 0, title: "概览", icon: "house")
            tabItem(index: 1, title: "模型", icon: "cpu")
            tabItem(index: 2, title: "提示词", icon: "doc.text")
            tabItem(index: 3, title: "接管", icon: "switch.2")
            tabItem(index: 4, title: "设置", icon: "slider.horizontal.3")
        }
        .padding(.top, 6)
        .padding(.bottom, 4)
        .background(.ultraThinMaterial)
        .overlay(GlassDivider(), alignment: .top)
    }

    private func tabItem(index: Int, title: String, icon: String) -> some View {
        let active = selectedTab == index
        return Button {
            selectedTab = index
        } label: {
            VStack(spacing: 2) {
                Image(systemName: active ? "\(icon).fill" : icon)
                    .font(.system(size: 19, weight: active ? .semibold : .regular))
                    .frame(height: 22)
                Text(title)
                    .font(.system(size: 10.5, weight: active ? .semibold : .medium))
            }
            .foregroundColor(active ? ThemePalette.link(scheme) : .secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 2)
        }
        .buttonStyle(.plain)
    }
}
