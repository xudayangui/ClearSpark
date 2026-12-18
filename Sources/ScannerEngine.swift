import Foundation

enum ScannerEngine {
    /// 硬编码安全护栏：无论任何逻辑都绝不允许触碰的用户核心目录
    private static let protectedSubpaths: [String] = [
        ".ssh",
        ".gnupg",
        "Desktop",
        "Documents",
        "Pictures",
        "Movies",
        "Music",
        "Library/Keychains",
        "Library/Mail",
        "Library/Messages",
        "Library/Application Support/MobileSync",
    ]

    static func isProtected(path: String) -> Bool {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let standardized = URL(fileURLWithPath: path).standardizedFileURL.path
        if standardized == "/" || standardized == home || standardized == "\(home)/Library" {
            return true
        }
        for sub in protectedSubpaths {
            let full = "\(home)/\(sub)"
            if standardized == full || standardized.hasPrefix(full + "/") {
                return true
            }
        }
        return false
    }

    /// 检测是否大概率拥有完全磁盘访问权限（尝试读取受保护元数据目录）
    static func hasFullDiskAccess() -> Bool {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let probePath = "\(home)/Library/Safari"
        if !FileManager.default.fileExists(atPath: probePath) {
            return FileManager.default.isReadableFile(atPath: "\(home)/Library/Caches")
        }
        return (try? FileManager.default.contentsOfDirectory(atPath: probePath)) != nil
    }

