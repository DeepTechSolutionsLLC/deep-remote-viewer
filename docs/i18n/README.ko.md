<div align="center">

<img src="../assets/logo.png" width="88" alt="" />

# Deep Remote Viewer (DRV)

<sub>
<a href="../../README.md">English</a> ·
<a href="README.zh-CN.md">简体中文</a> ·
<a href="README.zh-TW.md">繁體中文</a> ·
<a href="README.ja.md">日本語</a> ·
<b>한국어</b> ·
<a href="README.de.md">Deutsch</a> ·
<a href="README.fr.md">Français</a> ·
<a href="README.es.md">Español</a> ·
<a href="README.pt.md">Português</a>
</sub>

</div>

## 빠른 시작

AI 에이전트에게 설치를 맡겨 보세요:

```text
https://raw.githubusercontent.com/DeepTechSolutionsLLC/deep-remote-viewer/main/SKILL.md 를 읽고 이 컴퓨터에 Deep Remote Viewer를 설치해 주세요.
```

또는 기존 방식대로 직접 설치하려면:

| 플랫폼 | 요구 사항 | 직접 다운로드 |
| :--- | :--- | :--- |
| **macOS** | macOS 13.0+ (Apple Silicon) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |
| **Windows** | Windows 10 / 11 (x64) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |
| **Omarchy** | Arch Linux · Hyprland (x86_64) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |

1. **호스트 설치** - macOS는 **Deep Remote Viewer.app**을 `/Applications`로 옮긴 뒤 **화면 기록** 및 **손쉬운 사용** 권한을 허용하고, Windows는 단일 설치 파일을 실행합니다([windows/README.md](../../windows/README.md) 참고). Omarchy(Arch Linux · Hyprland)에서는 `sudo pacman -U drv-*.pkg.tar.zst`로 `.pkg.tar.zst` 패키지를 설치한 뒤 `systemctl --user enable --now drv-host.service`로 사용자 서비스를 활성화합니다.
2. **HTTPS 인증서 활성화** - [Tailscale 관리 콘솔](https://login.tailscale.com/admin/dns)에서 HTTPS 인증서를 켜거나, 로컬 LAN·Headscale·NetBird·ZeroTier·자체 WireGuard 환경에서는 **LAN / VPN** 모드로 전환하세요.
3. **연결** - 아무 브라우저에서 `https://<your-machine>.ts.net:7443`을 열거나 Deep Remote Viewer 창의 QR 코드를 스캔하세요. Deep Remote Viewer 뷰어 앱은 필요 없습니다(Tailscale 모드에서는 기기가 tailnet에 연결되어 있어야 하며 LAN / VPN 모드에서는 바로 열 수 있습니다).

> **엄격한 Tailscale 권한 / 방화벽 환경:** 웹 UI는 `tcp:7443`을, WebRTC 미디어는 임시 P2P UDP(`udp:*`)를 사용합니다. ICE가 `checking`에서 멈추지 않도록 뷰어에서 호스트로의 두 통신을 모두 허용하세요.

<br />

## CLI 및 AI 에이전트 자동화

macOS, Windows, Omarchy 모두 사람과 AI 에이전트가 바로 읽을 수 있는 일반 텍스트 출력의 `drv` CLI를 제공합니다(자세한 내용은 [SKILL.md](../../SKILL.md)):

```sh
drv start                                           # 호스트를 조용히 시작하고 URL 출력 (Omarchy: drv up)
drv status                                          # URL, 디스플레이, 권한, 세션 및 온라인 피어 조회
drv wake <peer|mac>                                 # LAN 또는 Tailnet 릴레이로 절전 중인 피어 깨우기 (macOS / Windows)
drv display add --width 1920 --height 1080 --hidpi  # 2x HiDPI 가상 디스플레이 생성 (macOS)
drv stop                                            # 호스트 중지 (Omarchy: systemctl --user stop drv-host.service)
```

<details>
<summary><b>소스에서 빌드 및 개발</b></summary>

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

Apple 공증(`mise run release`), 벤치마크, E2E 테스트 방법은 **[docs/DEVELOPMENT.md](../DEVELOPMENT.md)**를 참고하세요.

</details>

[AGPL-3.0](../../LICENSE) · [GitHub](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer)
