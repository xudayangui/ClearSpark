# ClearSpark

> 纯原生 SwiftUI 打造的轻量级 macOS 系统清理、应用深度卸载与 **AI 防误删助手**。  
> 零第三方依赖 · 零遥测 · 所有清理默认移入废纸篓 · 关键个人目录硬编码保护。

[![License: MIT](https://img.shields.io/badge/License-MIT-007AFF.svg)](LICENSE)
[![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-007AFF.svg)](https://github.com/xudayangui/ClearSpark/releases/latest)
[![Release](https://img.shields.io/github/v/release/xudayangui/ClearSpark?color=248A3D&label=Download)](https://github.com/xudayangui/ClearSpark/releases/latest)

---

## 下载安装

### 方式一：直接下载安装包（推荐）

前往 [GitHub Releases](https://github.com/xudayangui/ClearSpark/releases/latest) 下载最新版本，或直接点击下方链接：

- **Apple Silicon (M1/M2/M3/M4) DMG 安装包**：[下载 ClearSpark-v1.0.0-macOS-arm64.dmg](https://github.com/xudayangui/ClearSpark/releases/latest/download/ClearSpark-v1.0.0-macOS-arm64.dmg)
- **Apple Silicon 绿色压缩包 (ZIP)**：[下载 ClearSpark-v1.0.0-macOS-arm64.zip](https://github.com/xudayangui/ClearSpark/releases/latest/download/ClearSpark-v1.0.0-macOS-arm64.zip)

1. 双击 `.dmg` 文件，将 `ClearSpark.app` 拖入 `Applications`（应用程序）文件夹。
2. 由于当前开源版采用本地签名（尚未经过 Apple Developer 公证），首次打开若提示「无法验证开发者」或「已损坏」，请在终端执行一次放行命令即可正常打开：
   ```bash
   xattr -cr /Applications/ClearSpark.app
   ```

### 方式二：从源码本地一键编译

无需打开 Xcode 工程，仅需系统自带 Swift 工具链（macOS 14+）：

```bash
git clone git@github.com:xudayangui/ClearSpark.git
cd ClearSpark

# 仅编译 ClearSpark.app
./build.sh

# 编译并生成可分发 DMG 与 ZIP 安装包（输出至 dist/）
./build.sh --dmg
```

---

## 核心特性

- **智能分类清理**：自动扫描用户缓存/日志、开发者缓存（Xcode DerivedData、Homebrew、npm、pnpm、pip、Gradle、Cargo）与本地 AI 缓存（Claude、Cursor、Ollama、Hugging Face、LM Studio），支持实时进度与随时取消。
- **硬编码安全护栏**：底层代码强制锁定 `Desktop`、`Documents`、`Pictures`、`Movies`、`Music`、`.ssh`、`.gnupg`、`Keychains`、`Mail`、`Messages` 与 iOS 备份目录，校验真实解析路径与大小写变体，拦截符号链接绕过；所有删除仅调用系统 `FileManager.trashItem` 移入废纸篓。
- **应用深度卸载**：扫描 `/Applications` 第三方应用并关联 `~/Library` 残留文件，支持逐项勾选保留配置、防卸载运行中应用、排除自身防误操作。
- **AI 防误删评估**：支持零成本本地 **Ollama**（内置本机模型自动检测）及 DeepSeek、OpenAI 或任意 OpenAI 兼容 HTTPS 接口；API Key 加密存储于 macOS 系统钥匙串，清理前用通俗中文解释目录用途与影响。
- **菜单栏实时监控**：基于 macOS Mach API 轻量采样 CPU 负载、内存占用与磁盘已用空间，随时一键发起扫描。

---

## 开源协议

本项目基于 [MIT License](LICENSE) 开源，欢迎提交 Issue 与 Pull Request。