    /// 扫描可清理条目（纯原生 Swift，支持实时进度与 Task 取消）
    static func scanCleanableItems(
        onProgress: (@Sendable (Double, String) -> Void)? = nil
    ) -> [CleanItem] {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser.path
        var results: [CleanItem] = []

        let cacheEntries = ((try? fm.contentsOfDirectory(atPath: "\(home)/Library/Caches")) ?? [])
            .filter { !$0.hasPrefix(".") }
        let logEntries = ((try? fm.contentsOfDirectory(atPath: "\(home)/Library/Logs")) ?? [])
            .filter { !$0.hasPrefix(".") }

        let devTargets: [(String, String, RiskLevel, String)] = [
            ("Xcode DerivedData", "\(home)/Library/Developer/Xcode/DerivedData", .safe, "Xcode 编译中间产物与索引缓存，删除后下次构建会自动重新生成，通常可释放数 GB 空间。"),
            ("Xcode 设备支持缓存", "\(home)/Library/Developer/Xcode/iOS DeviceSupport", .caution, "真机调试符号文件，删除后重新连接旧版本 iOS 设备时会重新提取。"),
            ("Homebrew 下载缓存", "\(home)/Library/Caches/Homebrew", .safe, "Homebrew 安装软件时留下的压缩包缓存，可放心清理。"),
            ("npm 缓存", "\(home)/.npm/_cacache", .safe, "Node.js npm 包下载缓存，清理后按需重新拉取。"),
            ("pnpm 存储缓存", "\(home)/Library/pnpm/store", .caution, "pnpm 全局内容寻址仓库，清理后旧项目重新 install 需重新下载。"),
            ("pip 缓存", "\(home)/Library/Caches/pip", .safe, "Python pip 安装包缓存，可安全清理。"),
            ("Gradle 缓存", "\(home)/.gradle/caches", .caution, "Android/Java 构建依赖缓存，清理后首次编译会重新下载依赖。"),
            ("Cargo 注册表缓存", "\(home)/.cargo/registry/cache", .safe, "Rust crate 压缩包缓存，可安全清理。"),
        ]

        let aiTargets: [(String, String, RiskLevel, String)] = [
            ("Hugging Face 缓存", "\(home)/.cache/huggingface", .caution, "本地下载的 Hugging Face 模型与分词器缓存；若需保留已下载模型请勿勾选。"),
            ("Ollama 模型目录", "\(home)/.ollama/models", .caution, "Ollama 本地大模型权重文件，通常占用数 GB 至数十 GB；删除后需重新 pull。"),
            ("LM Studio 缓存", "\(home)/.cache/lm-studio", .caution, "LM Studio 本地模型与运行缓存，清理前请确认不再需要离线模型。"),
            ("Claude 桌面端缓存", "\(home)/Library/Application Support/Claude/Cache", .safe, "Claude Desktop 界面与网络临时缓存，清理后不影响登录与历史记录。"),
            ("Cursor 缓存数据", "\(home)/Library/Application Support/Cursor/Cache", .safe, "Cursor 编辑器临时缓存，可安全移入废纸篓。"),
            ("Cursor 历史日志", "\(home)/Library/Application Support/Cursor/logs", .safe, "Cursor 运行诊断日志，可安全清理。"),
        ]

        let totalSteps = max(1, cacheEntries.count + logEntries.count + devTargets.count + aiTargets.count + 1)
        var completedSteps = 0

        func report(_ label: String) {
            completedSteps += 1
            let progress = min(1.0, Double(completedSteps) / Double(totalSteps))
            onProgress?(progress, label)
        }

        // 1. 用户缓存子目录（~/Library/Caches）
        let userCaches = "\(home)/Library/Caches"
        for entry in cacheEntries {
            if Task.isCancelled { return results }
            report("用户缓存：\(entry)")
            let fullPath = "\(userCaches)/\(entry)"
            guard !isProtected(path: fullPath) else { continue }
            let size = directoryOrFileSize(atPath: fullPath)
            guard size >= 512 * 1024 else { continue }
            let isApple = entry.hasPrefix("com.apple.")
            results.append(CleanItem(
                id: fullPath,
                name: entry,
                path: fullPath,
                category: .systemCache,
                sizeBytes: size,
                risk: isApple ? .caution : .safe,
                explanation: explainPath(name: entry, category: .systemCache, isApple: isApple),
                isSelected: !isApple
            ))
        }

        // 2. 用户日志（~/Library/Logs）
        let userLogs = "\(home)/Library/Logs"
        for entry in logEntries {
            if Task.isCancelled { return results }
            report("应用日志：\(entry)")
            let fullPath = "\(userLogs)/\(entry)"
            guard !isProtected(path: fullPath) else { continue }
            let size = directoryOrFileSize(atPath: fullPath)
            guard size >= 256 * 1024 else { continue }
            results.append(CleanItem(
                id: fullPath,
                name: "日志 · \(entry)",
                path: fullPath,
                category: .systemCache,
                sizeBytes: size,
                risk: .safe,
                explanation: "应用运行或崩溃产生的诊断日志，移入废纸篓不会影响软件正常使用。",
                isSelected: true
            ))
        }

        // 3. 开发工具缓存
        for (title, path, risk, desc) in devTargets {
            if Task.isCancelled { return results }
            report("开发缓存：\(title)")
            guard fm.fileExists(atPath: path), !isProtected(path: path) else { continue }
            let size = directoryOrFileSize(atPath: path)
            guard size >= 512 * 1024 else { continue }
            results.append(CleanItem(
                id: path,
                name: title,
                path: path,
                category: .devTools,
                sizeBytes: size,
                risk: risk,
                explanation: desc,
                isSelected: risk == .safe
            ))
        }

        // 4. 本地 AI 工具缓存（默认保护模型权重，标为谨慎）
        for (title, path, risk, desc) in aiTargets {
            if Task.isCancelled { return results }
            report("AI 工具缓存：\(title)")
            guard fm.fileExists(atPath: path), !isProtected(path: path) else { continue }
            let size = directoryOrFileSize(atPath: path)
            guard size >= 512 * 1024 else { continue }
            results.append(CleanItem(
                id: path,
                name: title,
                path: path,
                category: .aiTools,
                sizeBytes: size,
                risk: risk,
                explanation: desc,
                isSelected: risk == .safe
            ))
        }

        // 5. 废纸篓统计
        if !Task.isCancelled {
            report("统计系统废纸篓")
            let trashPath = "\(home)/.Trash"
            let trashSize = directoryOrFileSize(atPath: trashPath)
            if trashSize > 0 {
                results.append(CleanItem(
                    id: trashPath,
                    name: "系统废纸篓当前占用",
                    path: trashPath,
                    category: .trash,
                    sizeBytes: trashSize,
                    risk: .protected,
                    explanation: "废纸篓中的文件需在访达中手动确认「清倒废纸篓」才能彻底释放磁盘空间。",
                    isSelected: false
                ))
            }
        }

        return results.sorted { lhs, rhs in
            if lhs.sizeBytes != rhs.sizeBytes { return lhs.sizeBytes > rhs.sizeBytes }
            return lhs.name < rhs.name
        }
    }

