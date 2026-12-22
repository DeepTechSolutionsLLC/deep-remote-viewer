<div align="center">

<img src="../assets/logo.png" width="88" alt="" />

# Deep Remote Viewer (DRV)

<sub>
<a href="../../README.md">English</a> ·
<a href="README.zh-CN.md">简体中文</a> ·
<a href="README.zh-TW.md">繁體中文</a> ·
<a href="README.ja.md">日本語</a> ·
<a href="README.ko.md">한국어</a> ·
<b>Deutsch</b> ·
<a href="README.fr.md">Français</a> ·
<a href="README.es.md">Español</a> ·
<a href="README.pt.md">Português</a>
</sub>

</div>

## Schnellstart

Lass es von deinem KI-Agenten installieren:

```text
Lies https://raw.githubusercontent.com/DeepTechSolutionsLLC/deep-remote-viewer/main/SKILL.md und installiere Deep Remote Viewer auf diesem Rechner.
```

Oder auf dem traditionellen Weg:

| Plattform | Voraussetzungen | Direkter Download |
| :--- | :--- | :--- |
| **macOS** | macOS 13.0+ (Apple Silicon) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |
| **Windows** | Windows 10 / 11 (x64) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |
| **Omarchy** | Arch Linux · Hyprland (x86_64) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |

1. **Host installieren** - unter macOS **Deep Remote Viewer.app** in `/Applications` ziehen und **Bildschirmaufnahme** sowie **Bedienungshilfen** erlauben; unter Windows das Installationsprogramm ausführen (siehe [windows/README.md](../../windows/README.md)); unter Omarchy (Arch Linux · Hyprland) das `.pkg.tar.zst`-Paket per `sudo pacman -U drv-*.pkg.tar.zst` installieren und den Benutzerdienst mit `systemctl --user enable --now drv-host.service` aktivieren.
2. **HTTPS-Zertifikate** („HTTPS Certificates“) in deiner [Tailscale Admin Console](https://login.tailscale.com/admin/dns) aktivieren - oder Deep Remote Viewer in den **LAN / VPN**-Modus für lokale Netze, Headscale, NetBird, ZeroTier oder eigenes WireGuard schalten.
3. **Verbinden:** Öffne `https://<your-machine>.ts.net:7443` im Browser oder scanne den QR-Code in Deep Remote Viewer - ohne Deep Remote Viewer-Viewer-App (im Tailscale-Modus muss das Gerät im Tailnet sein; im LAN-/VPN-Modus direkt öffnen).

> **Restriktive Tailscale-Grants / Firewalls:** Die Web-UI nutzt `tcp:7443`, während WebRTC-Medien dynamisches Peer-to-Peer-UDP (`udp:*`) verwenden. Erlaube beides vom Viewer zum Host, damit ICE nicht bei `checking` hängen bleibt.

<br />

## CLI & KI-Agenten

macOS, Windows und Omarchy liefern eine `drv`-CLI mit klarer Klartext-Ausgabe für Menschen und KI-Agenten mit (Details in [SKILL.md](../../SKILL.md)):

```sh
drv start                                           # Host lautlos starten & URL ausgeben (Omarchy: drv up)
drv status                                          # URL, Displays, Berechtigungen, Sitzungen & Peers
drv wake <peer|mac>                                 # Schlafenden Peer per LAN oder Tailnet-Relay wecken (macOS / Windows)
drv display add --width 1920 --height 1080 --hidpi  # 2x HiDPI virtuelles Display anlegen (macOS)
drv stop                                            # Host stoppen (Omarchy: systemctl --user stop drv-host.service)
```

<details>
<summary><b>Aus dem Quellcode bauen &amp; Entwicklung</b></summary>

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

Anleitungen für Apple-Notarisierung (`mise run release`), Benchmarks und E2E-Tests findest du in **[docs/DEVELOPMENT.md](../DEVELOPMENT.md)**.

</details>

[AGPL-3.0](../../LICENSE) · [GitHub](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer)
