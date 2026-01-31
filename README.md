# Lc0Chess (原生 macOS App)

这是一个纯 AppKit 的原生 macOS App：
- 不使用 WebView / Python / HTTP 服务器
- App 内置 `lc0` 与权重 `BT4-332.pb`
- 与现有前端功能对齐（AI 对弈 / 自动对弈 / 推荐走子 / 走子评估 / 摆子模式 / 翻转棋盘 / 走子历史）

## 构建

克隆仓库后直接构建：

```bash
git clone https://github.com/Proton1917/lc0-macos-app.git
cd lc0-macos-app
bash build_app.sh
```

构建完成后：

```text
build/Lc0Chess.app
```

## 运行

双击 `.app` 启动即可。

如果出现系统安全提示，可在"系统设置 → 隐私与安全性"中选择允许打开。

## 仓库结构

- `bin/lc0` - lc0 引擎二进制 (arm64)
- `weights/BT4-332.pb` - 神经网络权重 (Git LFS)
- `Sources/` - Swift 源代码
- `AppIcon.icns` - 应用图标
