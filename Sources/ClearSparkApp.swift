import AppKit
import SwiftUI

@main
struct ClearSparkApp: App {
    @StateObject private var vm = ClearSparkViewModel()

    var body: some Scene {
        WindowGroup("ClearSpark") {
            MainContentView(vm: vm)
                .frame(minWidth: 920, minHeight: 620)
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1020, height: 680)

        MenuBarExtra {
            MenuBarMonitorView(vm: vm)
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

struct MenuBarMonitorView: View {
    @ObservedObject var vm: ClearSparkViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("ClearSpark 实时监控", systemImage: "sparkles")
                    .font(.headline)
                Spacer()
                Button {
                    vm.refreshSystemStatus()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .help("立即刷新")
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                MenuBarMetricRow(
                    title: "CPU 负载",
                    detail: String(format: "%.1f%%", vm.metrics.cpuUsagePercent),
                    progress: vm.metrics.cpuUsagePercent / 100.0,
                    tint: vm.metrics.cpuUsagePercent > 80 ? .red : .blue
                )
                MenuBarMetricRow(
                    title: "内存占用",
                    detail: "\(vm.metrics.memoryUsedText) / \(vm.metrics.memoryTotalText)",
                    progress: vm.metrics.memoryRatio,
                    tint: vm.metrics.memoryRatio > 0.85 ? .orange : .green
                )
                MenuBarMetricRow(
                    title: "磁盘可用",
                    detail: "\(vm.diskUsage.availableText) / \(vm.diskUsage.totalText)",
                    progress: vm.diskUsage.usedRatio,
                    tint: vm.diskUsage.usedRatio > 0.85 ? .red : .purple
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
                .buttonStyle(.borderedProminent)

                Button {
                    vm.activateMainWindow()
                } label: {
                    Text("打开主窗口")
                }
                .buttonStyle(.bordered)
            }

            HStack {
                Text("v1.0.0 · 纯本地零遥测")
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
        .frame(width: 290)
    }
}

struct MenuBarMetricRow: View {
    let title: String
    let detail: String
    let progress: Double
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.caption.weight(.medium))
                Spacer()
                Text(detail)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: min(1.0, max(0.0, progress)))
                .tint(tint)
        }
    }
}

struct MainContentView: View {
    @ObservedObject var vm: ClearSparkViewModel

    var body: some View {
        NavigationSplitView {
            List(SidebarTab.allCases, selection: $vm.selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 170, ideal: 190)
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 6) {
                    Divider()
                    HStack(spacing: 6) {
                        Circle()
                            .fill(vm.hasFullDiskAccess ? Color.green : Color.orange)
                            .frame(width: 8, height: 8)
                        Text(vm.hasFullDiskAccess ? "完全磁盘权限正常" : "建议开启完全磁盘权限")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Button {
                        vm.refreshSystemStatus()
                    } label: {
                        Label("刷新磁盘状态", systemImage: "arrow.clockwise")
                            .font(.caption)
                    }
                    .buttonStyle(.link)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
        } detail: {
            ZStack(alignment: .bottomTrailing) {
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
                        AboutView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if let toast = vm.copiedToast {
                    Text(toast)
                        .font(.callout.weight(.medium))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().stroke(Color.primary.opacity(0.1), lineWidth: 1))
                        .padding(20)
                        .transition(.opacity)
                }
            }
        }
        .onAppear {
            vm.refreshSystemStatus()
        }
    }
}

// MARK: - Dashboard

