import SwiftUI

enum PanelLook: String, CaseIterable {
    case glass
    case minimal

    var label: String {
        switch self {
        case .glass: return "液态玻璃"
        case .minimal: return "简约"
        }
    }
}

enum ThemePalette {
    static func background(_ scheme: ColorScheme, look: PanelLook) -> Color {
        if look == .minimal {
            return Color(.systemGroupedBackground)
        }
        return scheme == .dark
            ? Color(red: 12/255, green: 16/255, blue: 24/255)
            : Color(red: 236/255, green: 241/255, blue: 248/255)
    }

    static func accent(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 47/255, green: 129/255, blue: 247/255)
            : Color(red: 0/255, green: 102/255, blue: 204/255)
    }

    static func link(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 99/255, green: 173/255, blue: 255/255)
            : Color(red: 0/255, green: 86/255, blue: 179/255)
    }

    static func goodFg(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 93/255, green: 227/255, blue: 140/255)
            : Color(red: 6/255, green: 95/255, blue: 56/255)
    }

    static func goodBg(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 48/255, green: 209/255, blue: 88/255).opacity(0.18)
            : Color(red: 22/255, green: 163/255, blue: 74/255).opacity(0.14)
    }

    static func badFg(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 255/255, green: 168/255, blue: 158/255)
            : Color(red: 156/255, green: 25/255, blue: 16/255)
    }

    static func badBg(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 255/255, green: 69/255, blue: 58/255).opacity(0.18)
            : Color(red: 220/255, green: 38/255, blue: 38/255).opacity(0.12)
    }

    static func warnFg(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 255/255, green: 220/255, blue: 122/255)
            : Color(red: 110/255, green: 55/255, blue: 0/255)
    }

    static func warnBg(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 255/255, green: 159/255, blue: 10/255).opacity(0.18)
            : Color(red: 217/255, green: 119/255, blue: 6/255).opacity(0.15)
    }

    static func line(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.10) : Color(red: 15/255, green: 23/255, blue: 42/255).opacity(0.08)
    }

    static func chipBg(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.09) : Color.white.opacity(0.55)
    }

    static func fieldBg(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.55)
    }
}

struct AmbientBackground: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let look: PanelLook
    @State private var drift = false

    var body: some View {
        ZStack {
            ThemePalette.background(scheme, look: look)
                .ignoresSafeArea()

            if look == .glass {
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        scheme == .dark ? Color(red: 45/255, green: 118/255, blue: 245/255).opacity(0.48) : Color(red: 96/255, green: 165/255, blue: 250/255).opacity(0.56),
                                        .clear
                                    ],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: w * 0.56
                                )
                            )
                            .frame(width: w * 0.96, height: w * 0.96)
                            .position(x: w * (drift ? 0.86 : 0.78), y: h * (drift ? 0.24 : 0.18))

                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        scheme == .dark ? Color(red: 224/255, green: 120/255, blue: 64/255).opacity(0.36) : Color(red: 251/255, green: 176/255, blue: 124/255).opacity(0.52),
                                        .clear
                                    ],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: w * 0.60
                                )
                            )
                            .frame(width: w * 1.05, height: w * 1.05)
                            .position(x: w * (drift ? 0.12 : 0.22), y: h * (drift ? 0.56 : 0.64))

                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        scheme == .dark ? Color(red: 24/255, green: 162/255, blue: 145/255).opacity(0.34) : Color(red: 110/255, green: 212/255, blue: 190/255).opacity(0.42),
                                        .clear
                                    ],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: w * 0.55
                                )
                            )
                            .frame(width: w * 0.9, height: w * 0.9)
                            .position(x: w * (drift ? 0.22 : 0.15), y: h * (drift ? 0.22 : 0.29))

                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        scheme == .dark ? Color(red: 64/255, green: 116/255, blue: 226/255).opacity(0.32) : Color(red: 132/255, green: 182/255, blue: 250/255).opacity(0.40),
                                        .clear
                                    ],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: w * 0.55
                                )
                            )
                            .frame(width: w * 0.95, height: w * 0.95)
                            .position(x: w * (drift ? 0.78 : 0.85), y: h * (drift ? 0.76 : 0.70))
                    }
                    .blur(radius: 26)
                }
                .ignoresSafeArea()
                .onAppear {
                    guard !reduceMotion else { return }
                    withAnimation(.easeInOut(duration: 14).repeatForever(autoreverses: true)) {
                        drift = true
                    }
                }
            }
        }
    }
}

