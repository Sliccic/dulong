import SwiftUI

struct OverviewTab: View {
    @ObservedObject var store: PanelStore
    let onJumpToModels: () -> Void
    let onJumpToTakeover: () -> Void

    @Environment(\.colorScheme) private var scheme
    @State private var confirmClearStats = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let v = store.view {
                    heroCard(v)
                    statsCard(v)
                    takeoverCard(v)
                    historyCard(v)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, store.hasUnsaved ? 76 : 24)
            .frame(maxWidth: 740)
            .frame(maxWidth: .infinity)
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

    // MARK: - Hero Card

    private func heroCard(_ v: PanelView) -> some View {
        let providerId = store.saved("Provider").isEmpty ? (v.providers.first?.id ?? "grok") : store.saved("Provider")
        let keyField = store.keyName(for: providerId)
        let savedSecret = keyField.flatMap { store.secretInfo($0) }
        let isOptional = providerId == "relay" || providerId.hasPrefix("custom:")
        let keyDisplay: String = {
            if let info = savedSecret {
                return info.hint.isEmpty ? "已填写" : "已填写 \(info.hint)"
            }
            if providerId == "relay" { return "未填写（中转可以不填）" }
            if providerId.hasPrefix("custom:") { return "未填写（可以不填）" }
            return "未填写"
        }()

        return GlassCard {
            HStack(spacing: 13) {
                GlassChip(systemName: heroIcon(providerId), size: 44, cornerRadius: 10.5, tone: v.config.ok ? .accent : .bad)

                VStack(alignment: .leading, spacing: 2) {
                    Text(v.config.label ?? "还没选好服务商")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondary)
                    Text((v.config.model?.isEmpty == false ? v.config.model! : "没有模型"))
                        .font(.system(size: 18.5, weight: .semibold))
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                StatusBadge(text: v.config.ok ? "已就绪" : "未配置", tone: v.config.ok ? .good : .bad)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)

            if !v.config.ok, let err = v.config.error, !err.isEmpty {
                GlassDivider()
                HStack(alignment: .top, spacing: 9) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 15))
                        .foregroundColor(ThemePalette.badFg(scheme))
                        .padding(.top, 2)
                    Text(err)
                        .font(.system(size: 13.5))
                        .foregroundColor(ThemePalette.badFg(scheme))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ThemePalette.badBg(scheme))
            }

            if !providerId.isEmpty {
                GlassDivider()
                GlassKeyValueRow(
                    label: "密钥",
                    value: keyDisplay,
                    tone: (savedSecret != nil || isOptional) ? .neutral : .bad
                )
            }

            if v.status.balanceSupported {
                GlassDivider()
                HStack(spacing: 12) {
                    Text("余额")
                        .font(.system(size: 14.5))
                    Spacer()
                    if store.balanceBusy {
                        Text("查询中……")
                            .font(.system(size: 14.5))
                            .foregroundColor(.secondary)
                    } else {
                        Text(v.status.balance ?? "查不到")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundColor(v.status.balance == nil ? .secondary : .primary)
                    }
                    Button("刷新") {
                        Task { await store.refreshBalance() }
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(ThemePalette.link(scheme))
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 46)
            }

            GlassDivider()
            GlassKeyValueRow(label: "设置页账号名", value: v.status.accountName)

            GlassDivider()
            if let img = v.config.image {
                GlassKeyValueRow(
                    label: "绘图",
                    value: img.ok ? "\(img.label ?? "") · \(img.model ?? "")" : (img.error ?? "配置有误"),
                    tone: img.ok ? .neutral : .bad
                )
            } else {
                GlassKeyValueRow(label: "绘图", value: "未启用")
            }

            if !v.status.test.isEmpty {
                GlassDivider()
                GlassKeyValueRow(
                    label: "最近测试",
                    value: v.status.test,
                    tone: v.status.testOk == true ? .good : .bad
                )
            }

            GlassDivider()
            HStack(spacing: 10) {
                GlassPrimaryButton(title: "测试连接", busy: store.testBusy) {
                    Task { await store.runTest() }
                }
                GlassSecondaryButton(title: "模型设置") {
                    onJumpToModels()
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
                testResultBlock(res)
            }
        }
    }

    private func testResultBlock(_ res: TestResponse) -> some View {
        let metaParts: [String] = [
            res.ok ? "成功" : "失败",
            res.ms.map { String(format: "%.1f 秒", Double($0) / 1000.0) } ?? "",
            (res.label != nil && res.model != nil) ? "\(res.label!) · \(res.model!)" : ""
        ].filter { !$0.isEmpty }

        return VStack(alignment: .leading, spacing: 5) {
            Text(metaParts.joined(separator: " · "))
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(res.ok ? ThemePalette.goodFg(scheme) : ThemePalette.badFg(scheme))
            Text(res.ok ? (res.reply?.isEmpty == false ? res.reply! : "（模型没有返回内容）") : (res.error ?? "测试失败"))
                .font(.system(size: 14))
                .foregroundColor(res.ok ? .primary : ThemePalette.badFg(scheme))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Stats Card

    private func statsCard(_ v: PanelView) -> some View {
        let rate = v.stats.rate
        return GlassCard {
            GlassCardHead(title: "数据")
            GlassDivider()

            HStack(spacing: 0) {
                statTile(
                    title: "成功率",
                    value: rate.map { "\($0)%" } ?? "—",
                    sub: v.stats.total > 0 ? "成功 \(v.stats.ok) 次 · 失败 \(v.stats.fail) 次" : "还没有请求",
                    meterValue: rate
                )
                Rectangle()
                    .fill(ThemePalette.line(scheme))
                    .frame(width: 0.5)
                statTile(
                    title: "请求",
                    value: "\(v.stats.total)",
                    sub: "原样交给千问 \(v.stats.passed) 次"
                )
            }

            GlassDivider()

            HStack(spacing: 0) {
                statTile(
                    title: "余额",
                    value: v.status.balance ?? "—",
                    sub: v.status.balanceSupported ? "在上面可以刷新" : "这家服务商查不了"
                )
                Rectangle()
                    .fill(ThemePalette.line(scheme))
                    .frame(width: 0.5)
                statTile(
                    title: "平均耗时",
                    value: v.stats.average.isEmpty ? "—" : v.stats.average,
                    sub: "最近成功的请求"
                )
            }
        }
    }

    private func statTile(title: String, value: String, sub: String, meterValue: Int? = nil) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
            Text(value)
                .font(.system(size: 19.5, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            if let pct = meterValue {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(ThemePalette.line(scheme))
                        Capsule()
                            .fill(meterColor(pct))
                            .frame(width: max(4, geo.size.width * CGFloat(min(100, max(0, pct))) / 100.0))
                    }
                }
                .frame(height: 5)
                .padding(.vertical, 3)
            }

            Text(sub)
                .font(.system(size: 11.5))
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func meterColor(_ pct: Int) -> Color {
        if pct >= 90 { return Color(red: 36/255, green: 138/255, blue: 61/255) }
        if pct >= 60 { return Color(red: 201/255, green: 52/255, blue: 0/255) }
        return Color(red: 215/255, green: 0/255, blue: 21/255)
    }

    // MARK: - Takeover Card

    private func takeoverCard(_ v: PanelView) -> some View {
        GlassCard {
            GlassCardHead(title: "接管状态", trailingTitle: "管理") {
                onJumpToTakeover()
            }
            ForEach(v.features) { item in
                GlassDivider()
                HStack(spacing: 12) {
                    GlassChip(
                        systemName: featureIcon(item.id),
                        tone: item.enabled ? .neutral : .neutral
                    )
                    .opacity(item.enabled ? 1 : 0.5)

                    Text(item.name)
                        .font(.system(size: 14.5))
                    Spacer()
                    StatusBadge(text: item.enabled ? "已开启" : "已关闭", tone: item.enabled ? .good : .neutral)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
            }
        }
    }

    // MARK: - History Card

    private func historyCard(_ v: PanelView) -> some View {
        let items = Array(v.history.prefix(8))
        return GlassCard {
            GlassCardHead(
                title: "最近请求",
                hint: items.isEmpty ? nil : "最近 \(items.count) 条",
                trailingTitle: items.isEmpty ? nil : "清除",
                trailingAction: items.isEmpty ? nil : { confirmClearStats = true }
            )

            if items.isEmpty {
                GlassDivider()
                VStack(spacing: 4) {
                    Text("还没有请求")
                        .font(.system(size: 14, weight: .medium))
                    Text("用 Siri、写作工具或视觉智能问一次，这里就会有记录。")
                        .font(.system(size: 13.5))
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 24)
                .frame(maxWidth: .infinity)
            } else {
                ForEach(Array(items.enumerated()), id: \.offset) { _, entry in
                    GlassDivider()
                    historyRow(entry)
                }
            }
        }
    }

    private func historyRow(_ entry: HistoryEntry) -> some View {
        let tone: StatusBadge.Tone = entry.pass ? .neutral : (entry.ok ? .good : .bad)
        let detail: [String] = entry.pass
            ? [entry.when, "原样交给千问"]
            : [entry.when, entry.seconds, entry.chars > 0 ? "\(entry.chars) 字" : "", entry.model].filter { !$0.isEmpty }

        return HStack(alignment: .top, spacing: 12) {
            GlassChip(systemName: featureIcon(entry.feature), tone: tone)
                .padding(.top, 1)

            VStack(alignment: .leading, spacing: 2) {
                Text(featureDisplay(entry))
                    .font(.system(size: 14, weight: .medium))
                Text(detail.joined(separator: " · "))
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                if !entry.ok && !entry.pass && !entry.error.isEmpty {
                    Text(entry.error)
                        .font(.system(size: 12))
                        .foregroundColor(ThemePalette.badFg(scheme))
                        .padding(.top, 1)
                }
            }

            Spacer(minLength: 8)

            StatusBadge(text: entry.pass ? "放行" : (entry.ok ? "成功" : "失败"), tone: tone)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private func heroIcon(_ providerId: String) -> String {
        switch providerId {
        case "grok": return "sparkles"
        case "claude": return "bubble.left.and.bubble.right"
        case "openai": return "cpu"
        case "gemini": return "wand.and.stars"
        case "deepseek": return "magnifyingglass"
        default: return "server.rack"
        }
    }

    private func featureIcon(_ id: String) -> String {
        switch id {
        case "vision": return "eye"
        case "compose": return "pencil.line"
        case "account": return "person"
        default: return "message"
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
