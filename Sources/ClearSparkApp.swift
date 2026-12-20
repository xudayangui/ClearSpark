import AppKit
import SwiftUI

@main
struct ClearSparkApp: App {
    @StateObject private var vm = ClearSparkViewModel()

    var body: some Scene {
        WindowGroup("ClearSpark") {
            MainContentView(vm: vm)
                .tint(CSTheme.accent)
                .frame(minWidth: 940, minHeight: 620)
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1040, height: 680)

        MenuBarExtra {
            MenuBarMonitorView(vm: vm)
                .tint(CSTheme.accent)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                Text(vm.diskUsage.availableText)
                    .monospacedDigit()
            }
        }
        .menuBarExtraStyle(.window)
    }
}

// MARK: - Menu Bar Monitor Popover

struct MenuBarMonitorView: View {
    @ObservedObject var vm: ClearSparkViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(CSTheme.accent)
                    Text("ClearSpark")
                        .font(.system(size: 13.5, weight: .semibold))
                }
                Spacer()
                Button {
                    vm.refreshSystemStatus()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12))
                }
                .buttonStyle(.borderless)
                .help("刷新系统指标")
            }

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                MenuBarMetricRow(
                    title: "CPU 负载",
                    detail: String(format: "%.1f%%", vm.metrics.cpuUsagePercent),
                    progress: vm.metrics.cpuUsagePercent / 100.0,
                    tint: vm.metrics.cpuUsagePercent > 80 ? CSTheme.danger : CSTheme.accent
                )
                MenuBarMetricRow(
                    title: "内存占用",
                    detail: "\(vm.metrics.memoryUsedText) / \(vm.metrics.memoryTotalText)",
                    progress: vm.metrics.memoryRatio,
                    tint: vm.metrics.memoryRatio > 0.85 ? CSTheme.caution : CSTheme.safe
                )
                MenuBarMetricRow(
                    title: "磁盘已用",
                    detail: "\(vm.diskUsage.usedText) / \(vm.diskUsage.totalText)（剩 \(vm.diskUsage.availableText)）",
                    progress: vm.diskUsage.usedRatio,
                    tint: vm.diskUsage.usedRatio > 0.85 ? CSTheme.danger : CSTheme.accent
                )
            }

            Divider()

            HStack(spacing: 8) {
                Button {
                    vm.activateMainWindow()
                    vm.selectedTab = .smartClean
                    vm.startSmartScan()
                } label: {
                    Label("一键扫描", systemImage: "sparkles")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(CSPrimaryButtonStyle())

                Button("主窗口") {
                    vm.activateMainWindow()
                }
                .buttonStyle(CSSecondaryButtonStyle())
            }

            HStack {
                Text("v1.0.0 · 本地零遥测")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("退出") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.link)
                .font(.caption)
            }
        }
        .padding(14)
        .frame(width: 288)
    }
}

struct MenuBarMetricRow: View {
    let title: String
    let detail: String
    let progress: Double
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title)
                    .font(.caption.weight(.medium))
                Spacer()
                Text(detail)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(tint)
                        .frame(width: geo.size.width * min(1.0, max(0.0, progress)))
                }
            }
            .frame(height: 5)
        }
    }
}

// MARK: - Main App Shell

struct MainContentView: View {
    @ObservedObject var vm: ClearSparkViewModel