struct GlassCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @AppStorage("siriPanelLook") private var lookRaw: String = PanelLook.glass.rawValue
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    private var look: PanelLook { PanelLook(rawValue: lookRaw) ?? .glass }

    var body: some View {
        let inner = VStack(alignment: .leading, spacing: 0) {
            content
        }

        if look == .glass {
            #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                inner
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                legacyGlassCard(inner)
            }
            #else
            legacyGlassCard(inner)
            #endif
        } else {
            inner
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(ThemePalette.line(scheme), lineWidth: 0.5)
                )
        }
    }

    @ViewBuilder
    private func legacyGlassCard<V: View>(_ inner: V) -> some View {
        inner
            .background(
                ZStack {
                    Color.clear.background(.ultraThinMaterial)
                    LinearGradient(
                        colors: [Color.white.opacity(scheme == .dark ? 0.05 : 0.24), Color.clear],
                        startPoint: .top,
                        endPoint: .center
                    )
                    (scheme == .dark
                        ? Color(red: 24/255, green: 29/255, blue: 39/255).opacity(0.45)
                        : Color.white.opacity(0.32))
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(scheme == .dark ? 0.18 : 0.72),
                                Color.white.opacity(scheme == .dark ? 0.06 : 0.28),
                                Color.clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(scheme == .dark ? 0.40 : 0.08), radius: 14, x: 0, y: 6)
    }
}

struct GlassDivider: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Rectangle()
            .fill(ThemePalette.line(scheme))
            .frame(height: 0.5)
    }
}

struct GlassHeaderBar: View {
    @AppStorage("siriPanelLook") private var lookRaw: String = PanelLook.glass.rawValue
    let subtitle: String
    let statusText: String
    let statusColor: Color

    private var look: PanelLook { PanelLook(rawValue: lookRaw) ?? .glass }

    var body: some View {
        let bar = HStack(spacing: 10) {
            Image("BrandIcon")
                .resizable()
                .scaledToFill()
                .frame(width: 30, height: 30)
                .clipShape(RoundedRectangle(cornerRadius: 7.5, style: .continuous))
                .shadow(color: .black.opacity(0.14), radius: 2, y: 1)

            VStack(alignment: .leading, spacing: 1) {
                Text("Siri 大模型")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.primary)
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            HStack(spacing: 5) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 6, height: 6)
                Text(statusText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(statusColor)
            }
            .padding(.trailing, 4)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)

        if look == .glass {
            #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                bar
                    .glassEffect(.regular, in: Capsule())
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 4)
            } else {
                bar
                    .background(.ultraThinMaterial)
                    .overlay(GlassDivider(), alignment: .bottom)
            }
            #else
            bar
                .background(.ultraThinMaterial)
                .overlay(GlassDivider(), alignment: .bottom)
            #endif
        } else {
            bar
                .background(.ultraThinMaterial)
                .overlay(GlassDivider(), alignment: .bottom)
        }
    }
}

struct StatusBadge: View {
    @Environment(\.colorScheme) private var scheme
    let text: String
    let tone: Tone

    enum Tone {
        case good, bad, warn, accent, neutral
    }

    var body: some View {
        Text(text)
            .font(.system(size: 11.5, weight: .medium))
            .foregroundColor(fg)
            .padding(.horizontal, 8)
            .padding(.vertical, 3.5)
            .background(bg)
            .clipShape(Capsule())
    }

    private var fg: Color {
        switch tone {
        case .good: return ThemePalette.goodFg(scheme)
        case .bad: return ThemePalette.badFg(scheme)
        case .warn: return ThemePalette.warnFg(scheme)
        case .accent: return ThemePalette.link(scheme)
        case .neutral: return .secondary
        }
    }

    private var bg: Color {
        switch tone {
        case .good: return ThemePalette.goodBg(scheme)
        case .bad: return ThemePalette.badBg(scheme)
        case .warn: return ThemePalette.warnBg(scheme)
        case .accent: return ThemePalette.accent(scheme).opacity(scheme == .dark ? 0.18 : 0.12)
        case .neutral: return scheme == .dark ? Color.white.opacity(0.08) : Color(red: 15/255, green: 23/255, blue: 42/255).opacity(0.06)
        }
    }
}

struct GlassChip: View {
    @Environment(\.colorScheme) private var scheme
    let systemName: String
    var size: CGFloat = 32
    var cornerRadius: CGFloat = 8
    var tone: StatusBadge.Tone = .neutral

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(chipBackground)
                .frame(width: size, height: size)
            Image(systemName: systemName)
                .font(.system(size: size * 0.48, weight: .medium))
                .foregroundColor(chipForeground)
        }
    }

    private var chipBackground: Color {
        switch tone {
        case .bad: return ThemePalette.badBg(scheme)
        case .good: return ThemePalette.chipBg(scheme)
        case .accent: return ThemePalette.accent(scheme).opacity(scheme == .dark ? 0.18 : 0.12)
        case .warn: return ThemePalette.warnBg(scheme)
        case .neutral: return ThemePalette.chipBg(scheme)
        }
    }

    private var chipForeground: Color {
        switch tone {
        case .bad: return ThemePalette.badFg(scheme)
        case .good, .neutral: return scheme == .dark ? Color(red: 212/255, green: 218/255, blue: 228/255) : Color(red: 34/255, green: 39/255, blue: 48/255)
        case .accent: return ThemePalette.link(scheme)
        case .warn: return ThemePalette.warnFg(scheme)
        }
    }
}

