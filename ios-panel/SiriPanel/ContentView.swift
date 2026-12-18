import SwiftUI

struct ContentView: View {
    @ObservedObject var store: PanelStore
    @State private var selectedTab = 0

    var body: some View {
        ZStack(alignment: .top) {
            contentBody

            if let toast = store.toastMessage {
                Text(toast)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(store.toastIsError ? Color.red.opacity(0.92) : Color.black.opacity(0.82))
                    .clipShape(Capsule())
                    .shadow(radius: 6)
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground).ignoresSafeArea())
        .task {
            await store.loadInitial()
        }
        .animation(.easeInOut(duration: 0.2), value: store.toastMessage)
    }

    @ViewBuilder
    private var contentBody: some View {
        if let error = store.loadError, store.view == nil {
            VStack(spacing: 16) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.orange)
                Text("打不开设置面板")
                    .font(.title3.weight(.semibold))
                Text(error)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                Button("重新连接") {
                    Task { await store.reloadAll() }
                }
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if store.view != nil {
            TabView(selection: $selectedTab) {
                OverviewTab(store: store, onJumpToModels: { selectedTab = 1 })
                    .tabItem {
                        Label("概览", systemImage: "house")
                    }
                    .tag(0)

                ModelTab(store: store)
                    .tabItem {
                        Label("模型", systemImage: "cpu")
                    }
                    .tag(1)

                PromptsTab(store: store)
                    .tabItem {
                        Label("提示词", systemImage: "doc.text")
                    }
                    .tag(2)

                TakeoverTab(store: store)
                    .tabItem {
                        Label("接管", systemImage: "switch.2")
                    }
                    .tag(3)

                SettingsTab(store: store)
                    .tabItem {
                        Label("设置", systemImage: "slider.horizontal.3")
                    }
                    .tag(4)
            }
            .safeAreaInset(edge: .bottom) {
                if store.hasUnsaved {
                    unsavedBar
                }
            }
        } else {
            VStack(spacing: 14) {
                ProgressView()
                Text("正在连接 Siri 大模型……")
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var unsavedBar: some View {
        HStack(spacing: 12) {
            Text("\(store.unsavedCount) 项未保存")
                .font(.subheadline.weight(.medium))
            Spacer()
            Button("放弃") {
                store.discard()
            }
            .buttonStyle(.bordered)
            .disabled(store.saving)

            Button {
                Task { await store.save() }
            } label: {
                if store.saving {
                    ProgressView()
                } else {
                    Text("保存")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(store.saving)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .overlay(Divider(), alignment: .top)
    }
}