    /// 扫描 /Applications 下的应用及关联残留
    static func scanInstalledApps() -> [InstalledAppInfo] {
        let fm = FileManager.default
        let appsDir = "/Applications"
        let home = fm.homeDirectoryForCurrentUser.path
        guard let entries = try? fm.contentsOfDirectory(atPath: appsDir) else { return [] }

        let searchBases: [(String, String)] = [
            ("应用支持", "\(home)/Library/Application Support"),
            ("缓存", "\(home)/Library/Caches"),
            ("偏好设置", "\(home)/Library/Preferences"),
            ("日志", "\(home)/Library/Logs"),
            ("容器数据", "\(home)/Library/Containers"),
        ]

        var apps: [InstalledAppInfo] = []

        for entry in entries where entry.hasSuffix(".app") {
            let appPath = "\(appsDir)/\(entry)"
            let bundle = Bundle(path: appPath)
            let bundleId = bundle?.bundleIdentifier
            let displayName = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
                ?? entry.replacingOccurrences(of: ".app", with: "")

            // 跳过系统自带核心应用，避免误卸载
            if let bid = bundleId, bid.hasPrefix("com.apple.") {
                continue
            }

            let appSize = directoryOrFileSize(atPath: appPath)
            var leftovers: [AppLeftoverItem] = []

            let candidateNames = Set([displayName, entry.replacingOccurrences(of: ".app", with: ""), bundleId].compactMap { $0 })

            for (label, base) in searchBases {
                for name in candidateNames where !name.isEmpty {
                    let candidates = label == "偏好设置" ? ["\(base)/\(name).plist"] : ["\(base)/\(name)"]
                    for path in candidates {
                        if fm.fileExists(atPath: path), !isProtected(path: path) {
                            let size = directoryOrFileSize(atPath: path)
                            if size > 0, !leftovers.contains(where: { $0.path == path }) {
                                leftovers.append(AppLeftoverItem(
                                    id: path,
                                    label: label,
                                    path: path,
                                    sizeBytes: size
                                ))
                            }
                        }
                    }
                }
            }

            apps.append(InstalledAppInfo(
                id: appPath,
                name: displayName,
                bundleIdentifier: bundleId,
                appPath: appPath,
                appSizeBytes: appSize,
                leftovers: leftovers.sorted { $0.sizeBytes > $1.sizeBytes }
            ))
        }

        return apps.sorted { $0.totalSizeBytes > $1.totalSizeBytes }
    }

    /// 安全移入废纸篓（绝不执行不可逆 rm -rf）
    static func moveToTrash(paths: [String]) -> CleanupSummary {
        let fm = FileManager.default
        var freed: Int64 = 0
        var successCount = 0
        var failed: [String] = []

        for path in paths {
            guard !isProtected(path: path) else {
                failed.append("\(path)（受安全护栏保护）")
                continue
            }
            guard fm.fileExists(atPath: path) else { continue }
            let size = directoryOrFileSize(atPath: path)
            let url = URL(fileURLWithPath: path)
            do {
                try fm.trashItem(at: url, resultingItemURL: nil)
                freed += size
                successCount += 1
            } catch {
                failed.append("\(url.lastPathComponent)：\(error.localizedDescription)")
            }
        }

        return CleanupSummary(freedBytes: freed, successCount: successCount, failedPaths: failed)
    }

    static func directoryOrFileSize(atPath path: String) -> Int64 {
        let fm = FileManager.default
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: path, isDirectory: &isDir) else { return 0 }

        let url = URL(fileURLWithPath: path)
        if !isDir.boolValue {
            let values = try? url.resourceValues(forKeys: [.totalFileAllocatedSizeKey, .fileSizeKey])
            return Int64(values?.totalFileAllocatedSize ?? values?.fileSize ?? 0)
        }

        let keys: [URLResourceKey] = [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileSizeKey]
        guard let enumerator = fm.enumerator(
            at: url,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            return 0
        }

        var total: Int64 = 0
        var counter = 0
        for case let fileURL as URL in enumerator {
            counter += 1
            if counter & 255 == 0 && Task.isCancelled {
                return total
            }
            guard let values = try? fileURL.resourceValues(forKeys: Set(keys)),
                  values.isRegularFile == true else { continue }
            total += Int64(values.totalFileAllocatedSize ?? values.fileSize ?? 0)
        }
        return total
    }

    private static func explainPath(name: String, category: CleanCategory, isApple: Bool) -> String {
        let lower = name.lowercased()
        if lower.contains("google") || lower.contains("chrome") {
            return "Chrome / Google 浏览器缓存文件，清理后网页图片与脚本会按需重新缓存，不影响书签和密码。"
        }
        if lower.contains("electron") || lower.contains("shipit") {
            return "Electron 桌面应用自动更新与界面缓存，移入废纸篓安全无副作用。"
        }
        if lower.contains("jetbrains") || lower.contains("vscode") || lower.contains("cursor") {
            return "代码编辑器索引与插件缓存，清理后下次打开项目会自动重建索引。"
        }
        if isApple {
            return "macOS 系统组件缓存。虽然多数会自动重建，但建议仅在空间紧张时勾选清理。"
        }
        return category == .systemCache
            ? "第三方应用的本地缓存目录，移入废纸篓后不会丢失应用设置或个人文档。"
            : "可按需清理的缓存目录。"
    }
}
