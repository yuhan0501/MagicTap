<p align="center">
  <img src="docs/logo.png" width="128" alt="MagicTap Logo">
</p>

<h1 align="center">MagicTap</h1>

<p align="center">
  <b>专为 Apple Magic Mouse 打造的可自定义分区轻点、手背防误触、拖动与可视化校准工具</b><br>
  <a href="README.md">English</a> · <b>简体中文</b>
</p>

---

## 为什么做 MagicTap？

macOS 原生只为触控板提供了“轻点来点按”，Magic Mouse 一直缺失这项能力。MagicTap 基于 **Swift + SwiftUI + 极简 C 桥接层** 从零编写，零第三方依赖，在保证零延迟手感的同时，提供多方案配置、手势规则自定义、热力图、统计图表与引导式自动校准。

## 核心特性

- **交互式触控面板与热力图**
  - 直接在 Magic Mouse 轮廓上**拖拽调整**红色后部屏蔽线（`minY`）、左右分界线（`splitX`）和两侧边缘死区。
  - 实时绘制触点椭圆与 `(y, size, majorAxis)` 读数，区分左键/中键/右键/拖动/静置/拦截状态。
  - 支持热力图叠加，直观查看有效点击区与手背误触热点。
- **多配置方案、自由规则与按 App 自动切换**
  - 内置 4 套预设：*Right-Handed Default*、*Left-Handed Mirror*、*Three-Zone Browser*、*Strict Palm Guard*。
  - 支持新建、复制、重命名、删除以及 **JSON 导入导出**。
  - 可将 6 种触控触发器（左区轻触、右区轻触、中键区轻触、左区轻点两下按住、双指轻触、三指轻触）自由映射到左/右/中键、双击、按住拖动或自定义快捷键（支持按键录制）。
  - 支持绑定应用 Bundle ID，切换前台 App 时自动切换对应方案。
- **零延迟点击与多层防误触引擎**
  - 左/右/中键区轻触抬指即触发（0 ms 人工延迟）。
  - 严格区域隔离：落在后部/边缘/中缝被屏蔽的触点，不会干扰前端有效区点击或触发滚动冷却。
  - 兼容静置手指：右手习惯中指常驻右键区时，食指轻点左区依然顺滑。
  - 覆盖悬停未实触、瞬时毛刺、面积/长轴过大、光标位移、滚动与滚后 `150ms` 冷却、双指同时落放等多重拦截。
- **左区轻点两下按住拖动**
  - 左区轻点一下后，在 `320ms` 内食指再次贴住左区并推动鼠标（位移 `≥ 4 px`）即以 `clickCount = 1` 进入拖动。
  - `CGEventTap` 实时将 `MouseMoved` 改写为 `LeftMouseDragged`，并屏蔽拖动期间的误滚动。
  - 所有合成事件均打上 `kCGEventSourceUserData = 'MTAP'` 标记，精确区分真实物理按键与模拟拖动按下；内置 `70ms` 电容断触宽限，防止轻推途中偶发断触。
- **SwiftUI Charts 图表与 30 秒引导式校准**
  - 内置「结果与拦截原因分布柱状图」与「触控时长 vs 面积散点图」（带当前阈值虚线参考）。
  - 引导式校准向导（5 次左键轻触 → 5 次右键轻触 → 4 次手背触碰），校准期间自动静音点击输出，自动计算推荐阈值并展示前后对比。

## 目录结构

```text
MagicTap/
├── Sources/
│   ├── CMultitouchBridge/   # 极简 C 桥接层，动态加载 MultitouchSupport.framework
│   ├── MagicTapCore/        # 纯 Swift 核心引擎、数据模型、分区判定与校准算法（可单测）
│   └── MagicTap/            # 菜单栏应用、CGEventTap 拦截器、配置存储与 SwiftUI 控制台
├── Tests/MagicTapCoreTests/ # XCTest 确定性单元测试
├── scripts/                 # 纯 CoreGraphics 原创矢量图标与 Logo 生成脚本
├── resources/               # AppIcon.icns 与中英文 Localizable.strings
└── build.sh                 # Release 编译、打包、签名与安装脚本
```

## 环境要求

- macOS 13.0 及以上
- Apple Magic Mouse（任意代）
- Xcode Command Line Tools（`xcode-select --install`）

## 编译、测试与安装

```bash
git clone https://github.com/yuhan/MagicTap.git
cd MagicTap

# 运行核心引擎单元测试
swift test

# Release 编译、ad-hoc 签名并安装至 /Applications/MagicTap.app
chmod +x build.sh
./build.sh
```

可选参数：
- `./build.sh --no-install`：仅生成 `build/MagicTap.app`，不自动安装。
- `SIGN_ID="Developer ID Application: Your Name (TEAMID)" ./build.sh`：使用自己的 Developer ID 证书签名。

启动后请在 **系统设置 → 隐私与安全性 → 辅助功能** 中允许 **MagicTap**。

> 提示：每次本地 ad-hoc 重新编译后二进制哈希会变化，若系统提示权限失效，点击弹窗中的**「重置并重新询问」**即可快速重新授权。

## 重新生成品牌图标

```bash
swift scripts/generate_brand_assets.swift
iconutil -c icns MagicTap.iconset -o resources/AppIcon.icns
rm -rf MagicTap.iconset
```

## 开源协议

[MIT License](LICENSE) © 2026 yuhan
