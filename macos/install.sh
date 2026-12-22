#!/bin/bash
set -eu
cd "$(dirname "$0")"
DRV_UI_TEST=0 ./build.sh --release
app="$HOME/Applications/Deep Remote Viewer.app"
mkdir -p "$HOME/Applications"
if [[ -e "$app" ]] && [[ "$(defaults read "$app/Contents/Info" CFBundleIdentifier)" != solutions.deeptech.remoteviewer ]]; then
    echo "Another app occupies $app." >&2
    exit 1
fi
rsync -a --delete ".build/Deep Remote Viewer.app/" "$app/"
codesign --verify --deep --strict "$app"

cli_target="$app/Contents/MacOS/DeepRemoteViewer"
if [[ -d /opt/homebrew/bin && -w /opt/homebrew/bin ]]; then
    ln -sf "$cli_target" /opt/homebrew/bin/drv
    printf 'Installed %s (CLI: /opt/homebrew/bin/drv)\n' "$app"
else
    mkdir -p "$HOME/.local/bin"
    ln -sf "$cli_target" "$HOME/.local/bin/drv"
    printf 'Installed %s (CLI: %s/.local/bin/drv)\n' "$app" "$HOME"
fi
