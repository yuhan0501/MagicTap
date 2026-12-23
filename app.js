(function () {
  "use strict";

  const I18N = {
    en: {
      navSurface: "Touch surface",
      navGestures: "Gestures",
      navSpecs: "Engineering",
      navInstall: "Install",
      navGitHub: "GitHub",
      heroTitle: "Tap, pinch, and drag on Magic Mouse.",
      heroSubtitle: "Zero-delay capacitive clicks, palm rejection, and native pinch zoom for macOS. Free, open source, and Apple notarized.",
      heroCta: "Download v1.0.0 Universal DMG",
      surfaceTitle: "Tune every millimeter of glass",
      surfaceLead: "Drag the palm deadzone or left and right split directly on the surface below, or tap anywhere on the glass to see how MagicTap classifies each touch in real time.",
      presetLabel: "Built-in profile preset",
      presetDefault: "Right-handed",
      presetLeft: "Left-handed",
      presetThree: "Three-zone",
      presetStrict: "Strict palm",
      heatmapLabel: "Touch heatmap overlay",
      heatmapDesc: "Visualize accepted fingertip zones against rear palm brushes.",
      pinchSliderLabel: "Pinch zoom sensitivity",
      readoutEvent: "Last touch event",
      readoutHint: "Tap the glass above",
      metricLastY: "y",
      metricSize: "size",
      calibNote: "Includes a 30-second calibration wizard: 5 left taps, 5 right taps, and 4 palm brushes with clicks muted while you calibrate.",
      lblLeft: "Left",
      lblMiddle: "Mid",
      lblRight: "Right",
      lblPalm: "Palm deadzone",
      tapLeft: "Left click (0 ms)",
      tapRight: "Right click (0 ms)",
      tapMiddle: "Middle click (0 ms)",
      tapPalm: "Blocked (rear palm)",
      tapMargin: "Blocked (side edge)",
      gesturesTitle: "Drag without pressing down",
      gesturesLead: "Switch between locking drag, hold-to-drag, and native cursor-centered pinch zoom per profile, with automatic switching by frontmost app Bundle ID.",
      modeToggle: "Toggle drag (lock)",
      modeHold: "Hold to drag (release)",
      modePinch: "Pinch to zoom",
      modeToggleHeading: "Lock dragging with a two-finger tap",
      modeToggleBody: "Tap with two fingers to lock a drag without straining your hand across monitors. A single clean tap or another two-finger tap releases immediately. A purple locked floating cursor indicator keeps state unmistakable without blocking clicks.",
      modeToggleSpec: "Also includes left double-tap and hold drag (320 ms window, 4 px threshold, clickCount = 1).",
      modeHoldHeading: "Hold two fingers to drag, lift to drop",
      modeHoldBody: "Land two fingers simultaneously (within 100 ms) and move the cursor to drag continuously. Lifting either finger releases cleanly after a 70 ms capacitive flicker grace window, guided by a blue unlocked cursor indicator.",
      modeHoldSpec: "Rewrites MouseMoved to LeftMouseDragged and suppresses accidental inertial scroll while dragging.",
      modePinchHeading: "Smooth cursor-centered zoom across apps",
      modePinchBody: "Aspect-corrected physical millimeter distance tracking sends native macOS magnify gestures to Safari, Chrome, Preview, Photos, Figma, and Maps. Mutually exclusive with two-finger drag so spreading zooms and moving drags.",
      modePinchSpec: "Sensitivity adjustable from 0.4x to 2.5x with 200 ms post-pinch scroll-tail suppression.",
      thTrigger: "Trigger",
      thDefault: "Default action",
      thOptions: "Available options",
      t1Name: "Left zone tap",
      t1Def: "Left click",
      t1Opt: "Disabled, left, right, middle, or double click, toggle drag, shortcut",
      t2Name: "Right zone tap",
      t2Def: "Right click",
      t2Opt: "Disabled, left, right, middle, or double click, toggle drag, shortcut",
      t3Name: "Middle zone tap",
      t3Def: "Disabled",
      t3Opt: "Enable middle zone first, then assign any action above",
      t4Name: "Left double-tap and hold",
      t4Def: "Drag hold",
      t4Opt: "Disabled or drag hold",
      t5Name: "Two-finger gesture",
      t5Def: "Toggle drag (lock)",
      t5Opt: "Toggle drag, hold to drag, clicks, shortcut, disabled",
      t6Name: "Three-finger tap",
      t6Def: "Disabled",
      t6Opt: "Disabled, clicks, toggle drag, shortcut",
      t7Name: "Two-finger pinch",
      t7Def: "Pinch to zoom",
      t7Opt: "Disabled or pinch to zoom (0.4x to 2.5x sensitivity)",
      archTitle: "Native Swift speed with zero telemetry",
      archLead: "Built from scratch without Electron, background network calls, or third-party SDKs, signed and notarized by Apple for macOS 13 and later.",
      f1Title: "Minimal native engine",
      f1Body: "Pure Swift and SwiftUI paired with a small C bridge that dynamically loads MultitouchSupport.framework with zero external dependencies.",
      f2Title: "Isolated drag thread",
      f2Body: "A dedicated high-priority CGEventTap thread rewrites drags cleanly, suppresses accidental scroll, and tags synthetic events to prevent conflicts.",
      f3Title: "Signed and notarized",
      f3Body: "Distributed as a universal arm64 and x86_64 binary with Hardened Runtime and Apple notarization so installation passes Gatekeeper cleanly.",
      f4Title: "Private by design",
      f4Body: "Zero analytics, zero crash reporting, no keyboard listeners, and a bundled PrivacyInfo.xcprivacy manifest with optional manual update checks.",
      f5Title: "Wide hardware support",
      f5Body: "Works with Magic Mouse 1, Magic Mouse 2 (Lightning), and USB-C (A3204 on macOS 15.1+). Built-in and external trackpads are ignored automatically.",
      f6Title: "Profiles, charts, and two languages",
      f6Body: "Ships with 4 presets, JSON import and export, SwiftUI Charts diagnostics, a 6-state menu bar icon, and automatic English or Simplified Chinese UI.",
      installTitle: "Install in under a minute",
      installLead: "Download the notarized Universal DMG directly from GitHub Releases or install via Homebrew Cask, then grant input control once in System Settings.",
      installCta: "Download v1.0.0 Universal DMG",
      copyBtn: "Copy",
      copiedBtn: "Copied",
      installAltPrefix: "All builds and SHA-256 checksums are on",
      permLabel: "Permission path by macOS version",
      permClassic: "Open System Settings, Privacy and Security, Accessibility, and toggle MagicTap on. Because releases are signed with Developer ID, future updates preserve your permission.",
      perm27: "Open System Settings, Privacy and Security, Device Control and Data Access, and enable MagicTap.",
      perm273: "Open System Settings, Privacy and Security, System and App Protection Override, click + (or select MagicTap under Recent Requests), and allow global override so taps and drags work across every app.",
      permNote: "MagicTap only reads Magic Mouse capacitive frames and mouse, scroll, and gesture events. It never registers keyboard listeners or reads photos, browser history, passwords, files, or screen contents.",
      footerCopy: "MagicTap is free and open source under the MIT License.",
      footerReleases: "Releases",
      footerPrivacy: "Privacy",
      footerSecurity: "Security",
      footerChangelog: "Changelog"
    },
    zh: {
      navSurface: "触控面板",
      navGestures: "手势",
      navSpecs: "架构",
      navInstall: "安装",
      navGitHub: "GitHub",
      heroTitle: "在 Magic Mouse 上轻点、捏合与拖动。",
      heroSubtitle: "专为 macOS 打造的零延迟电容轻点、手背防误触与原生捏合缩放工具。免费开源，经 Apple 公证。",
      heroCta: "下载 v1.0.0 通用版 DMG",
      surfaceTitle: "精准调校每一毫米玻璃表面",
      surfaceLead: "直接在下方轮廓上拖动红色手背屏蔽线或蓝色分界线，也可以轻点鼠标玻璃区域，实时查看 MagicTap 的触点判定结果。",
      presetLabel: "内置配置预设",
      presetDefault: "右手默认",
      presetLeft: "左手镜像",
      presetThree: "三区浏览器",
      presetStrict: "严格防误触",
      heatmapLabel: "触控热力图叠加",
      heatmapDesc: "直观对比有效指尖点击区与后部手背误触热点。",
      pinchSliderLabel: "双指捏合缩放灵敏度",
      readoutEvent: "最近触控事件",
      readoutHint: "轻点上方鼠标表面试试",
      metricLastY: "纵向 y",
      metricSize: "面积 size",
      calibNote: "内置 30 秒引导式校准向导：5 次左区轻触、5 次右区轻触与 4 次手背触碰，校准期间自动静音点击输出。",
      lblLeft: "左区",
      lblMiddle: "中键",
      lblRight: "右区",
      lblPalm: "手背屏蔽区",
      tapLeft: "左键点击 (0 ms)",
      tapRight: "右键点击 (0 ms)",
      tapMiddle: "中键点击 (0 ms)",
      tapPalm: "已拦截 (后部手背)",
      tapMargin: "已拦截 (两侧边缘)",
      gesturesTitle: "不必用力按压，也能顺滑拖动",
      gesturesLead: "按方案独立切换锁定拖动、按住拖动与光标中心平滑捏合缩放，并支持绑定前台 App Bundle ID 自动切换配置。",
      modeToggle: "拖动开关（锁定）",
      modeHold: "按住拖动（松开放下）",
      modePinch: "双指捏合缩放",
      modeToggleHeading: "双指轻点即可锁定或放下拖动",
      modeToggleBody: "双指轻点即可锁定拖动状态，跨屏移动文件和框选文本不再费力；单指干净轻点或再次双指轻点即可放下。紫色锁定悬浮光标清晰提示状态且不拦截点击。",
      modeToggleSpec: "同时支持左区轻点两下按住拖动（320 ms 窗口，位移 >= 4 px，clickCount = 1）。",
      modeHoldHeading: "双指同时按住拖动，抬指即放下",
      modeHoldBody: "双指在 100 ms 内同时落指并移动光标即可持续拖动；抬起任意一根手指经 70 ms 电容防抖后自动放下，配合蓝色未锁定悬浮光标指示器。",
      modeHoldSpec: "在独立线程上将 MouseMoved 改写为 LeftMouseDragged，并抑制拖动期间误滚动。",
      modePinchHeading: "在常用应用中平滑缩放",
      modePinchBody: "按 Magic Mouse 真实物理长宽比换算毫米间距，向 Safari、Chrome、预览、照片、Figma 与地图发送原生缩放手势。与双指拖动互斥，张开即缩放，移动即拖动。",
      modePinchSpec: "灵敏度支持 0.4x 至 2.5x 调节，结束后 200 ms 自动抑制惯性滚轮尾波。",
      thTrigger: "触发器",
      thDefault: "默认动作",
      thOptions: "可选动作",
      t1Name: "左区轻触",
      t1Def: "左键点击",
      t1Opt: "禁用、左/右/中键、双击、拖动开关、快捷键",
      t2Name: "右区轻触",
      t2Def: "右键点击",
      t2Opt: "禁用、左/右/中键、双击、拖动开关、快捷键",
      t3Name: "中键区轻触",
      t3Def: "禁用",
      t3Opt: "开启中键区后可选动作同上",
      t4Name: "左区轻点两下按住",
      t4Def: "按住拖动",
      t4Opt: "禁用或按住拖动",
      t5Name: "双指手势",
      t5Def: "拖动开关（锁定）",
      t5Opt: "拖动开关、按住拖动、点击、快捷键、禁用",
      t6Name: "三指同时轻触",
      t6Def: "禁用",
      t6Opt: "禁用、点击、拖动开关、快捷键",
      t7Name: "双指捏合",
      t7Def: "捏合缩放",
      t7Opt: "禁用或捏合缩放（0.4x 至 2.5x 灵敏度）",
      archTitle: "纯原生 Swift 性能，零遥测隐私保护",
      archLead: "从零编写，无 Electron、无后台联网、无第三方 SDK，经 Apple Developer ID 签名与公证，支持 macOS 13 及以上。",
      f1Title: "极简原生引擎",
      f1Body: "纯 Swift 与 SwiftUI 搭配极简 C 桥接层动态加载 MultitouchSupport.framework，零第三方依赖。",
      f2Title: "独立拖动线程",
      f2Body: "独立高优先级 CGEventTap 线程精准改写拖动事件，抑制误滚动，并对合成事件打标避免冲突。",
      f3Title: "签名与公证",
      f3Body: "通用二进制（arm64 与 x86_64），启用 Hardened Runtime 并完成 Apple 公证，免 Gatekeeper 警告。",
      f4Title: "默认隐私透明",
      f4Body: "零统计分析、零崩溃上报、不监听键盘，附带 PrivacyInfo.xcprivacy 清单，仅支持手动检查更新。",
      f5Title: "完整硬件兼容",
      f5Body: "兼容 Magic Mouse 1、2（Lightning）及 USB-C（A3204，需 macOS 15.1+），自动忽略触控板。",
      f6Title: "多方案、图表与双语",
      f6Body: "内置 4 套预设、JSON 导入导出、SwiftUI Charts 诊断图表、6 态矢量菜单栏图标与自动中英双语。",
      installTitle: "一分钟内完成安装",
      installLead: "从 GitHub Releases 下载已公证通用版 DMG，或通过 Homebrew Cask 安装，并在系统设置中授权一次即可开始使用。",
      installCta: "下载 v1.0.0 通用版 DMG",
      copyBtn: "复制",
      copiedBtn: "已复制",
      installAltPrefix: "所有构建版本与 SHA-256 校验文件均发布于",
      permLabel: "按 macOS 版本查看授权路径",
      permClassic: "打开系统设置、隐私与安全性、辅助功能，开启 MagicTap。正式版使用 Developer ID 签名，后续升级不会重置授权。",
      perm27: "打开系统设置、隐私与安全性、设备控制和数据访问，开启 MagicTap。",
      perm273: "打开系统设置、隐私与安全性、系统与 App 保护覆盖，点击加号（或在最近请求中选择 MagicTap）并允许全局覆盖，以确保所有应用中正常轻点与拖动。",
      permNote: "MagicTap 仅读取外置 Magic Mouse 电容触控帧以及鼠标、滚轮和手势事件，绝不注册键盘监听，也不访问照片、浏览历史、密码、文件或屏幕内容。",
      footerCopy: "MagicTap 基于 MIT 协议免费开源。",
      footerReleases: "版本发布",
      footerPrivacy: "隐私说明",
      footerSecurity: "安全说明",
      footerChangelog: "更新日志"
    }
  };

  let lang = "en";
  let activeMode = "toggle";
  let activeOs = "classic";

  // Mouse surface state (normalized coordinates)
  // Mouse rect inside viewBox: x=44..276 (w=232), y=20..500 (h=480)
  const MOUSE_X = 44;
  const MOUSE_Y = 20;
  const MOUSE_W = 232;
  const MOUSE_H = 480;

  const PRESETS = {
    default: { minY: 0.35, splitX: 0.50, middle: false, leftLabel: "Left", rightLabel: "Right" },
    left: { minY: 0.35, splitX: 0.50, middle: false, leftLabel: "Right", rightLabel: "Left" },
    three: { minY: 0.34, splitX: 0.50, middle: true, leftLabel: "Left", rightLabel: "Right" },
    strict: { minY: 0.46, splitX: 0.50, middle: false, leftLabel: "Left", rightLabel: "Right" }
  };

  const state = {
    preset: "default",
    minY: 0.35,   // 0=rear, 1=front
    splitX: 0.50, // 0=left, 1=right
    middle: false,
    margin: 0.07
  };

  function dict() {
    return I18N[lang];
  }

  function applyLanguage(nextLang) {
    lang = nextLang;
    document.documentElement.lang = lang === "zh" ? "zh-Hans" : "en";
    const d = dict();

    document.querySelectorAll("[data-i18n]").forEach((el) => {
      const key = el.getAttribute("data-i18n");
      if (d[key]) el.textContent = d[key];
    });

    document.querySelectorAll(".lang-btn").forEach((btn) => {
      const active = btn.dataset.lang === lang;
      btn.classList.toggle("is-active", active);
      btn.setAttribute("aria-selected", active ? "true" : "false");
    });

    updateModeCopy();
    updatePermissionCopy();
    renderSurface();
  }

  function updateModeCopy() {
    const d = dict();
    const h = document.getElementById("mode-heading");
    const b = document.getElementById("mode-body");
    const s = document.getElementById("mode-spec");
    if (activeMode === "toggle") {
      h.textContent = d.modeToggleHeading;
      b.textContent = d.modeToggleBody;
      s.textContent = d.modeToggleSpec;
    } else if (activeMode === "hold") {
      h.textContent = d.modeHoldHeading;
      b.textContent = d.modeHoldBody;
      s.textContent = d.modeHoldSpec;
    } else {
      h.textContent = d.modePinchHeading;
      b.textContent = d.modePinchBody;
      s.textContent = d.modePinchSpec;
    }
  }

  function updatePermissionCopy() {
    const d = dict();
    const el = document.getElementById("perm-steps");
    if (activeOs === "classic") el.textContent = d.permClassic;
    else if (activeOs === "os27") el.textContent = d.perm27;
    else el.textContent = d.perm273;
  }

  function renderSurface() {
    const d = dict();
    const splitPx = MOUSE_X + state.splitX * MOUSE_W;
    const minYPx = MOUSE_Y + (1 - state.minY) * MOUSE_H;
    const midHalf = state.middle ? 26 : 0;

    const zLeft = document.getElementById("zone-left");
    const zMid = document.getElementById("zone-middle");
    const zRight = document.getElementById("zone-right");
    const zPalm = document.getElementById("zone-palm");

    const leftW = Math.max(0, splitPx - midHalf - MOUSE_X);
    const rightX = Math.min(MOUSE_X + MOUSE_W, splitPx + midHalf);
    const rightW = Math.max(0, MOUSE_X + MOUSE_W - rightX);
    const activeH = Math.max(0, minYPx - MOUSE_Y);

    zLeft.setAttribute("x", MOUSE_X);
    zLeft.setAttribute("width", leftW);
    zLeft.setAttribute("height", activeH);

    zMid.setAttribute("x", splitPx - midHalf);
    zMid.setAttribute("width", midHalf * 2);
    zMid.setAttribute("height", activeH);
    zMid.setAttribute("opacity", state.middle ? "1" : "0");

    zRight.setAttribute("x", rightX);
    zRight.setAttribute("width", rightW);
    zRight.setAttribute("height", activeH);

    zPalm.setAttribute("y", minYPx);
    zPalm.setAttribute("height", Math.max(0, MOUSE_Y + MOUSE_H - minYPx));

    // Swap colors subtly for left-handed mirror preset
    const isMirror = state.preset === "left";
    zLeft.setAttribute("fill", isMirror ? "rgba(16,185,129,0.12)" : "rgba(56,189,248,0.12)");
    zRight.setAttribute("fill", isMirror ? "rgba(56,189,248,0.12)" : "rgba(16,185,129,0.10)");

    // Handles
    const lineSplit = document.getElementById("line-split");
    const hitSplit = document.getElementById("hit-split");
    const knobSplit = document.getElementById("knob-split");
    [lineSplit, hitSplit].forEach((el) => {
      el.setAttribute("x1", splitPx);
      el.setAttribute("x2", splitPx);
      el.setAttribute("y2", minYPx);
    });
    knobSplit.setAttribute("x", splitPx - 10);
    knobSplit.setAttribute("y", Math.max(48, Math.min(minYPx - 52, 90)));

    const lineMinY = document.getElementById("line-miny");
    const hitMinY = document.getElementById("hit-miny");
    const knobMinY = document.getElementById("knob-miny");
    [lineMinY, hitMinY].forEach((el) => {
      el.setAttribute("y1", minYPx);
      el.setAttribute("y2", minYPx);
    });
    knobMinY.setAttribute("y", minYPx - 10);

    // Labels
    const lblLeft = document.getElementById("lbl-left");
    const lblMid = document.getElementById("lbl-middle");
    const lblRight = document.getElementById("lbl-right");
    const lblPalm = document.getElementById("lbl-palm");
    const labelY = Math.max(150, minYPx - 42);

    lblLeft.textContent = isMirror ? d.lblRight : d.lblLeft;
    lblRight.textContent = isMirror ? d.lblLeft : d.lblRight;
    lblLeft.setAttribute("x", MOUSE_X + leftW * 0.52);
    lblLeft.setAttribute("y", labelY);
    lblRight.setAttribute("x", rightX + rightW * 0.48);
    lblRight.setAttribute("y", labelY);
    lblMid.textContent = d.lblMiddle;
    lblMid.setAttribute("x", splitPx);
    lblMid.setAttribute("y", labelY - 34);
    lblMid.setAttribute("opacity", state.middle ? "1" : "0");
    document.getElementById("line-split").setAttribute("opacity", state.middle ? "0.35" : "1");
    lblPalm.textContent = d.lblPalm;
    lblPalm.setAttribute("y", Math.min(460, minYPx + Math.max(48, (MOUSE_Y + MOUSE_H - minYPx) * 0.56)));

    document.getElementById("hm-mid").setAttribute("opacity", state.middle ? "1" : "0");
    document.getElementById("hm-mid").setAttribute("cx", splitPx);
    document.getElementById("hm-palm").setAttribute("cy", Math.min(440, minYPx + 64));

    document.getElementById("metric-miny").textContent = state.minY.toFixed(2);
    document.getElementById("metric-splitx").textContent = state.splitX.toFixed(2);
  }

  function svgPoint(evt, svg) {
    const pt = svg.createSVGPoint();
    pt.x = evt.clientX;
    pt.y = evt.clientY;
    const ctm = svg.getScreenCTM();
    return ctm ? pt.matrixTransform(ctm.inverse()) : { x: 160, y: 200 };
  }

  function spawnRipple(x, y, color) {
    const layer = document.getElementById("ripple-layer");
    const ns = "http://www.w3.org/2000/svg";
    const ring = document.createElementNS(ns, "circle");
    ring.setAttribute("cx", x);
    ring.setAttribute("cy", y);
    ring.setAttribute("r", "20");
    ring.setAttribute("fill", "none");
    ring.setAttribute("stroke", color);
    ring.setAttribute("stroke-width", "3");
    ring.setAttribute("class", "ripple-ring");

    const dot = document.createElementNS(ns, "ellipse");
    dot.setAttribute("cx", x);
    dot.setAttribute("cy", y);
    dot.setAttribute("rx", "11");
    dot.setAttribute("ry", "15");
    dot.setAttribute("fill", color);
    dot.setAttribute("fill-opacity", "0.78");
    dot.setAttribute("stroke", "#ffffff");
    dot.setAttribute("stroke-width", "1.5");

    layer.innerHTML = "";
    layer.appendChild(ring);
    layer.appendChild(dot);
  }

  function classifyTap(x, y) {
    const d = dict();
    const nx = Math.max(0, Math.min(1, (x - MOUSE_X) / MOUSE_W));
    const ny = Math.max(0, Math.min(1, 1 - (y - MOUSE_Y) / MOUSE_H));
    const midHalfNorm = state.middle ? 26 / MOUSE_W : 0;

    let label = d.tapLeft;
    let color = "#38bdf8";
    let size = 1.42;

    if (ny < state.minY) {
      label = d.tapPalm;
      color = "#f43f5e";
      size = 3.10;
    } else if (nx < state.margin || nx > 1 - state.margin) {
      label = d.tapMargin;
      color = "#f59e0b";
      size = 2.05;
    } else if (state.middle && Math.abs(nx - state.splitX) <= midHalfNorm) {
      label = d.tapMiddle;
      color = "#f59e0b";
      size = 1.54;
    } else {
      const onLeft = nx < state.splitX;
      const isLeftClick = state.preset === "left" ? !onLeft : onLeft;
      label = isLeftClick ? d.tapLeft : d.tapRight;
      color = isLeftClick ? "#38bdf8" : "#10b981";
      size = isLeftClick ? 1.38 : 1.48;
    }

    document.getElementById("readout-status").textContent = label;
    document.getElementById("readout-status").style.color = color;
    document.getElementById("metric-y").textContent = ny.toFixed(2);
    document.getElementById("metric-size").textContent = size.toFixed(2);
    spawnRipple(x, y, color);
  }

  // Bind dragging + tap simulation on SVG
  const svg = document.getElementById("mouse-svg");
  let dragging = null;

  document.getElementById("handle-miny").addEventListener("pointerdown", (e) => {
    e.stopPropagation();
    dragging = "miny";
    svg.setPointerCapture(e.pointerId);
  });

  document.getElementById("handle-split").addEventListener("pointerdown", (e) => {
    e.stopPropagation();
    dragging = "split";
    svg.setPointerCapture(e.pointerId);
  });

  svg.addEventListener("pointermove", (e) => {
    if (!dragging) return;
    const pt = svgPoint(e, svg);
    if (dragging === "miny") {
      state.minY = Math.max(0.18, Math.min(0.62, 1 - (pt.y - MOUSE_Y) / MOUSE_H));
    } else if (dragging === "split") {
      state.splitX = Math.max(0.28, Math.min(0.72, (pt.x - MOUSE_X) / MOUSE_W));
    }
    renderSurface();
  });

  svg.addEventListener("pointerup", (e) => {
    if (dragging) {
      dragging = null;
      return;
    }
    const pt = svgPoint(e, svg);
    if (pt.x >= MOUSE_X && pt.x <= MOUSE_X + MOUSE_W && pt.y >= MOUSE_Y && pt.y <= MOUSE_Y + MOUSE_H) {
      classifyTap(pt.x, pt.y);
    }
  });

  svg.addEventListener("pointercancel", () => {
    dragging = null;
  });

  // Preset buttons
  document.querySelectorAll("[data-preset]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const id = btn.dataset.preset;
      const p = PRESETS[id];
      if (!p) return;
      state.preset = id;
      state.minY = p.minY;
      state.splitX = p.splitX;
      state.middle = p.middle;
      document.querySelectorAll("[data-preset]").forEach((b) => {
        const active = b === btn;
        b.classList.toggle("is-active", active);
        b.setAttribute("aria-selected", active ? "true" : "false");
      });
      renderSurface();
    });
  });

  // Heatmap switch
  document.getElementById("toggle-heatmap").addEventListener("change", (e) => {
    document.getElementById("heatmap-layer").setAttribute("opacity", e.target.checked ? "0.95" : "0");
  });

  // Pinch sensitivity slider
  document.getElementById("pinch-slider").addEventListener("input", (e) => {
    document.getElementById("pinch-value").textContent = parseFloat(e.target.value).toFixed(1) + "x";
  });

  // Gesture mode tabs
  document.querySelectorAll("[data-mode]").forEach((btn) => {
    btn.addEventListener("click", () => {
      activeMode = btn.dataset.mode;
      document.querySelectorAll("[data-mode]").forEach((b) => {
        const active = b === btn;
        b.classList.toggle("is-active", active);
        b.setAttribute("aria-selected", active ? "true" : "false");
      });
      document.querySelectorAll("[data-mode-panel]").forEach((p) => {
        p.classList.toggle("is-active", p.dataset.modePanel === activeMode);
      });
      updateModeCopy();
    });
  });

  // macOS permission tabs
  document.querySelectorAll("[data-os]").forEach((btn) => {
    btn.addEventListener("click", () => {
      activeOs = btn.dataset.os;
      document.querySelectorAll("[data-os]").forEach((b) => {
        const active = b === btn;
        b.classList.toggle("is-active", active);
        b.setAttribute("aria-selected", active ? "true" : "false");
      });
      updatePermissionCopy();
    });
  });

  // Language switcher
  document.querySelectorAll(".lang-btn").forEach((btn) => {
    btn.addEventListener("click", () => applyLanguage(btn.dataset.lang));
  });

  // Copy Homebrew command
  document.getElementById("copy-brew").addEventListener("click", async (e) => {
    const btn = e.currentTarget;
    const text = document.getElementById("brew-cmd").textContent.trim();
    try {
      await navigator.clipboard.writeText(text);
    } catch (_) {
      const ta = document.createElement("textarea");
      ta.value = text;
      document.body.appendChild(ta);
      ta.select();
      document.execCommand("copy");
      ta.remove();
    }
    btn.textContent = dict().copiedBtn;
    setTimeout(() => {
      btn.textContent = dict().copyBtn;
    }, 1800);
  });

  // Scroll-aware header
  const header = document.getElementById("site-header");
  const syncHeader = () => header.classList.toggle("is-scrolled", window.scrollY > 12);
  window.addEventListener("scroll", syncHeader, { passive: true });
  syncHeader();

  // Initial render
  renderSurface();
})();
