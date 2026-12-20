<div align="center">
  <img src="assets/icon.png" alt="ClearSpark Icon" width="116" height="116" />

  <h1>ClearSpark</h1>

  <p><strong>原生 macOS 智能清理、应用深度卸载与 AI 防误删助手</strong></p>
  <p>Native macOS system cleaner, deep app uninstaller &amp; AI-powered safety advisor.</p>

  <p>
    <img src="https://img.shields.io/badge/macOS-14%2B-1C1C1E?style=flat-square&logo=apple&logoColor=white" alt="macOS 14+" />
    <img src="https://img.shields.io/badge/Arch-Apple%20Silicon-0F9D8A?style=flat-square" alt="Apple Silicon" />
    <img src="https://img.shields.io/badge/Version-v1.0.0-00A86B?style=flat-square" alt="Version v1.0.0" />
    <img src="https://img.shields.io/badge/Safety-Trash--Only%20%26%20Guarded-007AFF?style=flat-square" alt="Trash-Only Safety" />
    <img src="https://img.shields.io/badge/License-MIT-64748B?style=flat-square" alt="MIT License" />
  </p>

  <h3>
    <a href="https://github.com/xudayangui/ClearSpark/releases/latest/download/ClearSpark-v1.0.0-macOS-arm64.dmg">⬇️ 下载 macOS 安装包（DMG · Apple Silicon）</a>
    &nbsp;·&nbsp;
    <a href="https://github.com/xudayangui/ClearSpark/releases/latest/download/ClearSpark-v1.0.0-macOS-arm64.zip">下载压缩包（ZIP）</a>
    &nbsp;·&nbsp;
    <a href="https://github.com/xudayangui/ClearSpark/releases">全部版本与说明</a>
  </h3>
</div>

---

## 为什么做 ClearSpark

macOS 日常使用与开发过程中，`~/Library/Caches`、Xcode DerivedData、Homebrew、npm/pip 以及本地 AI 工具缓存动辄堆积数十 GB。但传统清理软件往往存在三个痛点：

- **黑盒清理焦虑**：面对一长串陌生路径，不知道删了会不会丢登录态、项目配置或好不容易下载好的本地大模型权重。
- **过度侵入与臃肿**：常驻后台进程多、订阅昂贵、夹带遥测或静默执行不可逆删除。
- **卸载不彻底**：直接把 `.app` 拖进废纸篓后，`Application Support`、`Caches`、`Preferences`、`Containers` 下依然残留大量文件。

**ClearSpark** 以 100% 原生 SwiftUI 构建，零第三方依赖、零遥测、零静默永久删除——把清理的知情权与控制权完整交还给用户。

---

## 核心功能

- **智能分类扫描**：覆盖用户缓存/日志、开发工具缓存（Xcode DerivedData / DeviceSupport、Homebrew、npm、pnpm、pip、Gradle、Cargo）与本地 AI 缓存（Claude、Cursor、Ollama、Hugging Face、LM Studio），支持实时进度与毫秒级取消。
- **AI 防误删评估**：支持零成本本地 **Ollama**（内置本机模型自动检测）及 DeepSeek、OpenAI 或任意 OpenAI 兼容 HTTPS 接口；删除前用通俗中文解释目录来源与影响，评估后可直接一键勾选。
- **应用深度卸载**：自动关联 `/Applications` 第三方应用及其 `~/Library` 残留，支持逐项勾选保留配置文件；卸载前自动检测运行中应用，并排除自身防误操作。
- **菜单栏实时监控**：基于 macOS Mach API 轻量采样 CPU 负载、内存占用与磁盘已用空间，随时在菜单栏查看状态并一键发起扫描。

---

## 安全护栏与隐私承诺

- **只移入废纸篓**：所有清理与卸载均通过系统 `FileManager.trashItem` 执行，绝不调用不可逆 `rm -rf`，误删随时可在废纸篓还原。
- **硬编码目录保护**：底层强制锁定 `Desktop`、`Documents`、`Pictures`、`Movies`、`Music`、`.ssh`、`.gnupg`、`Keychains`、`Mail`、`Messages` 与 iOS 备份目录，同时校验真实解析路径与大小写变体，拦截符号链接绕过。
- **本地模型权重保护**：Ollama、Hugging Face、LM Studio 模型目录默认标为「谨慎」，绝不自动勾选。
- **密钥与零遥测**：API Key 加密存储于 macOS 系统钥匙串，远端请求强制 HTTPS，无任何后台统计或数据上报。

---

## 安装与首次打开

1. 点击页面上方链接下载 `.dmg` 安装包，双击后将 `ClearSpark.app` 拖入 `Applications`（应用程序）文件夹。
2. 由于当前开源版采用本地签名（尚未经过 Apple Developer 公证），首次打开若提示「无法验证开发者」或「已损坏」，在终端执行一次放行命令即可：
   ```bash
   xattr -cr /Applications/ClearSpark.app
   ```

---

## 从源码本地编译

无需打开 Xcode 工程，仅需 macOS 14+ 系统自带 Swift 工具链：

```bash
git clone git@github.com:xudayangui/ClearSpark.git
cd ClearSpark

# 仅编译 ClearSpark.app
./build.sh

# 编译并生成可分发 DMG 与 ZIP 安装包（输出至 dist/）
./build.sh --dmg
```

---

## 开源协议

本项目基于 [MIT License](LICENSE) 开源，欢迎提交 Issue 与 Pull Request。
