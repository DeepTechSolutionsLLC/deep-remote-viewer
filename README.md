<div align="center">
<img src="docs/assets/logo.png" width="88" alt="" />

# Deep Remote Viewer (DRV)

**Control your computer from a browser.**

[简体中文](docs/i18n/README.zh-CN.md) · [繁體中文](docs/i18n/README.zh-TW.md) · [日本語](docs/i18n/README.ja.md) · [한국어](docs/i18n/README.ko.md) · [Deutsch](docs/i18n/README.de.md) · [Français](docs/i18n/README.fr.md) · [Español](docs/i18n/README.es.md) · [Português](docs/i18n/README.pt.md)

</div>

Run Deep Remote Viewer on the computer you want to reach. Open its link on
another computer, tablet or phone to see the desktop, control the pointer
and keyboard, and move files between devices. The viewer runs in a browser.

## Connect to a desktop

1. Run the host on **macOS 13+ on Apple silicon**, **Windows 10 or 11 x64**,
   or **Omarchy on Arch Linux with Hyprland**. Use the
   [source build guide](docs/DEVELOPMENT.md) until a
   [release](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases)
   is available for your platform.
2. On a Mac, allow Screen Recording for video and Accessibility for input.
   Launch at Login and Remote Unlock are separate settings.
3. Choose **Tailscale** with HTTPS enabled on your tailnet, or **LAN / VPN**
   on a trusted private network. Keep direct access links private.
4. On the other device, scan the host's QR code or open the displayed URL
   in your browser. On a Mac you can also select a device and choose Connect.

The browser and host negotiate a WebRTC session. TailRTC carries video, audio
and data channels. The host serves the viewer and its language packs locally.
See [network setup and troubleshooting](SKILL.md) and the [security policy](SECURITY.md).

## Develop on macOS

With Xcode and a DeepTech development signing identity configured, quit any
running copy of **Deep Remote Viewer Dev**. Production can stay open. From the repository root run

```sh
mise run dev
```

This launches `macos/.build/Deep Remote Viewer Dev.app` directly. Use
`mise exec -- drv-dev status` for Dev and `drv status` for production. Run
`mise run test` separately. See [development and packaging](docs/DEVELOPMENT.md)
for requirements, Windows and Linux builds, GUI checks and release steps.

## Command line

When the CLI is installed, run `drv --help` for platform-specific options.

```sh
drv status
drv start
drv url
drv stop
```

The macOS Homebrew cask `deeptechsolutionsllc/tap/deep-remote-viewer`
will be created when the first signed release is published.

## Contributing

Include reproduction steps and test results with changes. Redact access
tokens, device names and private network details. Report security issues
privately as described in [SECURITY.md](SECURITY.md).

DeepTech maintains Deep Remote Viewer. Original desktop and engine work
by Lewis Orton and contributors. See the [AGPL-3.0 license](LICENSE),
[third-party notices](THIRD_PARTY_LICENSES.md) and [changelog](CHANGELOG.md).
