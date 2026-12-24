<p align="center">
  <img src="docs/logo.png" width="128" alt="MagicTap Logo">
</p>

<h1 align="center">MagicTap</h1>

<p align="center">
  <b>专为 Apple Magic Mouse 打造的可自定义分区轻点、手背防误触、双模式拖动、平滑捏合缩放与可视化校准工具</b><br>
  <a href="https://magictap.himenu.vip">官方网站</a> · <a href="https://github.com/yuhan0501/MagicTap/releases">下载发布</a> · <a href="README.md">English</a> · <b>简体中文</b>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-13%2B-blue" alt="macOS 13+">
  <img src="https://img.shields.io/badge/arch-arm64%20%7C%20x86__64-informational" alt="Universal Binary">
  <img src="https://img.shields.io/badge/Apple-Notarized-success" alt="Apple Notarized">
  <img src="https://img.shields.io/badge/dependencies-zero-brightgreen" alt="Zero Dependencies">
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="MIT License">
</p>

<p align="center">
  <a href="https://magictap.himenu.vip/#surface">
    <img src="docs/magictap-hero.gif" width="760" alt="MagicTap — Apple Magic Mouse 交互式触控面板、手背防误触、双模式拖动与平滑捏合缩放">
  </a>
</p>

<p align="center">
  <a href="https://magictap.himenu.vip/#surface"><b>在线体验交互式触控面板 →</b></a> · <a href="https://github.com/yuhan0501/MagicTap/releases/latest"><b>下载公证版 Universal DMG</b></a> · <code>brew install --cask yuhan0501/tap/magictap</code>
</p>

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/preview-surface.png" alt="交互式触控面板、手背防误触死区与热力图"><br>
      <sub><b>交互式触控面板、手背防误触死区与热力图</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/preview-gestures.png" alt="双模式双指拖动与原生平滑捏合缩放"><br>
      <sub><b>双模式双指拖动与原生平滑捏合缩放</b></sub>
    </td>
  </tr>
</table>

---

## 为什么做 MagicTap？

macOS 原生只为触控板提供了“轻点来点按”与平滑双指缩放，Magic Mouse 一直缺失这些体验。MagicTap 基于 **Swift + SwiftUI + 极简 C 桥接层** 从零编写，**零第三方依赖**，经 Apple Developer ID 签名与公证，在保证零延迟手感的同时，提供多方案配置、手势规则自定义、热力图、统计图表与引导式自动校准。

## 核心特性

- **交互式触控面板与热力图**
  - 直接在 Magic Mouse 轮廓上**拖拽调整**红色后部屏蔽线（`minY`）、左右分界线（`splitX`）和两侧边缘死区。
  - 实时绘制触点椭圆与 `(y, size, majorAxis)` 读数，颜色区分左键/中键/右键/拖动/缩放/静置/拦截状态。
  - 支持热力图叠加，直观查看有效点击区与手背误触热点，并提供双指捏合缩放灵敏度滑块（`0.4x–2.5x`）。
- **双模式双指拖动与轻点两下拖动**
  - **左区轻点两下按住拖动**：左区轻点一下后，`320 ms` 内食指再次贴住左区并推动鼠标（位移 `≥ 4 px`）即以 `clickCount = 1` 进入拖动。
  - **拖动开关（轻点锁定/放下）**：双指轻点即可锁定或解除拖动（单指干净轻点同样可放下），配合悬浮点击穿透的**紫色锁定**光标指示器。
  - **按住拖动（松开停止）**：双指同时落指（间隔 `≤ 100 ms`）并在 `0.60 s` 内移动光标（`≥ 4 px`）即持续拖动；抬起任意一根手指经 `70 ms` 电容防抖后自动放下，配合**蓝色未锁定**光标指示器。
  - 独立高优先级线程上的 `CGEventTap` 实时将 `MouseMoved` 改写为 `LeftMouseDragged`，屏蔽拖动期间误滚动，并对所有合成事件打上 `kCGEventSourceUserData = 'MTAP'` 标记以精确区分真实物理按键。
- **原生平滑双指捏合缩放**
  - 通过原生 macOS `CGEvent` 手势生命周期合成平滑缩放事件，在 Safari、Chrome、预览、照片、Figma、地图等应用中以光标为中心连续缩放。
  - 按 Magic Mouse 真实物理长宽比换算毫米间距，支持 `0.4x–2.5x` 灵敏度调节。
  - 捏合期间及结束后 `200 ms` 自动抑制原生双指滑动与惯性滚动尾波。
  - 与双指按住拖动及双指轻点和弦互斥：张开手指即缩放，移动光标即拖动，互不干扰。
