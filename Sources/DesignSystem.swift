import AppKit
import SwiftUI

// MARK: - ClearSpark Design Tokens (Operate Mode · Restrained Native macOS)

enum CSTheme {
    // 品牌强调色：清澈海青蓝（仅用于主操作、当前选中与状态指示）
    static let accent = Color(red: 0.06, green: 0.50, blue: 0.66)
    static let safe = Color(red: 0.14, green: 0.64, blue: 0.36)
    static let caution = Color(red: 0.85, green: 0.53, blue: 0.08)
    static let danger = Color(red: 0.84, green: 0.24, blue: 0.24)

    // 双层原生中性表面
    static let canvasBackground = Color(nsColor: .windowBackgroundColor)
    static let surfaceElevated = Color(nsColor: .controlBackgroundColor)
    static let hairline = Color.primary.opacity(0.08)
    static let subtleFill = Color.primary.opacity(0.04)
    static let hoverFill = Color.primary.opacity(0.055)

    // 间距节奏
    static let pagePadding: CGFloat = 24
    static let sectionGap: CGFloat = 24
    static let groupGap: CGFloat = 10
    static let cornerRadius: CGFloat = 10
}

// MARK: - Reusable Native Components

/// 无笨重嵌套边框的轻量化内容表面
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

/// 分段式存储空间进度条（已用 / 已发现可清理 / 剩余可用）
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
            let cleanW = cleanableBytes > 0 ? max(4, w * cleanableRatio) : 0

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(Color.primary.opacity(0.08))

                HStack(spacing: 1.5) {
                    if baseW > 0 {
                        Rectangle()
                            .fill(Color.primary.opacity(0.32))
                            .frame(width: baseW)
                    }
                    if cleanW > 0 {
                        Rectangle()
                            .fill(CSTheme.accent)
                            .frame(width: min(cleanW, max(0, w - baseW)))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            }
        }
        .frame(height: 10)
    }
}

/// 语义化风险徽章（克制低饱和底色 + 高对比文字）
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
        Text(risk.rawValue)
            .font(.system(size: 11, weight: .semibold))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(tint.opacity(0.14), in: Capsule())
            .foregroundStyle(tint)
    }
}

/// 分类筛选胶囊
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
                        .foregroundStyle(isSelected ? CSTheme.accent.opacity(0.85) : .secondary)
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(isSelected ? CSTheme.accent.opacity(0.14) : CSTheme.subtleFill)
            )
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? CSTheme.accent.opacity(0.45) : CSTheme.hairline, lineWidth: 1)
            )
            .foregroundStyle(isSelected ? CSTheme.accent : .primary)
        }
        .buttonStyle(.plain)
    }
}

/// 紧凑水平指标项（等宽数字对齐）
struct CSInlineStat: View {
    let dotColor: Color?
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 6) {
            if let dotColor {
                Circle()
                    .fill(dotColor)
                    .frame(width: 7, height: 7)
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

/// 概览快捷操作行（替代笨重的 2×2 等大卡片）
struct CSActionRow: View {
    let icon: String
    let tint: Color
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
                        .fill(tint.opacity(0.13))
                        .frame(width: 34, height: 34)
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(tint)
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

/// 轻量空状态（引导操作而非干瘪文案）
struct CSEmptyState: View {
    let icon: String
    let title: String
    let description: String
    let buttonTitle: String?
    let action: (() -> Void)?

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 28, weight: .light))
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
                    .buttonStyle(.borderedProminent)
                    .tint(CSTheme.accent)
                    .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(32)
    }
}