struct GlassPrimaryButton: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    var busy: Bool = false
    let action: () -> Void

    var body: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            Button(action: action) {
                HStack(spacing: 7) {
                    if busy {
                        ProgressView()
                            .scaleEffect(0.85)
                    }
                    Text(title)
                        .font(.system(size: 14.5, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 32)
            }
            .buttonStyle(.glassProminent)
            .tint(ThemePalette.accent(scheme))
            .disabled(busy)
        } else {
            legacyButton
        }
        #else
        legacyButton
        #endif
    }

    private var legacyButton: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if busy {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.85)
                }
                Text(title)
                    .font(.system(size: 14.5, weight: .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                LinearGradient(
                    colors: scheme == .dark
                        ? [Color(red: 31/255, green: 99/255, blue: 198/255), Color(red: 27/255, green: 88/255, blue: 178/255)]
                        : [Color(red: 25/255, green: 97/255, blue: 188/255), Color(red: 21/255, green: 86/255, blue: 168/255)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(busy)
        .opacity(busy ? 0.72 : 1)
    }
}

struct GlassSecondaryButton: View {
    @Environment(\.colorScheme) private var scheme
    let title: String
    var danger: Bool = false
    var small: Bool = false
    let action: () -> Void

    var body: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            Button(action: action) {
                Text(title)
                    .font(.system(size: small ? 13 : 14.5, weight: .medium))
                    .foregroundColor(danger ? ThemePalette.badFg(scheme) : .primary)
                    .frame(maxWidth: small ? nil : .infinity)
                    .frame(height: small ? 24 : 32)
            }
            .buttonStyle(.glass)
        } else {
            legacyButton
        }
        #else
        legacyButton
        #endif
    }

    private var legacyButton: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: small ? 13 : 14.5, weight: .medium))
                .foregroundColor(danger ? ThemePalette.badFg(scheme) : .primary)
                .frame(maxWidth: small ? nil : .infinity)
                .padding(.horizontal, small ? 12 : 14)
                .frame(height: small ? 32 : 44)
                .background(scheme == .dark ? Color.white.opacity(0.08) : Color.white.opacity(0.55))
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(ThemePalette.line(scheme), lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
    }
}

struct GlassSectionFoot: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundColor(.secondary)
            .lineSpacing(3)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
    }
}

struct GlassCardHead: View {
    let title: String
    var hint: String? = nil
    var trailingTitle: String? = nil
    var trailingAction: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                if let hint = hint, !hint.isEmpty {
                    Text(hint)
                        .font(.system(size: 12.5))
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
            if let tTitle = trailingTitle, let tAction = trailingAction {
                Button(tTitle, action: tAction)
                    .font(.system(size: 14, weight: .medium))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

struct GlassKeyValueRow: View {
    let label: String
    let value: String
    var tone: StatusBadge.Tone = .neutral
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 12) {
            Text(label)
                .font(.system(size: 14.5))
                .foregroundColor(.primary)
            Spacer(minLength: 8)
            Text(value)
                .font(.system(size: 14.5))
                .foregroundColor(valueColor)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 46)
    }

    private var valueColor: Color {
        switch tone {
        case .good: return ThemePalette.goodFg(scheme)
        case .bad: return ThemePalette.badFg(scheme)
        case .warn: return ThemePalette.warnFg(scheme)
        case .accent: return ThemePalette.link(scheme)
        case .neutral: return .secondary
        }
    }
}

struct GlassBoxedList<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        let inner = VStack(alignment: .leading, spacing: 0) {
            content
        }
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            inner
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        } else {
            legacyBoxed(inner)
        }
        #else
        legacyBoxed(inner)
        #endif
    }

    private func legacyBoxed<V: View>(_ inner: V) -> some View {
        inner
            .background(scheme == .dark ? Color.white.opacity(0.055) : Color(red: 15/255, green: 23/255, blue: 42/255).opacity(0.045))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(scheme == .dark ? Color.white.opacity(0.14) : Color(red: 15/255, green: 23/255, blue: 42/255).opacity(0.12), lineWidth: 0.5)
            )
    }
}

extension View {
    @ViewBuilder
    func hideEditorBackground() -> some View {
        self.scrollContentBackground(.hidden)
    }

    @ViewBuilder
    func liquidGlassCapsule(interactive: Bool = false) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            self.glassEffect(interactive ? .regular.interactive() : .regular, in: Capsule())
        } else {
            self
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
        }
        #else
        self
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
        #endif
    }

    @ViewBuilder
    func liquidGlassTabBarBackground() -> some View {
        if #available(iOS 16.0, *) {
            self.toolbarBackground(.hidden, for: .tabBar)
        } else {
            self
        }
    }

    func ambientBackdrop(look: PanelLook) -> some View {
        ZStack {
            AmbientBackground(look: look)
            self
        }
    }
}