- **多配置方案、自由规则与按 App 自动切换**
  - 内置 4 套预设：*Right-Handed Default*、*Left-Handed Mirror*、*Three-Zone Browser*、*Strict Palm Guard*。
  - 支持新建、复制、重命名、删除以及 **JSON 导入导出**（向后兼容旧版配置文件）。
  - 支持绑定应用 Bundle ID，切换前台 App 时自动切换对应方案。
- **零延迟点击与多层防误触引擎**
  - 左/右/中键区轻触抬指即触发（0 ms 人工延迟）。
  - 严格区域隔离：落在后部/边缘/中缝被屏蔽的触点，不会干扰前端有效区点击或触发滚动冷却。
  - 兼容静置手指：右手习惯中指常驻右键区时，食指轻点左区依然顺滑。
  - 覆盖悬停未实触、瞬时毛刺、面积/长轴过大、光标位移、滚动与滚后 `150 ms` 冷却、双指同时落放等多重拦截。
- **定制矢量状态栏图标、图表、校准与检查更新**
  - 原创 `18×18 pt` CoreGraphics 矢量模板菜单栏图标，自动适配深/浅色模式，完整覆盖 6 种状态：*已连接开启*、*未连接鼠标*、*已停用*、*按住拖动*、*拖动锁定*、*缺少权限*。
  - 内置 SwiftUI `Charts`「结果与拦截原因分布柱状图」与「触控时长 vs 面积散点图」（带当前阈值虚线参考）。
  - 引导式校准向导（5 次左键轻触 → 5 次右键轻触 → 4 次手背触碰），校准期间自动静音点击输出，自动计算推荐阈值。
  - 原生支持**简体中文 / English** 双语界面（随 macOS 系统语言自动切换），内置按系统版本自适应的权限引导窗口。
  - 支持单实例保护，以及通过菜单栏和「关于」窗口手动检查 GitHub Releases 更新。

## 手势一览

| 触发器 | 默认动作 | 可选动作 / 模式 |
| :--- | :--- | :--- |
| 左区轻触 | 左键点击 | 禁用、左/右/中键、双击、拖动开关、快捷键 |
| 右区轻触 | 右键点击 | 禁用、左/右/中键、双击、拖动开关、快捷键 |
| 中键区轻触 | 禁用 | 需先启用中键点击区；可选动作同上 |
| 左区轻点两下按住 | 按住拖动 | 禁用、按住拖动 |
| 双指手势 | 拖动开关（轻点锁定/放下） | **拖动开关（轻点锁定/放下）**、**按住拖动（松开停止）**、点击、快捷键、禁用 |
| 三指同时轻触 | 禁用 | 禁用、点击、拖动开关、快捷键 |
| 双指捏合缩放 | 捏合缩放 | 禁用、捏合缩放（`0.4x–2.5x` 灵敏度） |

## 环境要求与硬件兼容性

- **macOS 13.0 (Ventura)** 及以上（`arm64` / `x86_64` 通用二进制）
- **Apple Magic Mouse**：
  - Magic Mouse 1 与 Magic Mouse 2（Lightning）— 开箱即用
  - Magic Mouse（USB-C，A3204）— 需 **macOS Sequoia 15.1+** 以启用系统原生 Multi-Touch 驱动（更旧版本系统仅将其识别为普通鼠标）
- 自动忽略 MacBook 内置触控板与外置 Magic Trackpad（`familyID` `128–135`）。
- 从源码编译需安装 Xcode Command Line Tools（`xcode-select --install`）。

## 安装方式

### 下载官方公证版本（推荐）

