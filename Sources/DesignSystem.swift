import AppKit
import SwiftUI

// MARK: - ClearSpark Design Tokens (Apple Native Clear Blue · System Settings / Things 3 Aesthetic)

enum CSTheme {
    private static func dynamicColor(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        })
    }

    // Apple 原生清透蓝
    static let accent = dynamicColor(
        light: NSColor(srgbRed: 0.0, green: 0.478, blue: 1.0, alpha: 1.0),     // #007AFF
        dark: NSColor(srgbRed: 0.039, green: 0.518, blue: 1.0, alpha: 1.0)   // #0A84FF
    )

    static let accentForeground = Color.white

    // Apple 原生中性表面
    static let canvasBackground = dynamicColor(
        light: NSColor(srgbRed: 0.961, green: 0.961, blue: 0.969, alpha: 1.0), // #F5F5F7
        dark: NSColor(srgbRed: 0.086, green: 0.086, blue: 0.094, alpha: 1.0)   // #161618
    )

    static let surfaceElevated = dynamicColor(
        light: NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),       // #FFFFFF
        dark: NSColor(srgbRed: 0.122, green: 0.122, blue: 0.133, alpha: 1.0)   // #1F1F22
    )

    static let hairline = dynamicColor(
        light: NSColor(srgbRed: 0.0, green: 0.0, blue: 0.0, alpha: 0.08),
        dark: NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.10)
    )

    static let subtleFill = dynamicColor(
        light: NSColor(srgbRed: 0.0, green: 0.0, blue: 0.0, alpha: 0.035),
        dark: NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.055)
    )

    static let hoverFill = dynamicColor(
        light: NSColor(srgbRed: 0.0, green: 0.0, blue: 0.0, alpha: 0.045),
        dark: NSColor(srgbRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.075)
    )

    // Apple 原生语义色
    static let safe = dynamicColor(
        light: NSColor(srgbRed: 0.141, green: 0.541, blue: 0.239, alpha: 1.0), // #248A3D
        dark: NSColor(srgbRed: 0.188, green: 0.820, blue: 0.345, alpha: 1.0)    // #30D158
    )

    static let caution = dynamicColor(
        light: NSColor(srgbRed: 0.788, green: 0.478, blue: 0.0, alpha: 1.0),   // #C97A00
        dark: NSColor(srgbRed: 1.0, green: 0.624, blue: 0.039, alpha: 1.0)      // #FF9F0A
    )

    static let danger = dynamicColor(
        light: NSColor(srgbRed: 0.843, green: 0.0, blue: 0.082, alpha: 1.0),   // #D70015
        dark: NSColor(srgbRed: 1.0, green: 0.271, blue: 0.227, alpha: 1.0)      // #FF453A
    )

    static let storageCleanable = accent

    static let storageUsed = dynamicColor(
        light: NSColor(srgbRed: 0.820, green: 0.820, blue: 0.839, alpha: 1.0), // #D1D1D6
        dark: NSColor(srgbRed: 0.227, green: 0.227, blue: 0.235, alpha: 1.0)   // #3A3A3C
    )

    // 间距节奏
    static let pagePadding: CGFloat = 24
    static let sectionGap: CGFloat = 22
    static let cornerRadius: CGFloat = 10
}

// MARK: - Monochrome Button Styles

struct CSPrimaryButtonStyle: ButtonStyle {
    var destructive: Bool = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .semibold))
            .padding(.horizontal, 13)
            .padding(.vertical, 6.5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(destructive ? CSTheme.danger : CSTheme.accent)
            )
            .foregroundStyle(destructive ? Color.white : CSTheme.accentForeground)
            .opacity(!isEnabled ? 0.42 : (configuration.isPressed ? 0.82 : 1.0))
    }
}

struct CSSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .medium))
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill((isEnabled && configuration.isPressed) ? CSTheme.hoverFill : CSTheme.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(CSTheme.hairline, lineWidth: 1)
            )
            .foregroundStyle(isEnabled ? Color.primary : Color.secondary.opacity(0.6))
            .opacity(isEnabled ? 1.0 : 0.65)
    }
}