struct DashboardView: View {
    @ObservedObject var vm: ClearSparkViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ClearSpark")
                            .font(.largeTitle.bold())
                        Text("纯本地原生 macOS 清理与 AI 防误删助手 · 零遥测 · 默认移入废纸篓")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        vm.selectedTab = .smartClean
                        vm.startSmartScan()
                    } label: {
                        Label(vm.isScanningClean ? "正在扫描..." : "一键智能扫描", systemImage: "sparkles")
                            .font(.headline)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(vm.isScanningClean)
                }

                // 磁盘概览卡片
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("Macintosh HD 磁盘空间", systemImage: "internaldrive")
                                .font(.headline)
                            Spacer()
                            Text("可用 \(vm.diskUsage.availableText) / 总计 \(vm.diskUsage.totalText)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        ProgressView(value: vm.diskUsage.usedRatio)
                            .tint(vm.diskUsage.usedRatio > 0.85 ? .red : .accentColor)

                        HStack(spacing: 24) {
                            MetricPill(title: "已使用", value: vm.diskUsage.usedText, color: .primary)
                            MetricPill(title: "当前可用", value: vm.diskUsage.availableText, color: .green)
                            MetricPill(
                                title: "CPU 负载",
                                value: String(format: "%.1f%%", vm.metrics.cpuUsagePercent),
                                color: vm.metrics.cpuUsagePercent > 80 ? .red : .blue
                            )
                            MetricPill(
                                title: "内存占用",
                                value: "\(vm.metrics.memoryUsedText) / \(vm.metrics.memoryTotalText)",
                                color: vm.metrics.memoryRatio > 0.85 ? .orange : .primary
                            )
                            MetricPill(
                                title: "已发现可清理",
                                value: vm.cleanItems.isEmpty
                                    ? "未扫描"
                                    : ByteCountFormatter.string(fromByteCount: vm.totalScannableBytes, countStyle: .file),
                                color: .blue
                            )
                        }
                    }
                    .padding(8)
                }

                // 权限与安全护栏卡片
                if !vm.hasFullDiskAccess {
                    GroupBox {
                        HStack(spacing: 14) {
                            Image(systemName: "lock.shield")
                                .font(.title2)
                                .foregroundStyle(.orange)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("开启「完全磁盘访问权限」以获得更完整扫描")
                                    .font(.headline)
                                Text("未开启时仍可安全扫描常用用户缓存与开发缓存；授权后可覆盖更多系统与应用残留目录。")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("前往系统设置") {
                                vm.openFullDiskAccessSettings()
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(6)
                    }
                }

                // 快捷功能卡片
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    FeatureCard(
                        icon: "sparkles",
                        title: "智能清理引擎",
                        desc: "分类扫描系统缓存、Xcode/Homebrew/npm 及本地 AI 缓存，默认仅勾选安全项。",
                        actionTitle: "去扫描"
                    ) {
                        vm.selectedTab = .smartClean
                        if vm.cleanItems.isEmpty { vm.startSmartScan() }
                    }

                    FeatureCard(
                        icon: "shippingbox",
                        title: "应用深度卸载",
                        desc: "列出 /Applications 中的第三方应用，自动匹配 ~/Library 关联残留一键移入废纸篓。",
                        actionTitle: "查看应用"
                    ) {
                        vm.selectedTab = .uninstaller
                        if vm.installedApps.isEmpty { vm.startAppScan() }
                    }

                    FeatureCard(
                        icon: "brain.head.profile",
                        title: "AI 防误删评估",
                        desc: "离线解释陌生目录用途与删除风险，支持导出结构化 Prompt 交给大模型复核。",
                        actionTitle: "打开防误删"
                    ) {
                        vm.selectedTab = .aiAdvisor
                    }

                    FeatureCard(
                        icon: "checkmark.shield",
                        title: "硬编码安全护栏",
                        desc: "绝不触碰文稿、桌面、照片库、SSH 密钥与钥匙串，所有清理操作均可从废纸篓恢复。",
                        actionTitle: "查看说明"
                    ) {
                        vm.selectedTab = .about
                    }
                }
            }
            .padding(24)
        }
    }
}

struct MetricPill: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
                .foregroundStyle(color)
        }
    }
}

struct FeatureCard: View {
    let icon: String
    let title: String
    let desc: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundStyle(Color.accentColor)
                    Text(title)
                        .font(.headline)
                    Spacer()
                }
                Text(desc)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Button(actionTitle, action: action)
                    .buttonStyle(.bordered)
            }
            .padding(6)
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
        }
    }
}

// MARK: - Smart Clean

struct SmartCleanView: View {
    @ObservedObject var vm: ClearSparkViewModel

