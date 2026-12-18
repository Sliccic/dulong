import SwiftUI

struct OverviewTab: View {
    @ObservedObject var store: PanelStore
    let onJumpToModels: () -> Void

    @State private var confirmClearStats = false

    var body: some View {
        NavigationView {
            List {
                if let v = store.view {
                    statusSection(v)
                    statsSection(v)
                    takeoverSection(v)
                    historySection(v)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Siri 大模型")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    let badge = store.overallStatusBadge()
                    HStack(spacing: 6) {
                        Circle()
                            .fill(badge.color)
                            .frame(width: 8, height: 8)
                        Text(badge.text)
                            .font(.subheadline.weight(.medium))
                            .foregroundColor(badge.color)
                    }
                }
            }
            .refreshable {
                await store.reloadAll()
            }
            .alert("清除统计与最近请求？", isPresented: $confirmClearStats) {
                Button("取消", role: .cancel) {}
                Button("清除", role: .destructive) {
                    Task { await store.clearStats() }
                }
            } message: {
                Text("不会影响已保存的模型与提示词设置。")
            }
        }
        .navigationViewStyle(.stack)
    }

    private func statusSection(_ v: PanelView) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(v.config.label ?? "未选择")
                        .font(.headline)
                    Spacer()
                    Text(v.config.ok ? "已就绪" : "配置有误")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(v.config.ok ? .green : .red)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background((v.config.ok ? Color.green : Color.red).opacity(0.14))
                        .clipShape(Capsule())
                }
                if let model = v.config.model, !model.isEmpty {
                    Text(model)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                if let err = v.config.error, !err.isEmpty {
                    Text(err)
                        .font(.subheadline)
                        .foregroundColor(.red)
                }
            }
            .padding(.vertical, 2)

            if v.status.balanceSupported {
                HStack {
                    Text("余额")
                    Spacer()
                    if store.balanceBusy {
                        ProgressView()
                            .padding(.trailing, 6)
                    } else {
                        Text(v.status.balance ?? "查不到")
                            .fontWeight(.semibold)
                            .foregroundColor(v.status.balance == nil ? .secondary : .primary)
                    }
                    Button("刷新") {
                        Task { await store.refreshBalance() }
                    }
                    .font(.subheadline)
                }
            }

            HStack {
                Text("设置页账号名")
                Spacer()
                Text(v.status.accountName)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            HStack {
                Text("绘图")
                Spacer()
                if let img = v.config.image {
                    if img.ok {
                        Text("\(img.label ?? "") · \(img.model ?? "")")
                            .foregroundColor(.secondary)
                    } else {
                        Text(img.error ?? "配置有误")
                            .foregroundColor(.red)
                    }
                } else {
                    Text("未启用")
                        .foregroundColor(.secondary)
                }
            }

            HStack {
                Text("最近测试")
                Spacer()
                Text(v.status.test.isEmpty ? "还没有测试过" : v.status.test)
                    .foregroundColor(v.status.testOk == false ? .red : .secondary)
            }

            Button {
                onJumpToModels()
            } label: {
                HStack {
                    Text("测试连接 / 模型设置")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        } header: {
            Text("当前状态")
        }
    }

    private func statsSection(_ v: PanelView) -> some View {
        Section("数据") {
            HStack {
                statTile(title: "成功率", value: v.stats.rate.map { "\($0)%" } ?? "—", detail: v.stats.total > 0 ? "成功 \(v.stats.ok) · 失败 \(v.stats.fail)" : "暂无请求")
                Divider()
                statTile(title: "余额", value: v.status.balance ?? "—", detail: v.status.balanceSupported ? "下拉或点上方刷新" : "这家服务商查不了")
            }
            HStack {
                statTile(title: "总请求", value: "\(v.stats.total)", detail: v.stats.passed > 0 ? "原样放行 \(v.stats.passed) 次" : "全部由脚本处理")
                Divider()
                statTile(title: "平均耗时", value: v.stats.average.isEmpty ? "—" : v.stats.average, detail: "最近成功的请求")
            }
        }
    }

    private func statTile(title: String, value: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
            Text(detail)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
    }

    private func takeoverSection(_ v: PanelView) -> some View {
        Section("接管状态") {
            ForEach(v.features) { item in
                HStack {
                    Text(item.name)
                    Spacer()
                    Text(item.enabled ? "已开启" : "已关闭")
                        .font(.subheadline)
                        .foregroundColor(item.enabled ? .green : .secondary)
                }
            }
        }
    }

    private func historySection(_ v: PanelView) -> some View {
        Section {
            if v.history.isEmpty {
                Text("还没有请求记录")
                    .foregroundColor(.secondary)
            } else {
                ForEach(Array(v.history.prefix(8).enumerated()), id: \.offset) { _, entry in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(featureDisplay(entry))
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            if entry.pass {
                                Text("放行")
                                    .font(.caption.weight(.semibold))
                                    .foregroundColor(.secondary)
                            } else {
                                Text(entry.ok ? "成功" : "失败")
                                    .font(.caption.weight(.semibold))
                                    .foregroundColor(entry.ok ? .green : .red)
                            }
                        }
                        HStack(spacing: 6) {
                            Text(entry.when)
                            if !entry.seconds.isEmpty {
                                Text("· \(entry.seconds)")
                            }
                            if entry.chars > 0 {
                                Text("· \(entry.chars) 字")
                            }
                            if !entry.model.isEmpty {
                                Text("· \(entry.model)")
                            }
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)

                        if !entry.ok && !entry.pass && !entry.error.isEmpty {
                            Text(entry.error)
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        } header: {
            HStack {
                Text("最近请求")
                Spacer()
                if !v.history.isEmpty {
                    Button("清除") {
                        confirmClearStats = true
                    }
                    .font(.caption)
                }
            }
        }
    }

    private func featureDisplay(_ entry: HistoryEntry) -> String {
        let base: String
        switch entry.feature {
        case "vision": base = "视觉智能"
        case "compose": base = "写作工具"
        case "chat": base = "Siri 对话"
        default: base = entry.feature
        }
        return entry.kind == "image" ? "\(base) · 绘图" : base
    }
}