    var body: some View {
        NavigationSplitView {
            List(SidebarTab.allCases, selection: $vm.selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
                    .font(.system(size: 13, weight: .medium))
                    .padding(.vertical, 2)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 176, ideal: 196)
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 8) {
                    Divider()
                    HStack(spacing: 7) {
                        Circle()
                            .fill(vm.hasFullDiskAccess ? CSTheme.safe : CSTheme.caution)
                            .frame(width: 7, height: 7)
                        Text(vm.hasFullDiskAccess ? "完全磁盘权限正常" : "部分目录受限")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button {
                            vm.refreshSystemStatus()
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.borderless)
                        .help("刷新磁盘与权限状态")
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
        } detail: {
            ZStack(alignment: .top) {
                Group {
                    switch vm.selectedTab {
                    case .dashboard:
                        DashboardView(vm: vm)
                    case .smartClean:
                        SmartCleanView(vm: vm)
                    case .uninstaller:
                        UninstallerView(vm: vm)
                    case .aiAdvisor:
                        AIAdvisorView(vm: vm)
                    case .about:
                        AboutView(vm: vm)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(CSTheme.canvasBackground)

                if let toast = vm.copiedToast {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(CSTheme.safe)
                        Text(toast)
                            .font(.callout.weight(.medium))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(.regularMaterial, in: Capsule())
                    .overlay(Capsule().strokeBorder(CSTheme.hairline, lineWidth: 1))
                    .shadow(color: .black.opacity(0.08), radius: 10, x: 0, y: 4)
                    .padding(.top, 14)
                }
            }
        }
        .onAppear {
            vm.refreshSystemStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            vm.refreshSystemStatus()
        }
    }
}

// MARK: - Dashboard (Restrained Storage-First Layout)

struct DashboardView: View {
    @ObservedObject var vm: ClearSparkViewModel

    private var cleanableText: String {
        vm.cleanItems.isEmpty
            ? "未扫描"
            : ByteCountFormatter.string(fromByteCount: vm.totalScannableBytes, countStyle: .file)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSTheme.sectionGap) {
                // 顶部标题与主行动
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("存储与系统概览")
                            .font(.system(size: 24, weight: .bold))
                        Text("纯本地扫描 · 所有清理默认移入废纸篓 · 关键目录硬编码保护")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        vm.selectedTab = .smartClean
                        vm.startSmartScan()
                    } label: {
                        Label(vm.isScanningClean ? "正在扫描..." : "开始智能扫描", systemImage: "sparkles")
                    }
                    .buttonStyle(CSPrimaryButtonStyle())
                    .disabled(vm.isScanningClean)
                }

                // 存储分段条 + 实时系统指标（无嵌套单层表面）
                CSSurface(padding: 18) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("Macintosh HD")
                                .font(.system(size: 14, weight: .semibold))
                            Spacer()
                            Text("可用 \(vm.diskUsage.availableText)")
                                .font(.system(size: 14, weight: .semibold).monospacedDigit())
                                .foregroundStyle(.primary)
                            Text("/ \(vm.diskUsage.totalText)")
                                .font(.callout.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }

                        CSSegmentedStorageBar(
                            totalBytes: vm.diskUsage.totalBytes,
                            usedBytes: vm.diskUsage.usedBytes,
                            cleanableBytes: vm.totalScannableBytes
                        )

                        HStack(spacing: 18) {
                            CSInlineStat(dotColor: CSTheme.storageUsed, label: "已使用", value: vm.diskUsage.usedText)
                            CSInlineStat(dotColor: CSTheme.storageCleanable, label: "可释放缓存", value: cleanableText)
                            CSInlineStat(dotColor: Color.primary.opacity(0.14), label: "剩余可用", value: vm.diskUsage.availableText)
                            Spacer()
                        }

                        Divider()

                        HStack(spacing: 24) {
                            CSInlineStat(
                                dotColor: vm.metrics.cpuUsagePercent > 80 ? CSTheme.danger : Color.primary.opacity(0.45),
                                label: "CPU 负载",
                                value: String(format: "%.1f%%", vm.metrics.cpuUsagePercent)
                            )
                            CSInlineStat(
                                dotColor: vm.metrics.memoryRatio > 0.85 ? CSTheme.caution : Color.primary.opacity(0.45),
                                label: "内存占用",
                                value: "\(vm.metrics.memoryUsedText) / \(vm.metrics.memoryTotalText)"
                            )
                            Spacer()
                            Text("每 3 秒自动采样")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }

                // 权限状态条（紧凑单行）
                if !vm.hasFullDiskAccess {
                    HStack(spacing: 12) {
                        Image(systemName: "lock.shield")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(CSTheme.caution)
                        Text("开启「完全磁盘访问权限」可覆盖更多系统与应用残留目录（授权后若状态未更新，请重启 ClearSpark）。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("前往系统设置") {
                            vm.openFullDiskAccessSettings()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(CSTheme.caution.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(CSTheme.caution.opacity(0.22), lineWidth: 1)
                    )
                }

                // 维护任务列表（替代 2×2 等大模板卡片）
                VStack(alignment: .leading, spacing: 10) {
                    Text("清理与维护")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)

                    CSSurface(padding: 6) {
                        VStack(spacing: 2) {
                            CSActionRow(
                                icon: "sparkles",
                                title: "智能清理引擎",
                                subtitle: "分类扫描系统缓存、Xcode / Homebrew / npm 与本地 AI 缓存，默认仅勾选安全项",
                                trailingMeta: vm.cleanItems.isEmpty ? "去扫描" : "\(vm.cleanItems.count) 项 · \(cleanableText)",
                                isHovered: vm.hoveredActionId == "clean"
                            ) {
                                vm.selectedTab = .smartClean
                                if vm.cleanItems.isEmpty { vm.startSmartScan() }
                            }
                            .onHover { hovering in
                                if hovering { vm.hoveredActionId = "clean" }
                                else if vm.hoveredActionId == "clean" { vm.hoveredActionId = nil }
                            }

                            Divider().padding(.leading, 56)

                            CSActionRow(
                                icon: "shippingbox",
                                title: "应用深度卸载",
                                subtitle: "列出 /Applications 第三方应用并自动关联 ~/Library 残留，整套移入废纸篓",
                                trailingMeta: vm.installedApps.isEmpty ? "查看列表" : "\(vm.installedApps.count) 个应用",
                                isHovered: vm.hoveredActionId == "uninstall"
                            ) {
                                vm.selectedTab = .uninstaller
                                if vm.installedApps.isEmpty { vm.startAppScan() }
                            }
                            .onHover { hovering in
                                if hovering { vm.hoveredActionId = "uninstall" }
                                else if vm.hoveredActionId == "uninstall" { vm.hoveredActionId = nil }
                            }

                            Divider().padding(.leading, 56)

                            CSActionRow(
                                icon: "brain.head.profile",
                                title: "AI 防误删评估",
                                subtitle: "直连本地免费 Ollama 或云端模型，删除前用人话解释目录用途与影响",
                                trailingMeta: vm.aiConfig.modelName,
                                isHovered: vm.hoveredActionId == "ai"
                            ) {
                                vm.selectedTab = .aiAdvisor
                            }
                            .onHover { hovering in
                                if hovering { vm.hoveredActionId = "ai" }
                                else if vm.hoveredActionId == "ai" { vm.hoveredActionId = nil }
                            }

                            Divider().padding(.leading, 56)

                            CSActionRow(
                                icon: "checkmark.shield",
                                title: "硬编码安全护栏与开源许可",
                                subtitle: "锁定桌面、文稿、照片库、SSH 密钥与钥匙串，MIT 开源透明可审计",
                                trailingMeta: "v1.0.0",
                                isHovered: vm.hoveredActionId == "about"
                            ) {
                                vm.selectedTab = .about
                            }
                            .onHover { hovering in
                                if hovering { vm.hoveredActionId = "about" }
                                else if vm.hoveredActionId == "about" { vm.hoveredActionId = nil }
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: 960, alignment: .leading)
            .padding(CSTheme.pagePadding)
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Smart Clean

struct SmartCleanView: View {
    @ObservedObject var vm: ClearSparkViewModel

    private func categoryTotalSize(_ category: CleanCategory) -> String? {
        let bytes = vm.cleanItems.filter { $0.category == category }.reduce(0) { $0 + $1.sizeBytes }
        guard bytes > 0 else { return nil }
        return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    var body: some View {
        VStack(spacing: 0) {
            // 顶部工具栏
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("智能清理")
                        .font(.system(size: 20, weight: .bold))
                    Text("默认移入废纸篓可随时恢复 · 大模型权重标为谨慎不自动勾选")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("仅选安全项") { vm.selectSafeItemsOnly() }
                    .buttonStyle(CSSecondaryButtonStyle())
                    .disabled(vm.cleanItems.isEmpty || vm.isScanningClean)
                Button("清空勾选") { vm.clearSelection() }
                    .buttonStyle(CSSecondaryButtonStyle())
                    .disabled(vm.cleanItems.isEmpty || vm.isScanningClean)

                if vm.isScanningClean {
                    Button {
                        vm.cancelSmartScan()
                    } label: {
                        Label("取消扫描", systemImage: "xmark.circle")
                    }
                    .buttonStyle(CSSecondaryButtonStyle())
                } else {
                    Button {
                        vm.startSmartScan()
                    } label: {
                        Label("重新扫描", systemImage: "magnifyingglass")
                    }
                    .buttonStyle(CSPrimaryButtonStyle())
                    .disabled(vm.isCleaning)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 12)

            // 分类筛选胶囊（带体积汇总）
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    CSCategoryChip(
                        title: "全部",
                        subtitle: vm.cleanItems.isEmpty ? nil : "\(vm.cleanItems.count) 项",
                        isSelected: vm.selectedCategoryFilter == nil
                    ) {
                        vm.selectedCategoryFilter = nil
                    }
                    ForEach(CleanCategory.allCases) { cat in
                        CSCategoryChip(
                            title: cat.rawValue,
                            subtitle: categoryTotalSize(cat),
                            isSelected: vm.selectedCategoryFilter == cat
                        ) {
                            vm.selectedCategoryFilter = cat
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }

            Divider()

            // 清理结果横幅
            if let summary = vm.lastSummary {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        Image(systemName: summary.successCount > 0 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(summary.successCount > 0 ? CSTheme.safe : CSTheme.caution)
                        Text("已移入废纸篓 \(summary.successCount) 项（约 \(summary.formattedFreed)），清倒废纸篓后释放磁盘空间")
                            .font(.callout.weight(.medium))
                        if !summary.failedPaths.isEmpty {
                            Button(vm.showFailedDetails ? "收起跳过详情" : "查看 \(summary.failedPaths.count) 项跳过原因") {
                                vm.showFailedDetails.toggle()
                            }
                            .buttonStyle(.link)
                            .font(.caption)
                        }
                        Spacer()
                        if summary.successCount > 0 {
                            Button("打开废纸篓") { vm.openTrash() }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                        }
                        if !summary.failedPaths.isEmpty && !vm.hasFullDiskAccess {
                            Button("前往授权") { vm.openFullDiskAccessSettings() }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                        }
                        Button("关闭") {
                            vm.lastSummary = nil
                            vm.showFailedDetails = false
                        }
                        .buttonStyle(.borderless)
                        .font(.caption)
                    }

                    if vm.showFailedDetails && !summary.failedPaths.isEmpty {
                        VStack(alignment: .leading, spacing: 3) {
                            ForEach(summary.failedPaths, id: \.self) { reason in
                                Text("• \(reason)")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.leading, 26)
                        .padding(.top, 2)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 9)
                .background((summary.successCount > 0 ? CSTheme.safe : CSTheme.caution).opacity(0.09))
                Divider()
            }

            // 主列表 / 进度 / 空状态
            if vm.isScanningClean {
                VStack(spacing: 12) {
                    ProgressView(value: vm.scanProgress)
                        .frame(maxWidth: 340)
                    Text(String(format: "正在扫描 %.0f%%", vm.scanProgress * 100))
                        .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    Text(vm.scanStatusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .frame(maxWidth: 420)
                    Button("取消扫描") {
                        vm.cancelSmartScan()
                    }
                    .buttonStyle(.bordered)
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if vm.filteredCleanItems.isEmpty {
                CSEmptyState(
                    icon: "sparkles",
                    title: vm.cleanItems.isEmpty ? "尚未执行磁盘扫描" : "当前分类下没有可清理项目",
                    description: vm.cleanItems.isEmpty
                        ? "扫描范围涵盖用户缓存、应用日志、Xcode / Homebrew / npm 与本地 AI 缓存目录，全程只读分析。"
                        : "切换其他分类查看已发现的可清理条目，或点击右上角重新扫描。",
                    buttonTitle: vm.cleanItems.isEmpty ? "开始智能扫描" : nil,
                    action: vm.cleanItems.isEmpty ? { vm.startSmartScan() } : nil
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(vm.filteredCleanItems) { item in
                            CleanItemRow(
                                item: item,
                                isHovered: vm.hoveredCleanItemId == item.id,
                                onToggle: { vm.toggleItem(item) },
                                onInspectAI: {
                                    vm.inspectItemForAI(item)
                                },
                                onReveal: { vm.revealInFinder(item.path) }
                            )
                            .onHover { hovering in
                                if hovering { vm.hoveredCleanItemId = item.id }
                                else if vm.hoveredCleanItemId == item.id { vm.hoveredCleanItemId = nil }
                            }

                            Divider()
                                .padding(.leading, 52)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            Divider()

            // 底部执行栏
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("已勾选 \(vm.selectedCleanItems.count) 项")
                        .font(.system(size: 13, weight: .semibold))
                    Text("预计移入废纸篓 \(ByteCountFormatter.string(fromByteCount: vm.selectedCleanBytes, countStyle: .file))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    vm.showCleanConfirm = true
                } label: {
                    Label(vm.isCleaning ? "正在移入废纸篓..." : "移入废纸篓", systemImage: "trash")
                }
                .buttonStyle(CSPrimaryButtonStyle(destructive: true))
                .disabled(vm.selectedCleanItems.isEmpty || vm.isCleaning)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(CSTheme.surfaceElevated)
        }
        .confirmationDialog(
            "确认将 \(vm.selectedCleanItems.count) 项（约 \(ByteCountFormatter.string(fromByteCount: vm.selectedCleanBytes, countStyle: .file))）移入废纸篓？",
            isPresented: $vm.showCleanConfirm,
            titleVisibility: .visible
        ) {
            Button("移入废纸篓（可恢复）", role: .destructive) {
                vm.executeSelectedClean()
            }
            Button("取消", role: .cancel) {}
        }
    }
}

struct CleanItemRow: View {
    let item: CleanItem
    let isHovered: Bool
    let onToggle: () -> Void
    let onInspectAI: () -> Void
    let onReveal: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onToggle) {
                Image(systemName: item.risk == .protected
                      ? "lock.fill"
                      : (item.isSelected ? "checkmark.circle.fill" : "circle"))
                    .font(.system(size: 17))
                    .foregroundStyle(
                        item.risk == .protected
                            ? Color.secondary
                            : (item.isSelected ? CSTheme.accent : Color.secondary.opacity(0.6))
                    )
            }
            .buttonStyle(.plain)
            .disabled(item.risk == .protected)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                    Text(item.name)
                        .font(.system(size: 13.5, weight: .medium))
                        .lineLimit(1)
                    CSRiskBadge(risk: item.risk)
                    Text(item.category.rawValue)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                Text(item.path)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 12)

            Text(item.formattedSize)
                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                .frame(minWidth: 72, alignment: .trailing)

            HStack(spacing: 6) {
                Button(action: onInspectAI) {
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 13))
                        .frame(width: 26, height: 26)
                        .background(isHovered ? CSTheme.subtleFill : Color.clear, in: RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .foregroundStyle(isHovered ? CSTheme.accent : .secondary)
                .help("在 AI 防误删中分析风险")

                Button(action: onReveal) {
                    Image(systemName: "folder")
                        .font(.system(size: 13))
                        .frame(width: 26, height: 26)
                        .background(isHovered ? CSTheme.subtleFill : Color.clear, in: RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("在访达中显示")
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(isHovered ? CSTheme.hoverFill : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture {
            if item.risk != .protected {
                onToggle()
            }
        }
    }
}

// MARK: - Uninstaller

struct UninstallerView: View {
    @ObservedObject var vm: ClearSparkViewModel

    var body: some View {
        HSplitView {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    TextField("搜索已安装应用...", text: $vm.appSearchText)
                        .textFieldStyle(.roundedBorder)
                    Button {
                        vm.startAppScan()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                    .disabled(vm.isScanningApps)
                    .help("重新扫描 /Applications")
                }
                .padding(12)

                Divider()

                if vm.isScanningApps {
                    VStack(spacing: 10) {
                        ProgressView()
                        Text("正在扫描 /Applications 与关联残留...")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if vm.installedApps.isEmpty {
                    CSEmptyState(
                        icon: "shippingbox",
                        title: "未加载应用列表",
                        description: "扫描 /Applications 中的第三方应用并自动关联 ~/Library 缓存与配置文件。",
                        buttonTitle: "扫描应用",
                        action: { vm.startAppScan() }
                    )
                } else if vm.filteredApps.isEmpty {
                    CSEmptyState(
                        icon: "magnifyingglass",
                        title: "没有匹配的应用",
                        description: "未找到名称或 Bundle ID 包含「\(vm.appSearchText)」的第三方应用。",
                        buttonTitle: "清空搜索",
                        action: { vm.appSearchText = "" }
                    )
                } else {
                    List(vm.filteredApps, selection: $vm.selectedAppId) { app in
                        HStack(spacing: 10) {
                            Image(nsImage: NSWorkspace.shared.icon(forFile: app.appPath))
                                .resizable()
                                .frame(width: 28, height: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(app.name)
                                    .font(.system(size: 13, weight: .medium))
                                    .lineLimit(1)
                                Text(app.leftovers.isEmpty ? "无检测到残留" : "关联残留 \(app.leftovers.count) 处")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(app.formattedTotalSize)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                        .tag(app.id)
                    }
                }
            }
            .frame(minWidth: 270, maxWidth: 340)

            // 右侧详情
            if let app = vm.selectedApp {
                VStack(alignment: .leading, spacing: 0) {
                    if let summary = vm.lastUninstallSummary {
                        HStack(spacing: 10) {
                            Image(systemName: summary.successCount > 0 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(summary.successCount > 0 ? CSTheme.safe : CSTheme.caution)
                            if summary.successCount > 0 {
                                Text("已移入废纸篓 \(summary.successCount) 项（约 \(summary.formattedFreed)），清倒废纸篓后释放空间")
                                    .font(.caption.weight(.medium))
                            } else {
                                Text(summary.failedPaths.first ?? "未能完成卸载")
                                    .font(.caption.weight(.medium))
                            }
                            Spacer()
                            if summary.successCount > 0 {
                                Button("打开废纸篓") { vm.openTrash() }
                                    .buttonStyle(.bordered)
                                    .controlSize(.mini)
                            }
                            Button("关闭") { vm.lastUninstallSummary = nil }
                                .buttonStyle(.borderless)
                                .font(.caption)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background((summary.successCount > 0 ? CSTheme.safe : CSTheme.caution).opacity(0.09))
                        Divider()
                    }

                    HStack(spacing: 14) {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: app.appPath))
                            .resizable()
                            .frame(width: 48, height: 48)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(app.name)
                                .font(.system(size: 20, weight: .bold))
                            Text(app.bundleIdentifier ?? app.appPath)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("在访达中显示") {
                            vm.revealInFinder(app.appPath)
                        }
                        .buttonStyle(CSSecondaryButtonStyle())
                        Button {
                            vm.showUninstallConfirm = true
                        } label: {
                            Label(vm.isUninstalling ? "正在卸载..." : "移入废纸篓", systemImage: "trash")
                        }
                        .buttonStyle(CSPrimaryButtonStyle(destructive: true))
                        .disabled(vm.isUninstalling)
                    }
                    .padding(20)

                    Divider()

                    HStack {
                        Text("包含文件清单（可取消勾选需要保留的配置）")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("已选 \(1 + app.selectedLeftoversCount) / \(1 + app.leftovers.count) 项 · 预计移入 \(app.formattedSelectedTotalSize)")
                            .font(.caption.weight(.medium).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(CSTheme.subtleFill)

                    Divider()

                    List {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 15))
                                .foregroundStyle(CSTheme.accent.opacity(0.65))
                            Image(systemName: "app.badge")
                                .foregroundStyle(CSTheme.accent)
                            Text("应用程序本体")
                                .font(.system(size: 13, weight: .medium))
                            Spacer()
                            Text(app.appPath)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Text(app.formattedAppSize)
                                .font(.callout.monospacedDigit())
                                .frame(minWidth: 72, alignment: .trailing)
                            Button {
                                vm.revealInFinder(app.appPath)
                            } label: {
                                Image(systemName: "folder")
                            }
                            .buttonStyle(.borderless)
                            .help("在访达中显示")
                        }
                        .padding(.vertical, 3)

                        ForEach(app.leftovers) { item in
                            HStack(spacing: 10) {
                                Button {
                                    vm.toggleLeftover(appId: app.id, leftoverId: item.id)
                                } label: {
                                    Image(systemName: item.isSelected ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 15))
                                        .foregroundStyle(item.isSelected ? CSTheme.accent : Color.secondary.opacity(0.55))
                                }
                                .buttonStyle(.plain)
                                Image(systemName: "doc.text")
                                    .foregroundStyle(.secondary)
                                Text(item.label)
                                    .font(.system(size: 13))
                                    .foregroundStyle(item.isSelected ? .primary : .secondary)
                                Spacer()
                                Text(item.path)
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Text(item.formattedSize)
                                    .font(.callout.monospacedDigit())
                                    .foregroundStyle(item.isSelected ? .primary : .secondary)
                                    .frame(minWidth: 72, alignment: .trailing)
                                Button {
                                    vm.revealInFinder(item.path)
                                } label: {
                                    Image(systemName: "folder")
                                }
                                .buttonStyle(.borderless)
                                .help("在访达中显示")
                            }
                            .padding(.vertical, 3)
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
                .confirmationDialog(
                    "确认将「\(app.name)」及已勾选的 \(app.selectedLeftoversCount) 处残留（约 \(app.formattedSelectedTotalSize)）移入废纸篓？",
                    isPresented: $vm.showUninstallConfirm,
                    titleVisibility: .visible
                ) {
                    Button("移入废纸篓（可恢复）", role: .destructive) {
                        vm.uninstallSelectedApp()
                    }
                    Button("取消", role: .cancel) {}
                }
            } else {
                CSEmptyState(
                    icon: "shippingbox",
                    title: "选择左侧应用查看详情",
                    description: "点选任意第三方应用后，这里会列出它的本体与 ~/Library 下的关联残留文件。",
                    buttonTitle: nil,
                    action: nil
                )
            }
        }
        .onAppear {
            if vm.installedApps.isEmpty {
                vm.startAppScan()
            }
        }
    }
}

// MARK: - AI Advisor

struct AIAdvisorView: View {
    @ObservedObject var vm: ClearSparkViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSTheme.sectionGap) {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("AI 防误删评估")
                            .font(.system(size: 22, weight: .bold))
                        Text("直连本地免费 Ollama 或云端 OpenAI 兼容模型，清理陌生目录前先看清楚影响")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        vm.showAISettings.toggle()
                    } label: {
                        Label(vm.showAISettings ? "收起设置" : "模型设置", systemImage: "slider.horizontal.3")
                    }
                    .buttonStyle(CSSecondaryButtonStyle())

                    Button {
                        vm.copyAIReviewPrompt(for: vm.inspectedItem)
                    } label: {
                        Label("复制提示词", systemImage: "doc.on.doc")
                    }
                    .buttonStyle(CSSecondaryButtonStyle())
                }

                // 内联可折叠 AI 引擎配置
                if vm.showAISettings {
                    CSSurface(padding: 16) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Text("模型连接设置")
                                    .font(.system(size: 13.5, weight: .semibold))
                                Spacer()
                                Text("仅保存于本机")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(AIProviderPreset.allCases) { preset in
                                        CSCategoryChip(
                                            title: preset.rawValue,
                                            subtitle: nil,
                                            isSelected: vm.aiConfig.preset == preset
                                        ) {
                                            vm.applyAIPreset(preset)
                                        }
                                    }
                                }
                            }

                            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
                                GridRow {
                                    Text("接口地址")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .frame(width: 64, alignment: .trailing)
                                    TextField("https://.../v1/chat/completions", text: $vm.aiConfig.endpointURL)
                                        .textFieldStyle(.roundedBorder)
                                }
                                GridRow {
                                    Text("模型名称")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .frame(width: 64, alignment: .trailing)
                                    HStack(spacing: 8) {
                                        TextField("例如 qwen2.5:7b / deepseek-chat", text: $vm.aiConfig.modelName)
                                            .textFieldStyle(.roundedBorder)
                                        if vm.aiConfig.preset == .ollama {
                                            Button(vm.isDetectingOllama ? "检测中..." : "检测本机模型") {
                                                vm.detectOllamaModels()
                                            }
                                            .buttonStyle(CSSecondaryButtonStyle())
                                            .disabled(vm.isDetectingOllama)
                                        }
                                    }
                                }
                                GridRow {
                                    Text("API Key")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .frame(width: 64, alignment: .trailing)
                                    SecureField(vm.aiConfig.preset == .ollama ? "本地 Ollama 无需填写" : "sk-...（加密存入系统钥匙串）", text: $vm.aiConfig.apiKey)
                                        .textFieldStyle(.roundedBorder)
                                        .disabled(vm.aiConfig.preset == .ollama)
                                }
                            }

                            if vm.aiConfig.preset == .ollama && !vm.ollamaDetectedModels.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        Text("本机可用模型：")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        ForEach(vm.ollamaDetectedModels, id: \.self) { model in
                                            CSCategoryChip(
                                                title: model,
                                                subtitle: nil,
                                                isSelected: vm.aiConfig.modelName == model
                                            ) {
                                                vm.aiConfig.modelName = model
                                                vm.aiConfig.save()
                                            }
                                        }
                                    }
                                }
                            }

                            HStack {
                                Text("API Key 加密存储于 macOS 系统钥匙串；远端接口强制要求 HTTPS。")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Button("保存配置") {
                                    vm.saveAIConfig()
                                }
                                .buttonStyle(CSPrimaryButtonStyle())
                            }
                        }
                    }
                }

                // 当前目录分析主区域
                if let item = vm.currentInspectedCleanItem {
                    CSSurface(padding: 18) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 10) {
                                Text(item.name)
                                    .font(.system(size: 16, weight: .semibold))
                                    .lineLimit(1)
                                CSRiskBadge(risk: item.risk)
                                Spacer()
                                Text(item.formattedSize)
                                    .font(.system(size: 15, weight: .semibold).monospacedDigit())
                            }

                            Text(item.path)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)

                            Divider()

                            VStack(alignment: .leading, spacing: 4) {
                                Text("本地规则初判")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Text(item.explanation)
                                    .font(.callout)
                            }

                            HStack(spacing: 10) {
                                Button {
                                    vm.runAIAnalysis(for: item)
                                } label: {
                                    Label(vm.isAnalyzingAI ? "正在分析..." : "AI 实时分析", systemImage: "sparkles")
                                }
                                .buttonStyle(CSPrimaryButtonStyle())
                                .disabled(vm.isAnalyzingAI)

                                if item.risk != .protected {
                                    Button {
                                        vm.toggleItem(item)
                                    } label: {
                                        Label(
                                            item.isSelected ? "已勾选（取消）" : "勾选待清理",
                                            systemImage: item.isSelected ? "checkmark.circle.fill" : "circle"
                                        )
                                    }
                                    .buttonStyle(CSSecondaryButtonStyle())
                                }

                                Button("在访达中打开") {
                                    vm.revealInFinder(item.path)
                                }
                                .buttonStyle(CSSecondaryButtonStyle())

                                Spacer()

                                Text("当前模型：\(vm.aiConfig.modelName)")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }

                            if vm.isAnalyzingAI {
                                HStack(spacing: 8) {
                                    ProgressView()
                                        .controlSize(.small)
                                    Text("正在请求 \(vm.aiConfig.preset.rawValue) 生成风险评估...")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.top, 2)
                            } else if let err = vm.aiErrorText {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(alignment: .top, spacing: 8) {
                                        Image(systemName: "exclamationmark.triangle.fill")
                                            .foregroundStyle(CSTheme.danger)
                                        Text(err)
                                            .font(.caption)
                                            .foregroundStyle(CSTheme.danger)
                                    }
                                    HStack(spacing: 8) {
                                        Button("配置模型") {
                                            vm.showAISettings = true
                                        }
                                        .buttonStyle(CSSecondaryButtonStyle())
                                        Button("复制提示词去问其他 AI") {
                                            vm.copyAIReviewPrompt(for: item)
                                        }
                                        .buttonStyle(CSSecondaryButtonStyle())
                                    }
                                    .padding(.leading, 22)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(CSTheme.danger.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                            } else if let aiResult = vm.currentAIResult {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack(spacing: 6) {
                                        Image(systemName: "checkmark.seal.fill")
                                            .foregroundStyle(CSTheme.safe)
                                        Text("AI 实时风险评估")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(CSTheme.safe)
                                    }
                                    Text(aiResult)
                                        .font(.callout)
                                        .lineSpacing(3)
                                        .textSelection(.enabled)
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(CSTheme.safe.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }
                } else {
                    CSSurface(padding: 0) {
                        CSEmptyState(
                            icon: "brain.head.profile",
                            title: "暂未选中具体目录",
                            description: "先在「智能清理」中完成扫描，点击任意条目右侧的大脑图标，即可在这里运行 AI 实时风险分析。",
                            buttonTitle: "前往智能清理",
                            action: {
                                vm.selectedTab = .smartClean
                                if vm.cleanItems.isEmpty { vm.startSmartScan() }
                            }
                        )
                        .frame(height: 220)
                    }
                }

                // 硬编码保护清单
                VStack(alignment: .leading, spacing: 8) {
                    Text("硬编码安全护栏（任何清理与 AI 均不可越权删除）")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)

                    CSSurface(padding: 14) {
                        VStack(alignment: .leading, spacing: 7) {
                            Text("• 个人文件：~/Desktop、~/Documents、~/Pictures、~/Movies、~/Music")
                            Text("• 凭证与密钥：~/.ssh、~/.gnupg、~/Library/Keychains")
                            Text("• 通信与备份：~/Library/Mail、~/Library/Messages、iOS 备份目录")
                            Text("• 模型保护：Ollama / Hugging Face / LM Studio 权重默认标记「谨慎」，绝不自动勾选")
                        }
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxWidth: 960, alignment: .leading)
            .padding(CSTheme.pagePadding)
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - About & Compliance

struct AboutView: View {
    @ObservedObject var vm: ClearSparkViewModel

    private let repoURL = "https://github.com/xudayangui/ClearSpark"
    private let releaseURL = "https://github.com/xudayangui/ClearSpark/releases/latest"
    private let issuesURL = "https://github.com/xudayangui/ClearSpark/issues"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSTheme.sectionGap) {
                HStack(spacing: 16) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 60, height: 60)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ClearSpark")
                            .font(.system(size: 24, weight: .bold))
                        Text("版本 1.0.0 · MIT Open Source · io.clearspark.app")
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        vm.openURL(releaseURL)
                    } label: {
                        Label("检查新版下载", systemImage: "arrow.down.circle")
                    }
                    .buttonStyle(CSPrimaryButtonStyle())
                }

                CSSurface(padding: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("产品承诺")
                            .font(.system(size: 13.5, weight: .semibold))
                        Text("• 100% 原生 SwiftUI 构建，零终端依赖、零遥测、无后台静默上传。")
                        Text("• 所有删除动作默认通过 macOS 系统接口移入废纸篓，保障误删可恢复。")
                        Text("• API Key 仅存储于本机 macOS 钥匙串，不落盘明文配置文件。")
                        Text("• 专为 macOS 日常用户、开发者与本地 AI 用户设计。")
                    }
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }

                CSSurface(padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("开源许可与社区")
                            .font(.system(size: 13.5, weight: .semibold))
                        Text("ClearSpark 以 MIT 协议完全开源，所有扫描与清理逻辑均公开可审计。欢迎前往 GitHub 下载最新发行版、提交功能建议或反馈问题。")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .lineSpacing(3)

                        HStack(spacing: 10) {
                            Button {
                                vm.openURL(repoURL)
                            } label: {
                                Label("GitHub 仓库", systemImage: "chevron.left.forwardslash.chevron.right")
                            }
                            .buttonStyle(CSSecondaryButtonStyle())

                            Button {
                                vm.openURL(releaseURL)
                            } label: {
                                Label("下载安装包 (.dmg)", systemImage: "arrow.down.doc")
                            }
                            .buttonStyle(CSSecondaryButtonStyle())

                            Button {
                                vm.openURL(issuesURL)
                            } label: {
                                Label("反馈问题", systemImage: "exclamationmark.bubble")
                            }
                            .buttonStyle(CSSecondaryButtonStyle())
                        }
                    }
                }
            }
            .frame(maxWidth: 960, alignment: .leading)
            .padding(CSTheme.pagePadding)
            .frame(maxWidth: .infinity)
        }
    }
}
