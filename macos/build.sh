#!/bin/bash
set -eu
cd "$(dirname "$0")"

configuration=${CONFIGURATION:-release}
ui_test=${DRV_UI_TEST:-0}
for arg in "$@"; do
    case "$arg" in
        --release) configuration=release ;;
        --debug) configuration=debug ;;
        --ui-test) ui_test=1 ;;
        *)
            echo "Unknown argument: $arg" >&2
            exit 2
            ;;
    esac
done
# A development certificate's display name contains a user ID, not the team.
# Match its public certificate fingerprint to a valid Keychain identity.
team=SSA24RBZUK
[[ "${APPLE_TEAM_ID:-$team}" == "$team" ]] || { echo "Expected DeepTech team $team" >&2; exit 1; }
# UI-test bundles exercise both identities locally and must never be distributed.
if [[ "$configuration" == debug || ( "$configuration" == release && "$ui_test" == 1 ) ]]; then
    kind="Apple Development:"
elif [[ "$configuration" == release ]]; then
    kind="Developer ID Application:"
else
    echo "Unknown configuration: $configuration" >&2
    exit 1
fi
identities=$(security find-identity -v -p codesigning)
identity=""
pem=""
while IFS= read -r line; do
    pem+="$line"$'\n'
    [[ "$line" == "-----END CERTIFICATE-----" ]] || continue
    info=$(openssl x509 -noout -subject -nameopt sep_multiline -fingerprint -sha1 <<< "$pem")
    pem=""
    grep -Eq "^[[:space:]]*OU=$team$" <<< "$info" || continue
    hash=$(awk -F= 'tolower($1) ~ /fingerprint/ {gsub(/:/,"",$2); print toupper($2)}' <<< "$info")
    name=$(awk -F'"' -v hash="$hash" 'index($1, " " hash " ") {print $2}' <<< "$identities")
    [[ "$name" == "$kind"* ]] || continue
    [[ -z "${SIGN_IDENTITY:-}" || "$SIGN_IDENTITY" == "$hash" || "$SIGN_IDENTITY" == "$name" ]] || continue
    if [[ -n "$identity" && "$identity" != "$hash" ]]; then
        echo "Ambiguous DeepTech identity. Set SIGN_IDENTITY to a certificate fingerprint." >&2
        exit 1
    fi
    identity=$hash
done < <(security find-certificate -a -c "$kind" -p)
[[ -n "$identity" ]] || { echo "No matching $kind identity for team $team" >&2; exit 1; }

sdk_version=$(xcrun --sdk macosx --show-sdk-version)
arch=${ARCH:-$(uname -m)}
build_flags=(
  -Xlinker -platform_version -Xlinker macos -Xlinker 13.0 -Xlinker "$sdk_version"
)
if [[ "$configuration" == debug ]]; then
    build_flags+=(-Xswiftc -DDRV_DEV)
fi
if [[ "$configuration" == "release" ]]; then
    export TAILRTC_DTLS_SERVER_ONLY=1
    build_flags+=(-Xswiftc -DDRV_RELEASE_APP -Xswiftc -Osize -Xswiftc -whole-module-optimization -Xswiftc -Xfrontend -Xswiftc -enable-single-module-llvm-emission -Xswiftc -Xfrontend -Xswiftc -disable-reflection-metadata -Xswiftc -Xfrontend -Xswiftc -disable-async-frame-push-pop-metadata -Xswiftc -enforce-exclusivity=unchecked -Xcc -Oz -Xcc -flto=thin -Xcc -ffunction-sections -Xcc -fdata-sections -Xcc -fno-unwind-tables -Xcc -fno-asynchronous-unwind-tables -Xlinker -dead_strip -Xlinker -dead_strip_dylibs -Xlinker -no_exported_symbols -Xlinker -no_function_starts -Xlinker -no_compact_unwind -Xlinker -merge_zero_fill_sections)
    if [[ "$ui_test" == "1" ]]; then
        build_flags+=(-Xswiftc -DDRV_UI_TEST)
    fi
    swift_frontend_help="$(swiftc -frontend -help-hidden 2>/dev/null || true)"
    for flag in \
        -internalize-at-link \
        -disable-concrete-type-metadata-mangled-name-accessors \
        -disable-reflection-names \
        -disable-generic-metadata-prespecialization \
        -experimental-hermetic-seal-at-link \
        -disable-preallocated-instantiation-caches \
        -disable-cond-fail-message-annotation \
        -mergeable-traps \
        -disable-async-frame-pointer-all; do
        if grep -Eq -- "(^|[[:space:]])${flag}([[:space:]]|$)" <<< "$swift_frontend_help"; then
            build_flags+=(-Xswiftc -Xfrontend -Xswiftc "$flag")
        fi
    done
    if grep -Eq -- '(^|[[:space:]])-sil-inline-caller-benefit-reduction-factor([[:space:]]|$)' <<< "$swift_frontend_help"; then
        build_flags+=(-Xswiftc -Xfrontend -Xswiftc -sil-inline-caller-benefit-reduction-factor -Xswiftc -Xfrontend -Xswiftc 4)
    fi
    swift_llvm_help="$(swiftc -frontend -Xllvm -help-hidden -parse-stdlib -c - </dev/null 2>&1 || true)"
    if grep -Eq -- '(^|[[:space:]])-{1,2}enable-machine-outliner=' <<< "$swift_llvm_help"; then
        build_flags+=(-Xswiftc -Xllvm -Xswiftc -enable-machine-outliner=never)
    fi
    ld_probe_dir=$(mktemp -d)
    if printf 'int main(void){return 0;}\n' > "$ld_probe_dir/p.c" \
        && xcrun clang -arch "$arch" -flto=thin -c "$ld_probe_dir/p.c" -o "$ld_probe_dir/p.o" 2>/dev/null; then
        if xcrun clang -arch "$arch" -mllvm -enable-machine-outliner=never -c "$ld_probe_dir/p.c" -o "$ld_probe_dir/p_c.o" 2>/dev/null; then
            build_flags+=(-Xcc -mllvm -Xcc -enable-machine-outliner=never)
        fi
        for ld_flag in -objc_relative_method_lists -no_eh_labels; do
            if xcrun clang -arch "$arch" -flto=thin -Wl,"$ld_flag" "$ld_probe_dir/p.o" -o "$ld_probe_dir/p" 2>/dev/null; then
                build_flags+=(-Xlinker "$ld_flag")
            fi
        done
        for mllvm_flag in -enable-machine-outliner=never -inline-threshold=5; do
            if xcrun clang -arch "$arch" -flto=thin -Wl,-mllvm,"$mllvm_flag" "$ld_probe_dir/p.o" -o "$ld_probe_dir/p" 2>/dev/null; then
                build_flags+=(-Xlinker -mllvm -Xlinker "$mllvm_flag")
            fi
        done
    fi
    rm -rf "$ld_probe_dir"
