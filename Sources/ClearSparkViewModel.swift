import AppKit
import Foundation
import SwiftUI

@MainActor
final class ClearSparkViewModel: ObservableObject {
    @Published var selectedTab: SidebarTab = .dashboard
    @Published var diskUsage: DiskUsageInfo = .current()
    @Published var metrics: SystemMetrics = .initial
    @Published var hasFullDiskAccess: Bool = ScannerEngine.hasFullDiskAccess()

    // 智能清理状态（含实时进度与取消）
    @Published var cleanItems: [CleanItem] = []
    @Published var isScanningClean: Bool = false
    @Published var scanProgress: Double = 0
    @Published var scanStatusText: String = ""
    @Published var isCleaning: Bool = false
    @Published var selectedCategoryFilter: CleanCategory? = nil
    @Published var lastSummary: CleanupSummary? = nil
    @Published var showCleanConfirm: Bool = false

    // 应用卸载状态
    @Published var installedApps: [InstalledAppInfo] = []
    @Published var isScanningApps: Bool = false
    @Published var appSearchText: String = ""
    @Published var selectedAppId: String? = nil
    @Published var showUninstallConfirm: Bool = false

    // AI 防误删状态（真 AI 分析 + 本地规则兜底）
    @Published var inspectedItem: CleanItem? = nil
    @Published var aiConfig: AIConfig = .load()
    @Published var aiResultsByPath: [String: String] = [:]
    @Published var isAnalyzingAI: Bool = false
    @Published var aiErrorText: String? = nil
    @Published var showAISettings: Bool = false
    @Published var hoveredActionId: String? = nil
    @Published var hoveredCleanItemId: String? = nil
    @Published var copiedToast: String? = nil

    private let monitor = SystemMonitor()
    private var monitorTask: Task<Void, Never>?
    private var scanTask: Task<Void, Never>?

    init() {
        startMonitoring()
    }

    var filteredCleanItems: [CleanItem] {
        guard let filter = selectedCategoryFilter else { return cleanItems }
        return cleanItems.filter { $0.category == filter }
    }

    var selectedCleanItems: [CleanItem] {
        cleanItems.filter { $0.isSelected && $0.risk != .protected }
    }

    var totalScannableBytes: Int64 {
        cleanItems.filter { $0.risk != .protected }.reduce(0) { $0 + $1.sizeBytes }
    }

    var selectedCleanBytes: Int64 {
        selectedCleanItems.reduce(0) { $0 + $1.sizeBytes }
    }

