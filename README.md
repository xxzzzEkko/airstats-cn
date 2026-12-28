<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/logo-dark.png">
  <img src="docs/logo-light.png" alt="" width="104">
</picture>

<h3>AirStats · 简体中文版</h3>

一款极为轻量的 macOS 系统监控工具。

简体中文 | [English](README.en.md)

<hr width="140">

</div>

AirStats 是一个 Mac 菜单栏系统监控工具。它直接从内核读取 CPU、内存、GPU、网络、磁盘、电池、温度、进程和主机信息，并在三个地方展示：菜单栏本身、点击菜单栏图标弹出的下拉面板，以及可以常驻屏幕的桌面小组件。

它把「轻」做到了实处。菜单栏监控工具需要全天候运行，所以 AirStats 只占用几 MB 内存和不到百分之一的单核 CPU，而同类工具往往要吃掉几十 MB。它没有 Dock 图标，通过 Mach、IOKit、sysctl 和 CoreWLAN 读取系统状态。

## 关于本仓库

这是 [byrencheema/airstats](https://github.com/byrencheema/airstats) 的中文 fork。在原版基础上，将全部界面文案翻译为简体中文，覆盖菜单栏、下拉面板、桌面小组件、设置窗口、通知和更新提示；代码逻辑、注释与全部功能保持原样。感谢原作者 [Byren Cheema](https://github.com/byrencheema) 的开源贡献。

## 系统要求

- macOS 14 或更高版本
- Intel 或 Apple 芯片

## 安装

### 中文版（本 fork）：从源码构建

```sh
Scripts/build.sh release
cp -R .build/release/AirStats.app /Applications/
open /Applications/AirStats.app
```

`Scripts/build.sh` 会构建 Intel 和 Apple 芯片两种架构，合并为一个通用 `.app` 包，把 `Sparkle.framework` 拷贝进 `Contents/Frameworks`，并以 ad-hoc 方式签名。macOS 只把状态栏图标授予带签名且设置了 `LSUIElement` 的应用包。不带参数运行脚本则构建 debug 版本。

ad-hoc 签名足以运行自己构建的版本，但不足以分发：macOS 会拒绝从网络下载来的 ad-hoc 应用包。`Scripts/release.sh` 用于正式发布——用 Developer ID 证书签名，并把 Apple 公证票据附到 `.dmg` 上。

上游在 Apple 芯片 + Xcode 27 环境验证过通用构建；更早的 Xcode 和 macOS 构建环境可能可用但未验证。macOS 26 SDK 会启用 Liquid Glass；使用更早 SDK 构建时，AirStats 会回退到自带的材质和光泽效果。

### 英文原版

也可以从 [airstats.app](https://airstats.app) 下载英文原版（一个应用内含 Intel（`x86_64`）和 Apple 芯片（`arm64`）双架构，已签名公证，打开无警告），或用 Homebrew：

```sh
brew install --cask airstats
```

> **更新提示注意**：本 fork 的应用内更新源仍指向原作者的 airstats.app。如果收到更新提示并选择安装，应用会被替换回英文原版。如不需要，可在「设置 → 通用」关闭「自动检查更新」。

## 源码结构

| 路径 | 内容 |
| --- | --- |
| `Sources/AirStatKit` | 采集器、采样引擎、设置、格式化。不含 UI。 |
| `Sources/AirStatUI` | 菜单栏绘制、面板、桌面小组件、设置窗口、图表、设计系统。 |
| `Sources/AirStats` | 可执行入口、应用代理，以及 probe 和 render 命令。 |
| `Tests/AirStatKitTests` | 采集器契约测试，以及设置和格式化测试。 |
| `Scripts/build.sh` | 构建二进制并组装 `.app`。 |
| `Scripts/release.sh` | 签名、公证并打包发布的 `.dmg`。 |
| `Scripts/appcast.py` | 把一次发布写入 Sparkle 读取的 appcast。 |
| `Scripts/benchmark.py` | 在你的 Mac 上用一个共享时间窗采样各菜单栏监控工具。 |

`AirStatKit` 不导入 SwiftUI 或 AppKit，这让测试和 probe 可以在无窗口进程中运行。

## 参与贡献

[CONTRIBUTING.md](CONTRIBUTING.md) 列出了提交 pull request 前需要跑的检查和项目规范（面向上游仓库）。

## 联系方式

Bug 和功能请求请提到[上游 issue tracker](https://github.com/byrencheema/airstats/issues)。私密事宜请邮件联系 [hello@airstats.app](mailto:hello@airstats.app)。

## 许可

MIT，见 [LICENSE](LICENSE)。本 fork 遵循与原版相同的许可。