// MARK: - Reusable Minimalist Components

struct CSSurface<Content: View>: View {
    let padding: CGFloat
    let content: Content

    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: CSTheme.cornerRadius, style: .continuous)
                    .fill(CSTheme.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: CSTheme.cornerRadius, style: .continuous)
                    .strokeBorder(CSTheme.hairline, lineWidth: 1)
            )
    }
}

/// 分段式存储空间进度条（石墨灰已用 + 高对比纯黑/白可清理 + 留白可用）
struct CSSegmentedStorageBar: View {
    let totalBytes: Int64
    let usedBytes: Int64
    let cleanableBytes: Int64

    private var nonCleanableUsedRatio: Double {
        guard totalBytes > 0 else { return 0 }
        let baseUsed = max(0, usedBytes - cleanableBytes)
        return min(1.0, max(0.0, Double(baseUsed) / Double(totalBytes)))
    }

    private var cleanableRatio: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0 - nonCleanableUsedRatio, max(0.0, Double(cleanableBytes) / Double(totalBytes)))
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let baseW = max(0, w * nonCleanableUsedRatio)
            let cleanW = cleanableBytes > 0 ? max(5, w * cleanableRatio) : 0

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(CSTheme.subtleFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(CSTheme.hairline, lineWidth: 0.75)
                    )

                HStack(spacing: 1.5) {
                    if baseW > 0 {
                        Rectangle()
                            .fill(CSTheme.storageUsed)
                            .frame(width: baseW)
                    }
                    if cleanW > 0 {
                        Rectangle()
                            .fill(CSTheme.storageCleanable)
                            .frame(width: min(cleanW, max(0, w - baseW)))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
            }
        }
        .frame(height: 9)
    }
}

/// 极克制语义化风险徽章（中性细框 + 语义小点/文字）
struct CSRiskBadge: View {
    let risk: RiskLevel

    private var tint: Color {
        switch risk {
        case .safe: return CSTheme.safe
        case .caution: return CSTheme.caution
        case .protected: return .secondary
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(tint)
                .frame(width: 5.5, height: 5.5)
            Text(risk.rawValue)
                .font(.system(size: 11, weight: .semibold))
        }
        .padding(.horizontal, 7.5)
        .padding(.vertical, 2)
        .background(tint.opacity(0.13), in: Capsule())
        .foregroundStyle(tint)
        .fixedSize()
    }
}

/// 黑白高对比分类筛选胶囊
struct CSCategoryChip: View {
    let title: String
    let subtitle: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 11, weight: .regular).monospacedDigit())
                        .foregroundStyle(isSelected ? CSTheme.accentForeground.opacity(0.72) : .secondary)
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(isSelected ? CSTheme.accent : CSTheme.surfaceElevated)
            )
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? Color.clear : CSTheme.hairline, lineWidth: 1)
            )
            .foregroundStyle(isSelected ? CSTheme.accentForeground : .primary)
        }
        .buttonStyle(.plain)
    }
}

/// 紧凑水平指标项
struct CSInlineStat: View {
    let dotColor: Color?
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 6) {
            if let dotColor {
                Circle()
                    .fill(dotColor)
                    .frame(width: 6.5, height: 6.5)
            }
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(.primary)
        }
    }
}

/// 单色极简快捷操作行
struct CSActionRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let trailingMeta: String
    let isHovered: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(CSTheme.accent.opacity(0.11))
                        .frame(width: 34, height: 34)
                    Image(systemName: icon)
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundStyle(CSTheme.accent)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                if !trailingMeta.isEmpty {
                    Text(trailingMeta)
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isHovered ? CSTheme.hoverFill : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// 轻量极简空状态
struct CSEmptyState: View {
    let icon: String
    let title: String
    let description: String
    let buttonTitle: String?
    let action: (() -> Void)?

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(.secondary)
                .padding(.bottom, 2)
            Text(title)
                .font(.system(size: 15, weight: .semibold))
            Text(description)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 380)
            if let buttonTitle, let action {
                Button(buttonTitle, action: action)
                    .buttonStyle(CSPrimaryButtonStyle())
                    .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(32)
    }
}