    var filteredApps: [InstalledAppInfo] {
        let query = appSearchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return installedApps }
        return installedApps.filter {
            $0.name.lowercased().contains(query)
            || ($0.bundleIdentifier?.lowercased().contains(query) ?? false)
        }
    }

    var selectedApp: InstalledAppInfo? {
        installedApps.first { $0.id == selectedAppId }
    }

    var currentAIResult: String? {
        guard let path = inspectedItem?.path else { return nil }
        return aiResultsByPath[path]
    }

    func startMonitoring() {
        guard monitorTask == nil else { return }
        let mon = monitor
        monitorTask = Task { [weak self] in
            // 首次采样初始化 CPU 基线，间隔 0.4s 取真实读数
            _ = await Task.detached(priority: .utility) { mon.sample() }.value
            try? await Task.sleep(nanoseconds: 400_000_000)
            while !Task.isCancelled {
                let sample = await Task.detached(priority: .utility) { mon.sample() }.value
                guard let self else { break }
                self.metrics = sample
                self.diskUsage = sample.disk
                try? await Task.sleep(nanoseconds: 3_000_000_000)
            }
        }
    }

    func refreshSystemStatus() {
        let sample = monitor.sample()
        metrics = sample
        diskUsage = sample.disk
        hasFullDiskAccess = ScannerEngine.hasFullDiskAccess()
    }

    func startSmartScan() {
        guard !isScanningClean else { return }
        isScanningClean = true
        scanProgress = 0
        scanStatusText = "正在初始化扫描目录..."
        lastSummary = nil

        let progressHandler: @Sendable (Double, String) -> Void = { [weak self] progress, label in
            Task { @MainActor in
                self?.scanProgress = progress
                self?.scanStatusText = label
            }
        }

        scanTask = Task { [weak self] in
            let items = await Task.detached(priority: .userInitiated) {
                ScannerEngine.scanCleanableItems(onProgress: progressHandler)
            }.value
            let cancelled = Task.isCancelled
            guard let self else { return }
            self.cleanItems = items
            self.isScanningClean = false
            self.scanTask = nil
            self.scanStatusText = cancelled ? "已取消扫描（保留已扫描结果）" : "扫描完成"
            self.refreshSystemStatus()
            if self.inspectedItem == nil {
                self.inspectedItem = items.first
            }
        }
    }

    func cancelSmartScan() {
        scanTask?.cancel()
        scanStatusText = "正在取消..."
    }

    func toggleItem(_ item: CleanItem) {
        guard item.risk != .protected,
              let idx = cleanItems.firstIndex(where: { $0.id == item.id }) else { return }
        cleanItems[idx].isSelected.toggle()
    }

    func selectSafeItemsOnly() {
        for idx in cleanItems.indices {
            cleanItems[idx].isSelected = (cleanItems[idx].risk == .safe)
        }
    }

    func clearSelection() {
        for idx in cleanItems.indices {
            cleanItems[idx].isSelected = false
        }
    }

    func executeSelectedClean() {
        let paths = selectedCleanItems.map(\.path)
        guard !paths.isEmpty, !isCleaning else { return }
        isCleaning = true
        Task.detached(priority: .userInitiated) { [weak self] in
            let summary = ScannerEngine.moveToTrash(paths: paths)
            let updatedItems = ScannerEngine.scanCleanableItems()
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.lastSummary = summary
                self.cleanItems = updatedItems
                self.isCleaning = false
                self.refreshSystemStatus()
            }
        }
    }

    func startAppScan() {
        guard !isScanningApps else { return }
        isScanningApps = true
        Task.detached(priority: .userInitiated) { [weak self] in
            let apps = ScannerEngine.scanInstalledApps()
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.installedApps = apps
                self.isScanningApps = false
                if self.selectedAppId == nil {
                    self.selectedAppId = apps.first?.id
                }
            }
        }
    }

    func uninstallSelectedApp() {
        guard let app = selectedApp else { return }
        let paths = [app.appPath] + app.leftovers.filter(\.isSelected).map(\.path)
        Task.detached(priority: .userInitiated) { [weak self] in
            let summary = ScannerEngine.moveToTrash(paths: paths)
            let updatedApps = ScannerEngine.scanInstalledApps()
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.lastSummary = summary
                self.installedApps = updatedApps
                self.selectedAppId = updatedApps.first?.id
                self.refreshSystemStatus()
            }
        }
    }

    func applyAIPreset(_ preset: AIProviderPreset) {
        aiConfig.preset = preset
        aiConfig.endpointURL = preset.defaultBaseURL
        aiConfig.modelName = preset.defaultModel
        aiConfig.save()
        aiErrorText = nil
    }

    func saveAIConfig() {
        aiConfig.save()
        showToast("AI 引擎配置已保存到本机")
    }

    func runAIAnalysis(for item: CleanItem) {
        guard !isAnalyzingAI else { return }
        aiConfig.save()
        isAnalyzingAI = true
        aiErrorText = nil
        let configSnapshot = aiConfig
        Task { [weak self] in
            do {
                let text = try await AIAdvisorService.analyze(item: item, config: configSnapshot)
                await MainActor.run {
                    self?.aiResultsByPath[item.path] = text
                    self?.isAnalyzingAI = false
                }
            } catch {
                await MainActor.run {
                    self?.aiErrorText = error.localizedDescription
                    self?.isAnalyzingAI = false
                }
            }
        }
    }

    func revealInFinder(_ path: String) {
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
    }

    func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    func activateMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        if let win = NSApp.windows.first(where: { $0.canBecomeMain }) {
            win.makeKeyAndOrderFront(nil)
        }
    }

    func copyAIReviewPrompt(for item: CleanItem?) {
        let text: String
        if let item {
            text = """
            请帮我做一次 macOS 清理防误删风险评估：
            - 目录名称：\(item.name)
            - 完整路径：\(item.path)
            - 占用空间：\(item.formattedSize)
            - 本地初步分级：\(item.risk.rawValue)

            请用简洁中文回答：
            1. 这个目录是哪个软件或系统组件生成的？
            2. 移入废纸篓后会有什么影响（是否会丢失登录态、配置或模型权重）？
            3. 给出明确建议：推荐清理 / 谨慎清理 / 不建议清理。
            """
        } else {
            let topList = cleanItems.prefix(8).map { "- \($0.path)（\($0.formattedSize)，\($0.risk.rawValue)）" }.joined(separator: "\n")
            text = """
            以下是 ClearSpark 扫描出的 macOS 大体积缓存目录，请帮我逐条判断哪些可以放心移入废纸篓、哪些需要保留：
            \(topList.isEmpty ? "（请先在 ClearSpark 中执行一次扫描）" : topList)
            """
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        showToast("已复制 AI 防误删评估提示词")
    }

    private func showToast(_ message: String) {
        copiedToast = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak self] in
            if self?.copiedToast == message {
                self?.copiedToast = nil
            }
        }
    }
}
