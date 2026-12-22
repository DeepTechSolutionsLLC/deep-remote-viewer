<div align="center">

<img src="../assets/logo.png" width="88" alt="" />

# Deep Remote Viewer (DRV)

<sub>
<a href="../../README.md">English</a> ·
<a href="README.zh-CN.md">简体中文</a> ·
<b>繁體中文</b> ·
<a href="README.ja.md">日本語</a> ·
<a href="README.ko.md">한국어</a> ·
<a href="README.de.md">Deutsch</a> ·
<a href="README.fr.md">Français</a> ·
<a href="README.es.md">Español</a> ·
<a href="README.pt.md">Português</a>
</sub>

</div>

## 快速開始

請你的 Agent 自動安裝：

```text
請閱讀 https://raw.githubusercontent.com/DeepTechSolutionsLLC/deep-remote-viewer/main/SKILL.md 並在這台電腦上安裝 Deep Remote Viewer。
```

或者，如果你更習慣傳統方式：

| 平台 | 系統需求 | 直接下載 |
| :--- | :--- | :--- |
| **macOS** | macOS 13.0+ (Apple Silicon) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |
| **Windows** | Windows 10 / 11 (x64) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |
| **Omarchy** | Arch Linux · Hyprland (x86_64) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |

1. **安裝主機端** - macOS 將 **Deep Remote Viewer.app** 拖入 `/Applications` 並授予**螢幕錄製**與**輔助使用**權限；Windows 執行單檔安裝程式（詳見 [windows/README.md](../../windows/README.md)）；Omarchy（Arch Linux · Hyprland）使用 `sudo pacman -U drv-*.pkg.tar.zst` 安裝 `.pkg.tar.zst` 套件，並執行 `systemctl --user enable --now drv-host.service` 啟用使用者服務。
2. **啟用 HTTPS Certificates** - 在 [Tailscale 管理主控台](https://login.tailscale.com/admin/dns) 啟用 HTTPS 憑證；或切換為**區域網路 / VPN** 模式，相容本機區網、Headscale、NetBird、ZeroTier 或自建 WireGuard。
3. **開啟即連** - 在任意瀏覽器開啟 `https://<你的主機名稱>.ts.net:7443`，或掃描 Deep Remote Viewer 視窗中的 QR Code；無需安裝 Deep Remote Viewer 檢視端（Tailscale 模式需裝置已加入 tailnet，區域網路 / VPN 模式可直接開啟）。

> **嚴格的 Tailscale 權限 / 防火牆：** 網頁介面使用 `tcp:7443`，WebRTC 媒體使用暫時點對點 UDP（`udp:*`）。請同時允許檢視端連往主機端的這兩條通道，避免 ICE 停在 `checking`。

<br />

## CLI 與 AI Agent 自動化

macOS、Windows 與 Omarchy 均內建純文字輸出的 `drv` CLI，方便人與 AI Agent 直接讀取（完整 Agent 說明見 [SKILL.md](../../SKILL.md)）：

```sh
drv start                                           # 背景啟動主機端並輸出網址 (Omarchy: drv up)
drv status                                          # 查詢網址、顯示器、權限、連線與線上節點
drv wake <peer|mac>                                 # 透過區域網路或 Tailnet 中繼喚醒休眠節點 (macOS / Windows)
drv display add --width 1920 --height 1080 --hidpi  # 建立 2x HiDPI 虛擬顯示器 (macOS)
drv stop                                            # 停止主機端 (Omarchy: systemctl --user stop drv-host.service)
```

<details>
<summary><b>從原始碼建置與開發</b></summary>

<br />

```sh
# macOS (Swift 5.10+ / Xcode Command Line Tools)
mise run dev

# Windows (CMake 3.24+ / Visual Studio 2022 Build Tools)
.\windows\build.ps1 -Architecture x64

# Omarchy / Arch Linux (CMake + Ninja + Wayland + PipeWire)
./tailrtc/scripts/build_mbedtls_min.sh
cmake -S linux -B linux/build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build linux/build
```

Apple 公證（`mise run release`）、基準測試與端對端測試指南請參閱 **[docs/DEVELOPMENT.md](../DEVELOPMENT.md)**。

</details>

[AGPL-3.0](../../LICENSE) · [GitHub](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer)
