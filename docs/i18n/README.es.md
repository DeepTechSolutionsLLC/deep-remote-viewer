<div align="center">

<img src="../assets/logo.png" width="88" alt="" />

# Deep Remote Viewer (DRV)

<sub>
<a href="../../README.md">English</a> ·
<a href="README.zh-CN.md">简体中文</a> ·
<a href="README.zh-TW.md">繁體中文</a> ·
<a href="README.ja.md">日本語</a> ·
<a href="README.ko.md">한국어</a> ·
<a href="README.de.md">Deutsch</a> ·
<a href="README.fr.md">Français</a> ·
<b>Español</b> ·
<a href="README.pt.md">Português</a>
</sub>

</div>

## Inicio rápido

Pídele a tu agente que lo instale:

```text
Lee https://raw.githubusercontent.com/DeepTechSolutionsLLC/deep-remote-viewer/main/SKILL.md e instala Deep Remote Viewer en este equipo.
```

O, si prefieres el método tradicional:

| Plataforma | Requisitos | Descarga directa |
| :--- | :--- | :--- |
| **macOS** | macOS 13.0+ (Apple Silicon) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |
| **Windows** | Windows 10 / 11 (x64) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |
| **Omarchy** | Arch Linux · Hyprland (x86_64) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |

1. **Instala el host** en el equipo que quieres controlar - en macOS, arrastra **Deep Remote Viewer.app** a `/Applications` y concede permisos de **Grabación de pantalla** y **Accesibilidad**; en Windows, ejecuta el instalador de archivo único (ver [windows/README.md](../../windows/README.md)); en Omarchy (Arch Linux · Hyprland), instala el paquete `.pkg.tar.zst` con `sudo pacman -U drv-*.pkg.tar.zst` y activa el servicio de usuario con `systemctl --user enable --now drv-host.service`.
2. **Activa HTTPS Certificates** en tu [Consola de Tailscale](https://login.tailscale.com/admin/dns) - o cambia Deep Remote Viewer al modo **LAN / VPN** para redes locales, Headscale, NetBird, ZeroTier o WireGuard propio.
3. **Conéctate** abriendo `https://<your-machine>.ts.net:7443` en cualquier navegador o escaneando el código QR en Deep Remote Viewer - sin instalar visor de Deep Remote Viewer (en modo Tailscale, el dispositivo debe estar en tu tailnet; en modo LAN / VPN, abre el enlace directamente).

> **Grants de Tailscale / firewalls restrictivos:** la interfaz web usa `tcp:7443`, mientras que el flujo WebRTC usa UDP efímero punto a punto (`udp:*`). Permite ambos desde el visor hacia el host para que ICE no se quede en `checking`.

<br />

## CLI y agentes de IA

macOS, Windows y Omarchy incluyen una CLI `drv` con salida en texto plano para personas y agentes de IA (ver [SKILL.md](../../SKILL.md)):

```sh
drv start                                           # Inicia el host en segundo plano y muestra la URL (Omarchy: drv up)
drv status                                          # URL, pantallas, permisos, sesiones y nodos en línea
drv wake <peer|mac>                                 # Despierta un equipo en suspensión por LAN o relay Tailnet (macOS / Windows)
drv display add --width 1920 --height 1080 --hidpi  # Crea una pantalla virtual 2x HiDPI (macOS)
drv stop                                            # Detiene el host (Omarchy: systemctl --user stop drv-host.service)
```

<details>
<summary><b>Compilar desde el código fuente y desarrollo</b></summary>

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

Consulta **[docs/DEVELOPMENT.md](../DEVELOPMENT.md)** para notarización de Apple (`mise run release`), benchmarks y pruebas E2E.

</details>

[AGPL-3.0](../../LICENSE) · [GitHub](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer)