fi
swift build -c "$configuration" --arch "$arch" --product DeepRemoteViewer "${build_flags[@]}"
products=$(swift build -c "$configuration" --arch "$arch" --show-bin-path)
name="Deep Remote Viewer"
bundle_id="solutions.deeptech.remoteviewer"
if [[ "$configuration" == debug ]]; then
    name+=" Dev"
    bundle_id+=".dev"
fi
app="$PWD/.build/$name.app"

# Start this channel with a clean bundle, including any interrupted signing output.
rm -rf "$app"
mkdir -p "$app/Contents/"{MacOS,Resources,Library/LaunchDaemons}
cp Packaging/Info.plist "$app/Contents/Info.plist"
if [[ "$configuration" == debug || "$ui_test" == 1 ]]; then
    plutil -insert DRVUITestHost -bool YES "$app/Contents/Info.plist"
fi
cp Packaging/DeepRemoteViewer.icns "$app/Contents/Resources/"
daemon="$app/Contents/Library/LaunchDaemons/$bundle_id.daemon.plist"
cp Packaging/solutions.deeptech.remoteviewer.daemon.plist "$daemon"
cp "$products/DeepRemoteViewer" "$app/Contents/MacOS/"
rsync -a --delete ../web/ "$app/Contents/Resources/Web/"

if [[ "$configuration" == "release" ]]; then
    # Served dynamically (180x180 PNG cached from DeepRemoteViewer.icns) by Server.swift.
    rm -f "$app/Contents/Resources/Web/icon-180.png"
    python3 ../scripts/minify-web.py "$app/Contents/Resources/Web"
    strip -N "$app/Contents/MacOS/DeepRemoteViewer"
else
    info="$app/Contents/Info.plist"
    plutil -replace CFBundleIdentifier -string "$bundle_id" "$info"
    plutil -replace CFBundleName -string "$name" "$info"
    plutil -replace CFBundleDisplayName -string "$name" "$info"
    plutil -replace Label -string "$bundle_id.daemon" "$daemon"
    icon_dir=$(mktemp -d)
    trap 'rm -rf "$icon_dir"' EXIT
    iconutil -c iconset Packaging/DeepRemoteViewer.icns -o "$icon_dir/Dev.iconset"
    swift Packaging/DevIcon.swift "$icon_dir/Dev.iconset"
    iconutil -c icns "$icon_dir/Dev.iconset" -o "$app/Contents/Resources/DeepRemoteViewer.icns"
    # Brand only the bundled viewer. Shared web sources also ship on Windows and Linux.
    sed -i '' 's/Deep Remote Viewer/Deep Remote Viewer Dev/g' "$app/Contents/Resources/Web/"{index.html,app.js}
fi

sign_flags=(--force --sign "$identity")
if [[ "${HARDENED_RUNTIME:-0}" == "1" ]]; then
    sign_flags+=(--options runtime --timestamp)
elif [[ "$configuration" == release ]]; then
    sign_flags+=(--options runtime --timestamp=none)
else
    sign_flags+=(--timestamp=none)
fi
codesign "${sign_flags[@]}" "$app"
codesign --verify --deep --strict -R="anchor apple generic and identifier \"$bundle_id\" and certificate leaf[subject.OU] = \"$team\"" "$app"
if [[ "$configuration" == debug ]]; then
    mkdir -p "$PWD/.build/bin"
    ln -sfn "../$name.app/Contents/MacOS/DeepRemoteViewer" "$PWD/.build/bin/drv-dev"
fi
# Finder tracks the bundle's modification time when refreshing its icon.
touch "$app"
printf '%s\n' "$app"
