# ClearSpark 商用落地路线图（0 域名起步）

- **产品名称**：ClearSpark
- **Bundle Identifier**：`com.dayangui.clearspark`（0 域名起步，无需提前购买域名）
- **核心定位**：原生 SwiftUI macOS 清理 + AI 防误删助手（一次买断制，零遥测，默认移入废纸篓）

---

## 阶段一：品牌独立与合规筹备（已完成基础版）
- [x] 确定独立品牌名 **ClearSpark** 与 Bundle ID `com.dayangui.clearspark`
- [x] 彻底去第三方 CLI 依赖，重写为纯 Swift 原生扫描与安全清理引擎
- [x] 生成独立四角闪光星图标（`AppIcon.icns`）与「关于与许可」页面
- [ ] 细化商业版品牌视觉与官网宣传截图

## 阶段二：核心产品功能补齐（进行中）
- [x] **智能清理**：用户缓存/日志、Xcode/Homebrew/npm/pip/Gradle/Cargo、本地 AI 工具缓存（保护模型权重）
- [x] **应用深度卸载**：扫描 `/Applications` 第三方应用及 `~/Library` 关联残留，支持移入废纸篓
- [x] **AI 防误删**：本地规则库解读 + 实时直连本地 Ollama（免费离线）/ DeepSeek / OpenAI 兼容 API
- [x] **菜单栏实时监控**：顶部常驻显示磁盘可用空间，下拉展示实时 CPU、内存、磁盘负载与一键扫描入口
- [ ] **磁盘空间分析（Space Lens）**：可视化目录树 / 色块图定位大文件

## 阶段三：权限引导、稳定性与自动更新
- [x] 硬编码安全护栏（锁定 Desktop/Documents/Pictures/SSH/Keychains 等关键目录）
- [x] 完全磁盘访问权限检测与系统设置直达按钮
- [x] 扫描实时进度条与随时取消支持
- [x] Git 仓库初始化与 `.gitignore` 规范
- [ ] 完善首次启动权限图文引导流
- [ ] 集成开源 **Sparkle** 自动更新框架（`appcast.xml` 托管在 GitHub Releases）

## 阶段四：苹果官方签名、公证与分发
- [ ] 注册 Apple Developer Program（$99/年）
- [ ] 使用 Developer ID Application 证书签名并通过 `xcrun notarytool` 提交公证与 `staple`
- [ ] 制作带拖拽安装背景的 `.dmg` 安装包，托管至 GitHub Releases（0 域名成本）

## 阶段五：商业化收款与推广上线
- [ ] 接入一次买断制收款与激活码校验（海外：Lemon Squeezy / Paddle；国内：面包多 / 爱发电）
- [ ] 使用 Vercel / Cloudflare Pages / GitHub Pages 部署免费单页官网（含隐私政策与试用下载）
- [ ] 首发 V2EX、Product Hunt、小红书、即刻、X 与 Reddit（`r/macapps`）

---

## 启动成本预估（0 域名方案）
| 项目 | 预计费用 | 说明 |
| :--- | :--- | :--- |
| 域名 | $0 | 前期使用 `com.dayangui.clearspark` + Vercel / GitHub Releases |
| Apple 开发者账号 | $99 / 年 | 正式对外分发签名与公证必备 |
| 下载与官网托管 | $0 | GitHub Releases + Vercel / Cloudflare Pages 免费额度 |
| 收款与激活码 | $0 固定费 | 成交后按平台抽成（Lemon Squeezy / Paddle 约 5% + $0.5） |