1. 前往 [GitHub Releases](https://github.com/yuhan0501/MagicTap/releases) 下载 `MagicTap-1.0.0-universal.dmg`。
2. 打开 DMG，将 **MagicTap** 拖入 **应用程序（Applications）** 文件夹。
3. 启动 MagicTap 后按内置权限引导完成授权：
   - **macOS 27.3+**：**系统设置 → 隐私与安全性 → 系统与 App 保护覆盖** → 点击 **+**（或在“最近请求”中选择 MagicTap），选择全局覆盖（“允许系统与 App 保护覆盖”），以确保桌面与所有 App 中都能正常轻点与拖动。
   - **macOS 27.0–27.2**：**系统设置 → 隐私与安全性 → 设备控制和数据访问** → 开启 **MagicTap**。
   - **macOS 13–26**：**系统设置 → 隐私与安全性 → 辅助功能** → 开启 **MagicTap**。

> **为什么 macOS 27.3+ 会提示“隐藏照片、浏览历史、监控所有内容”？**  
> 这是 Apple 对所有需要发送全局鼠标事件（`CGEvent`）的效率工具统一展示的最坏情况风险清单，开发者无法自定义或删减弹窗内容。MagicTap 仅读取外置 Magic Mouse 电容触控帧并监听鼠标/滚轮/手势事件——**绝不**注册键盘监听，也**绝不**访问照片、浏览历史、密码、文件或屏幕内容（详见 [`SECURITY.md`](SECURITY.md)）。如需隐藏运行时菜单栏的蓝色“实时活动”指示器，可在**系统与 App 保护覆盖**中点击 MagicTap 右侧的 **(i)** 按钮关闭。

正式发布版使用 **Apple Developer ID Application** 证书签名，启用 Hardened Runtime 并经 Apple 公证（Notarized），无 Gatekeeper 拦截，后续升级也不会重置授权。

### Homebrew Cask

已发布至官方 Tap [`yuhan0501/homebrew-tap`](https://github.com/yuhan0501/homebrew-tap)（配方同步于 [`packaging/homebrew/magictap.rb`](packaging/homebrew/magictap.rb)），直接一行命令安装公证通用版：

```bash
brew install --cask yuhan0501/tap/magictap
```

### 从源码编译

```bash
git clone https://github.com/yuhan0501/MagicTap.git
cd MagicTap

# 运行核心引擎单元测试
swift test

# Release 编译（自动检测 Developer ID 证书，或加 --adhoc 使用本地临时签名）
chmod +x build.sh
./build.sh
```

可选参数：
- `./build.sh --no-install`：仅生成 `build/MagicTap.app`，不自动安装。
- `./build.sh --universal`：编译通用二进制（`arm64` + `x86_64`）。
- `./build.sh --adhoc`：使用本地 ad-hoc 签名。
- `./scripts/release.sh`：执行测试、通用编译、公证、装订、DMG/ZIP 打包并生成 `dist/SHA256SUMS.txt`。

## 目录结构

```text
MagicTap/
├── Sources/
│   ├── CMultitouchBridge/   # 极简 C 桥接层，动态加载 MultitouchSupport.framework
│   ├── MagicTapCore/        # 纯 Swift 核心引擎、数据模型、分区判定与校准算法（可单测）
│   └── MagicTap/            # 菜单栏应用、矢量 StatusBarIcon、CGEventTap 拦截器、配置存储与 SwiftUI 界面
├── Tests/MagicTapCoreTests/ # XCTest 确定性单元测试（手势、双拖动模式、捏合缩放、版本号解析）
├── packaging/               # Homebrew Cask 配方与发布打包资源
├── scripts/                 # 品牌图标生成脚本与公证发布脚本
├── resources/               # AppIcon.icns、entitlements、PrivacyInfo.xcprivacy 与中英文文案
└── build.sh                 # Release 编译、打包、签名与安装脚本
```

## 隐私、安全与排障

- **零遥测**：零统计分析、零崩溃上报、零第三方 SDK、零后台联网请求（详见 [`PRIVACY.md`](PRIVACY.md) 与 `resources/PrivacyInfo.xcprivacy`）。
- **权限透明说明**：辅助功能 / “系统与 App 保护覆盖”权限与 `MultitouchSupport.framework` 使用原因详见 [`SECURITY.md`](SECURITY.md)。
- **本地有界日志**（不记录按键内容或屏幕信息）：
  - 运行日志（约 256 KB 上限）：`~/Library/Logs/magictap.log`
  - 事件环形日志（150 行 / 32 KB 上限）：`~/Library/Logs/magictap-events.log`
- **本地重新编译后提示权限失效**：ad-hoc 签名会改变二进制哈希，导致 macOS 重置授权；在权限引导窗口中点击**「重置并重新授权」**即可清除旧记录并快速重新授权。

## 重新生成品牌图标

```bash
swift scripts/generate_brand_assets.swift
iconutil -c icns MagicTap.iconset -o resources/AppIcon.icns
rm -rf MagicTap.iconset
```

## 参与贡献

欢迎提交 Issue 与 PR！请在提交前阅读 [`CONTRIBUTING.md`](CONTRIBUTING.md) 与 [`CHANGELOG.md`](CHANGELOG.md)。

## 开源协议

[MIT License](LICENSE) © 2026 yuhan0501