    var body: some View {
        VStack(spacing: 0) {
            // 顶部工具栏
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("智能清理")
                        .font(.title2.bold())
                    Text("所有删除动作默认移入系统废纸篓，随时可恢复")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("仅选安全项") { vm.selectSafeItemsOnly() }
                    .disabled(vm.cleanItems.isEmpty)
                Button("清空勾选") { vm.clearSelection() }
                    .disabled(vm.cleanItems.isEmpty)
                if vm.isScanningClean {
                    Button(role: .destructive) {
                        vm.cancelSmartScan()
                    } label: {
                        Label("取消扫描", systemImage: "xmark.circle")
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button {
                        vm.startSmartScan()
                    } label: {
                        Label("重新扫描", systemImage: "magnifyingglass")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(vm.isCleaning)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            // 分类筛选栏
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    CategoryChip(title: "全部 (\(vm.cleanItems.count))", isSelected: vm.selectedCategoryFilter == nil) {
                        vm.selectedCategoryFilter = nil
                    }
                    ForEach(CleanCategory.allCases) { cat in
                        let count = vm.cleanItems.filter { $0.category == cat }.count
                        CategoryChip(title: "\(cat.rawValue) (\(count))", isSelected: vm.selectedCategoryFilter == cat) {
                            vm.selectedCategoryFilter = cat
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 10)
            }

            Divider()

            if let summary = vm.lastSummary {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("已安全移入废纸篓 \(summary.successCount) 项，释放约 \(summary.formattedFreed)")
                        .font(.callout.weight(.medium))
                    if !summary.failedPaths.isEmpty {
                        Text("（\(summary.failedPaths.count) 项因权限或保护跳过）")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("关闭") { vm.lastSummary = nil }
                        .buttonStyle(.borderless)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Color.green.opacity(0.08))
                Divider()
            }

            // 列表主体
            if vm.isScanningClean {
                VStack(spacing: 14) {
                    ProgressView(value: vm.scanProgress)
                        .frame(maxWidth: 360)
                    Text(String(format: "扫描进度 %.0f%%", vm.scanProgress * 100))
                        .font(.headline.monospacedDigit())
                    Text(vm.scanStatusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Button("取消扫描") {
                        vm.cancelSmartScan()
                    }
                    .buttonStyle(.bordered)
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if vm.filteredCleanItems.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 38))
                        .foregroundStyle(.secondary)
                    Text(vm.cleanItems.isEmpty ? "尚未执行扫描" : "当前分类下没有可清理项目")
                        .font(.headline)
                    if vm.cleanItems.isEmpty {
                        Button("开始智能扫描") { vm.startSmartScan() }
                            .buttonStyle(.borderedProminent)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(vm.filteredCleanItems) { item in
                    HStack(spacing: 12) {
                        Button {
                            vm.toggleItem(item)
                        } label: {
                            Image(systemName: item.risk == .protected
                                  ? "lock.fill"
                                  : (item.isSelected ? "checkmark.circle.fill" : "circle"))
                                .foregroundStyle(item.risk == .protected
                                                 ? Color.secondary
                                                 : (item.isSelected ? Color.accentColor : Color.secondary))
                                .font(.title3)
                        }
                        .buttonStyle(.plain)
                        .disabled(item.risk == .protected)

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 8) {
                                Text(item.name)
                                    .font(.body.weight(.medium))
                                RiskBadge(risk: item.risk)
                                Text(item.category.rawValue)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Text(item.path)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Text(item.explanation)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }

                        Spacer()

                        Text(item.formattedSize)
                            .font(.callout.monospacedDigit().weight(.semibold))

                        Button {
                            vm.inspectedItem = item
                            vm.selectedTab = .aiAdvisor
                        } label: {
                            Image(systemName: "brain.head.profile")
                        }
                        .buttonStyle(.borderless)
                        .help("在 AI 防误删中查看风险说明")

                        Button {
                            vm.revealInFinder(item.path)
                        } label: {
                            Image(systemName: "folder")
                        }
                        .buttonStyle(.borderless)
                        .help("在访达中显示")
                    }
                    .padding(.vertical, 4)
                }
            }

            Divider()

            // 底部执行栏
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("已勾选 \(vm.selectedCleanItems.count) 项")
                        .font(.callout.weight(.medium))
                    Text("预计移入废纸篓：\(ByteCountFormatter.string(fromByteCount: vm.selectedCleanBytes, countStyle: .file))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    vm.showCleanConfirm = true
                } label: {
                    Label(vm.isCleaning ? "正在移入废纸篓..." : "移入废纸篓", systemImage: "trash")
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .disabled(vm.selectedCleanItems.isEmpty || vm.isCleaning)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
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

struct CategoryChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(title, action: action)
            .buttonStyle(.plain)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(isSelected ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.06), in: Capsule())
            .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
    }
}

struct RiskBadge: View {
    let risk: RiskLevel

    private var color: Color {
        switch risk {
        case .safe: return .green
        case .caution: return .orange
        case .protected: return .gray
        }
    }

    var body: some View {
        Text(risk.rawValue)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}

// MARK: - Uninstaller

struct UninstallerView: View {
    @ObservedObject var vm: ClearSparkViewModel

    var body: some View {
        HSplitView {
            VStack(spacing: 0) {
                HStack {
                    TextField("搜索已安装应用...", text: $vm.appSearchText)
                        .textFieldStyle(.roundedBorder)
                    Button {
                        vm.startAppScan()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(vm.isScanningApps)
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
                    VStack(spacing: 10) {
                        Text("点击扫描列出已安装应用")
                            .foregroundStyle(.secondary)
                        Button("扫描应用") { vm.startAppScan() }
                            .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(vm.filteredApps, selection: $vm.selectedAppId) { app in
                        HStack(spacing: 10) {
                            Image(nsImage: NSWorkspace.shared.icon(forFile: app.appPath))
                                .resizable()
                                .frame(width: 28, height: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(app.name)
                                    .font(.body.weight(.medium))
                                    .lineLimit(1)
                                Text("残留 \(app.leftovers.count) 处")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(app.formattedTotalSize)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .tag(app.id)
                    }
                }
            }
            .frame(minWidth: 270, maxWidth: 340)

            // 右侧详情
            if let app = vm.selectedApp {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 14) {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: app.appPath))
                            .resizable()
                            .frame(width: 52, height: 52)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(app.name)
                                .font(.title2.bold())
                            Text(app.bundleIdentifier ?? app.appPath)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("在访达中显示") {
                            vm.revealInFinder(app.appPath)
                        }
                        Button(role: .destructive) {
                            vm.showUninstallConfirm = true
                        } label: {
                            Label("移入废纸篓", systemImage: "trash")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                    }

                    Divider()

                    Text("应用本体（\(app.formattedAppSize)）与关联残留（\(app.leftovers.count) 项，总计 \(app.formattedTotalSize)）")
                        .font(.headline)

                    List {
                        HStack {
                            Label("应用程序本体", systemImage: "app.badge")
                            Spacer()
                            Text(app.appPath)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Text(app.formattedAppSize)
                                .font(.callout.monospacedDigit())
                        }
                        ForEach(app.leftovers) { item in
                            HStack {
                                Label(item.label, systemImage: "doc.text")
                                Spacer()
                                Text(item.path)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Text(item.formattedSize)
                                    .font(.callout.monospacedDigit())
                                Button {
                                    vm.revealInFinder(item.path)
                                } label: {
                                    Image(systemName: "folder")
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                }
                .padding(20)
                .confirmationDialog(
                    "确认将「\(app.name)」及其 \(app.leftovers.count) 处残留移入废纸篓？",
                    isPresented: $vm.showUninstallConfirm,
                    titleVisibility: .visible
                ) {
                    Button("移入废纸篓", role: .destructive) {
                        vm.uninstallSelectedApp()
                    }
                    Button("取消", role: .cancel) {}
                }
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "shippingbox")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text("在左侧选择一个应用查看关联残留")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("AI 防误删评估")
                            .font(.title2.bold())
                        Text("支持本地 Ollama 免费离线直连、DeepSeek / OpenAI 兼容接口，并保留离线规则兜底")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        vm.showAISettings.toggle()
                    } label: {
                        Label(vm.showAISettings ? "收起设置" : "AI 引擎设置", systemImage: "slider.horizontal.3")
                    }
                    .buttonStyle(.bordered)

                    Button {
                        vm.copyAIReviewPrompt(for: vm.inspectedItem)
                    } label: {
                        Label("复制提示词", systemImage: "doc.on.doc")
                    }
                    .buttonStyle(.bordered)
                }

                // AI 引擎配置区
                if vm.showAISettings {
                    GroupBox("AI 模型连接设置（仅保存在本机 UserDefaults）") {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("快速预设：")
                                    .font(.callout.weight(.medium))
                                ForEach(AIProviderPreset.allCases) { preset in
                                    Button(preset.rawValue) {
                                        vm.applyAIPreset(preset)
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(vm.aiConfig.preset == preset ? .accentColor : .secondary)
                                }
                            }

                            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                                GridRow {
                                    Text("接口地址")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    TextField("https://.../v1/chat/completions", text: $vm.aiConfig.endpointURL)
                                        .textFieldStyle(.roundedBorder)
                                }
                                GridRow {
                                    Text("模型名称")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    TextField("例如 qwen2.5:7b / deepseek-chat", text: $vm.aiConfig.modelName)
                                        .textFieldStyle(.roundedBorder)
                                }
                                GridRow {
                                    Text("API Key")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    SecureField(vm.aiConfig.preset == .ollama ? "本地 Ollama 无需填写" : "sk-...", text: $vm.aiConfig.apiKey)
                                        .textFieldStyle(.roundedBorder)
                                }
                            }

                            HStack {
                                Text("提示：若本机安装了 Ollama，无需 API Key 即可免费离线运行 AI 风险分析。")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Button("保存配置") {
                                    vm.saveAIConfig()
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                        .padding(8)
                    }
                }

                if let item = vm.inspectedItem {
                    GroupBox("当前选中目录风险分析") {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(item.name)
                                    .font(.headline)
                                RiskBadge(risk: item.risk)
                                Spacer()
                                Text(item.formattedSize)
                                    .font(.headline.monospacedDigit())
                            }
                            Text(item.path)
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                            Divider()
                            Text("本地规则初判：")
                                .font(.subheadline.weight(.semibold))
                            Text(item.explanation)
                                .font(.body)

                            Divider()

                            HStack {
                                Button {
                                    vm.runAIAnalysis(for: item)
                                } label: {
                                    Label(
                                        vm.isAnalyzingAI ? "AI 正在分析..." : "AI 实时分析风险（\(vm.aiConfig.modelName)）",
                                        systemImage: "sparkles"
                                    )
                                }
                                .buttonStyle(.borderedProminent)
                                .disabled(vm.isAnalyzingAI)

                                Button("在访达中打开检查") {
                                    vm.revealInFinder(item.path)
                                }
                                Button("切换模型") {
                                    vm.showAISettings = true
                                }
                            }
                            .padding(.top, 2)

                            if vm.isAnalyzingAI {
                                HStack(spacing: 8) {
                                    ProgressView()
                                        .controlSize(.small)
                                    Text("正在调用 \(vm.aiConfig.preset.rawValue) 评估删除风险...")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.top, 4)
                            } else if let err = vm.aiErrorText {
                                Text(err)
                                    .font(.caption)
                                    .foregroundStyle(.red)
                                    .padding(10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                            } else if let aiResult = vm.currentAIResult {
                                VStack(alignment: .leading, spacing: 6) {
                                    Label("AI 实时风险评估结果", systemImage: "checkmark.seal.fill")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.green)
                                    Text(aiResult)
                                        .font(.body)
                                        .textSelection(.enabled)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.green.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                        .padding(8)
                    }
                } else {
                    GroupBox {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("暂未选中具体目录")
                                .font(.headline)
                            Text("先在「智能清理」中完成扫描，点击任意条目右侧的大脑图标，即可在这里运行 AI 实时风险分析。")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                        .padding(8)
                    }
                }

                GroupBox("硬编码保护清单（AI 不可越权删除）") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("ClearSpark 在底层引擎中硬编码锁定了以下路径，即使误操作也不会被清理：")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("• ~/Desktop、~/Documents、~/Pictures、~/Movies、~/Music")
                        Text("• ~/.ssh、~/.gnupg、~/Library/Keychains（密钥与钥匙串）")
                        Text("• ~/Library/Mail、~/Library/Messages、iOS 备份目录")
                        Text("• 本地大模型权重目录默认标记为「谨慎」，不自动勾选")
                    }
                    .font(.callout)
                    .padding(8)
                }
            }
            .padding(24)
        }
    }
}

// MARK: - About & Compliance

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 64, height: 64)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ClearSpark")
                            .font(.title.bold())
                        Text("版本 1.0.0 · Bundle ID: com.dayangui.clearspark")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                GroupBox("产品承诺") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("• 100% 原生 SwiftUI 构建，零终端依赖、零遥测、无后台静默上传。")
                        Text("• 默认所有清理动作均移入系统废纸篓，保障误删可恢复。")
                        Text("• 专为 macOS 日常用户、开发者与本地 AI 用户设计。")
                    }
                    .font(.callout)
                    .padding(8)
                }

                GroupBox("开源合规与致谢") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("ClearSpark 当前版本为完全独立重写的原生 Swift 清理引擎。项目早期原型设计受到开源社区 macOS 清理工具思路的启发；若未来版本集成任何第三方 MIT / Apache 开源组件（如 Sparkle 自动更新框架），将在此处完整列出对应版权声明与开源协议全文。")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .padding(8)
                }
            }
            .padding(24)
        }
    }
}
