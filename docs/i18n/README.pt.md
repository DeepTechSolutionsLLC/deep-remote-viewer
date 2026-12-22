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
<a href="README.es.md">Español</a> ·
<b>Português</b>
</sub>

</div>

## Início rápido

Peça ao seu agente para instalar:

```text
Leia https://raw.githubusercontent.com/DeepTechSolutionsLLC/deep-remote-viewer/main/SKILL.md e instale o Deep Remote Viewer nesta máquina.
```

Ou, se preferir o modo tradicional:

| Plataforma | Requisitos | Download direto |
| :--- | :--- | :--- |
| **macOS** | macOS 13.0+ (Apple Silicon) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |
| **Windows** | Windows 10 / 11 (x64) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |
| **Omarchy** | Arch Linux · Hyprland (x86_64) | [Deep Remote Viewer ↗](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) |

1. **Instale o host** na máquina que deseja controlar - no macOS, arraste **Deep Remote Viewer.app** para `/Applications` e conceda **Gravação de Tela** e **Acessibilidade**; no Windows, execute o instalador de arquivo único (veja [windows/README.md](../../windows/README.md)); no Omarchy (Arch Linux · Hyprland), instale o pacote `.pkg.tar.zst` com `sudo pacman -U drv-*.pkg.tar.zst` e ative o serviço de usuário com `systemctl --user enable --now drv-host.service`.
2. **Ative os certificados HTTPS** (*HTTPS Certificates*) no [Console do Tailscale](https://login.tailscale.com/admin/dns) - ou alterne o Deep Remote Viewer para o modo **LAN / VPN** para redes locais, Headscale, NetBird, ZeroTier ou WireGuard próprio.
3. **Conecte-se** abrindo `https://<your-machine>.ts.net:7443` em qualquer navegador ou escaneando o QR code no Deep Remote Viewer - sem instalar visualizador Deep Remote Viewer (no modo Tailscale, o dispositivo precisa estar na tailnet; no modo LAN / VPN, abra diretamente).

> **Permissões Tailscale / firewalls restritivos:** a interface web usa `tcp:7443`, enquanto a mídia WebRTC usa UDP efêmero ponto a ponto (`udp:*`). Libere ambos do cliente para o host para que o ICE não fique preso em `checking`.

<br />

## CLI e agentes de IA

macOS, Windows e Omarchy incluem a CLI `drv` com saída em texto simples para pessoas e agentes de IA (veja [SKILL.md](../../SKILL.md)):

```sh
drv start                                           # Inicia o host em silêncio e imprime a URL (Omarchy: drv up)
drv status                                          # URL, telas, permissões, sessões e dispositivos online
drv wake <peer|mac>                                 # Acorda um dispositivo suspenso via LAN ou relay da tailnet (macOS / Windows)
drv display add --width 1920 --height 1080 --hidpi  # Cria tela virtual 2x HiDPI (macOS)
drv stop                                            # Para o host (Omarchy: systemctl --user stop drv-host.service)
```

<details>
<summary><b>Compilar do código-fonte e desenvolvimento</b></summary>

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

Veja **[docs/DEVELOPMENT.md](../DEVELOPMENT.md)** para notarização Apple (`mise run release`), benchmarks e testes E2E.

</details>

[AGPL-3.0](../../LICENSE) · [GitHub](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer)
