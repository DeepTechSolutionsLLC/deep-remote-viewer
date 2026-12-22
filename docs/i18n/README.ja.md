<div align="center">

<img src="../assets/logo.png" width="88" alt="" />

# Deep Remote Viewer (DRV)

<sub>
<a href="../../README.md">English</a> ·
<a href="README.zh-CN.md">简体中文</a> ·
<a href="README.zh-TW.md">繁體中文</a> ·
<b>日本語</b> ·
<a href="README.ko.md">한국어</a> ·
<a href="README.de.md">Deutsch</a> ·
<a href="README.fr.md">Français</a> ·
<a href="README.es.md">Español</a> ·
<a href="README.pt.md">Português</a>
</sub>

</div>

## クイックスタート

AI エージェントにインストールを任せる：

```text
https://raw.githubusercontent.com/DeepTechSolutionsLLC/deep-remote-viewer/main/SKILL.md を読んで、このマシンに Deep Remote Viewer をインストールしてください。
```

従来の手順で手動インストールする場合：

| プラットフォーム | 要件 | 直接ダウンロード |
| :--- | :--- | :--- |
| **macOS** | macOS 13.0+ (Apple Silicon) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |
| **Windows** | Windows 10 / 11 (x64) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |
| **Omarchy** | Arch Linux · Hyprland (x86_64) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |

1. **ホストを導入** - macOS では **Deep Remote Viewer.app** を `/Applications` にドラッグして**画面収録**と**アクセシビリティ**を許可します。Windows では単一ファイルインストーラを実行します（詳細は [windows/README.md](../../windows/README.md)）。Omarchy（Arch Linux · Hyprland）では `sudo pacman -U drv-*.pkg.tar.zst` で `.pkg.tar.zst` パッケージをインストールし、`systemctl --user enable --now drv-host.service` でユーザーサービスを有効化します。
2. **HTTPS 証明書を有効化** - [Tailscale 管理コンソール](https://login.tailscale.com/admin/dns) で HTTPS 証明書を有効にするか、Deep Remote Viewer を **LAN / VPN** モードへ切り替えます（ローカル LAN、Headscale、NetBird、ZeroTier、カスタム WireGuard 対応）。
3. **接続** - 任意のブラウザで `https://<your-machine>.ts.net:7443` を開くか、Deep Remote Viewer ウィンドウの QR コードを読み取ります。Deep Remote Viewer ビューアアプリは不要です（Tailscale モードでは閲覧端末が tailnet に接続済みである必要があり、LAN / VPN モードではそのまま開けます）。

> **厳格な Tailscale ACL / ファイアウォール環境:** Web UI は `tcp:7443` を、WebRTC メディアは動的な P2P UDP（`udp:*`）を使用します。ICE が `checking` で止まらないよう、ビューアからホストへの両方の通信を許可してください。

<br />

## CLI と AI Agent 自動化

macOS・Windows・Omarchy のすべてで、人間にも AI エージェントにも読みやすいプレーンテキスト出力の `drv` CLI を同梱しています（詳細は [SKILL.md](../../SKILL.md)）：

```sh
drv start                                           # ホストをサイレント起動して URL を表示 (Omarchy: drv up)
drv status                                          # URL・ディスプレイ・権限・セッション・ピア一覧を表示
drv wake <peer|mac>                                 # LAN または Tailnet リレー経由でスリープ中のピアを起動 (macOS / Windows)
drv display add --width 1920 --height 1080 --hidpi  # 2x HiDPI 仮想ディスプレイを作成 (macOS)
drv stop                                            # ホストを停止 (Omarchy: systemctl --user stop drv-host.service)
```

<details>
<summary><b>ソースからのビルドと開発</b></summary>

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

Apple 公証（`mise run release`）、ベンチマーク、E2E テスト手順は **[docs/DEVELOPMENT.md](../DEVELOPMENT.md)** を参照してください。

</details>

[AGPL-3.0](../../LICENSE) · [GitHub](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer)
