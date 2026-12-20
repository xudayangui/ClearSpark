import Foundation

enum SidebarTab: String, CaseIterable, Identifiable {
    case dashboard = "概览"
    case smartClean = "智能清理"
    case uninstaller = "应用卸载"
    case aiAdvisor = "AI 防误删"
    case about = "关于与许可"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .dashboard: return "gauge.with.dots.needle.bottom.50percent"
        case .smartClean: return "sparkles"
        case .uninstaller: return "shippingbox"
        case .aiAdvisor: return "brain.head.profile"
        case .about: return "info.circle"
        }
    }
}

enum RiskLevel: String, Sendable, Comparable {
    case safe = "安全"
    case caution = "谨慎"
    case protected = "受保护"

    private var rank: Int {
        switch self {
        case .safe: return 0
        case .caution: return 1
        case .protected: return 2
        }
    }

    static func < (lhs: RiskLevel, rhs: RiskLevel) -> Bool {
        lhs.rank < rhs.rank
    }
}

enum CleanCategory: String, CaseIterable, Identifiable, Sendable {
    case systemCache = "用户缓存与日志"
    case devTools = "开发工具缓存"
    case aiTools = "本地 AI 缓存"
    case trash = "废纸篓"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .systemCache: return "folder.badge.gearshape"
        case .devTools: return "hammer"
        case .aiTools: return "cpu"
        case .trash: return "trash"
        }
    }

    var subtitle: String {
        switch self {
        case .systemCache: return "应用缓存、崩溃与运行日志，删除后会自动重建"
        case .devTools: return "Xcode DerivedData、Homebrew、npm、pip 等构建缓存"
        case .aiTools: return "本地 AI 客户端与模型工具的缓存和日志（默认保护模型权重）"
        case .trash: return "已移入废纸篓但尚未清空的文件"
        }
    }
}

struct CleanItem: Identifiable, Sendable, Hashable {
    let id: String
    let name: String
    let path: String
    let category: CleanCategory
    let sizeBytes: Int64
    let risk: RiskLevel
    let explanation: String
    var isSelected: Bool

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: sizeBytes, countStyle: .file)
    }
}

struct InstalledAppInfo: Identifiable, Sendable, Hashable {
    let id: String
    let name: String
    let bundleIdentifier: String?
    let appPath: String
    let appSizeBytes: Int64
    var leftovers: [AppLeftoverItem]

    var totalSizeBytes: Int64 {
        appSizeBytes + leftovers.reduce(0) { $0 + $1.sizeBytes }
    }

    var selectedLeftoversCount: Int {
        leftovers.filter(\.isSelected).count
    }

    var selectedTotalSizeBytes: Int64 {
        appSizeBytes + leftovers.filter(\.isSelected).reduce(0) { $0 + $1.sizeBytes }
    }

    var formattedAppSize: String {
        ByteCountFormatter.string(fromByteCount: appSizeBytes, countStyle: .file)
    }

    var formattedTotalSize: String {
        ByteCountFormatter.string(fromByteCount: totalSizeBytes, countStyle: .file)
    }

    var formattedSelectedTotalSize: String {
        ByteCountFormatter.string(fromByteCount: selectedTotalSizeBytes, countStyle: .file)
    }
}

struct AppLeftoverItem: Identifiable, Sendable, Hashable {
    let id: String
    let label: String
    let path: String
    let sizeBytes: Int64
    var isSelected: Bool = true

    var formattedSize: String {
        ByteCountFormatter.string(fromByteCount: sizeBytes, countStyle: .file)
    }
}

struct DiskUsageInfo: Sendable {
    let totalBytes: Int64
    let availableBytes: Int64

    var usedBytes: Int64 { max(0, totalBytes - availableBytes) }

    var usedRatio: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0, max(0.0, Double(usedBytes) / Double(totalBytes)))
    }

    var totalText: String { ByteCountFormatter.string(fromByteCount: totalBytes, countStyle: .file) }
    var usedText: String { ByteCountFormatter.string(fromByteCount: usedBytes, countStyle: .file) }
    var availableText: String { ByteCountFormatter.string(fromByteCount: availableBytes, countStyle: .file) }

    static func current() -> DiskUsageInfo {
        let url = URL(fileURLWithPath: "/")
        let values = try? url.resourceValues(forKeys: [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey,
        ])
        let total = Int64(values?.volumeTotalCapacity ?? 0)
        let available = values?.volumeAvailableCapacityForImportantUsage
            ?? Int64(values?.volumeAvailableCapacity ?? 0)
        return DiskUsageInfo(totalBytes: total, availableBytes: available)
    }
}

struct CleanupSummary: Sendable {
    let freedBytes: Int64
    let successCount: Int
    let failedPaths: [String]

    var formattedFreed: String {
        ByteCountFormatter.string(fromByteCount: freedBytes, countStyle: .file)
    }
}
