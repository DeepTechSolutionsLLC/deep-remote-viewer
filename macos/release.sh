#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

fail() {
    echo "Error: $*" >&2
    exit 1
}

if [[ -z "${NOTARY_PROFILE:-}" ]]; then
    fail "NOTARY_PROFILE is required for official macOS releases. Store credentials with 'xcrun notarytool store-credentials <profile> --apple-id <email> --team-id <TEAM_ID> --password <app-specific-password>' and pass NOTARY_PROFILE=<profile>."
fi

export APPLE_TEAM_ID=${APPLE_TEAM_ID:-SSA24RBZUK}
[[ "$APPLE_TEAM_ID" == SSA24RBZUK ]] || fail "Expected DeepTech team SSA24RBZUK"
export CONFIGURATION=release
identities=$(security find-identity -v -p codesigning 2>&1) || fail "failed to query codesigning identities from keychain"

if [[ -z "${SIGN_IDENTITY:-}" ]]; then
    SIGN_IDENTITY=$(awk -F'"' '$2 ~ /^Developer ID Application: .*\(SSA24RBZUK\)$/ {print $2}' <<<"$identities")
fi

[[ -n "${SIGN_IDENTITY:-}" ]] || fail "no matching 'Developer ID Application' certificate found in keychain${APPLE_TEAM_ID:+ for team ${APPLE_TEAM_ID}}"
[[ "$SIGN_IDENTITY" != *$'\n'* ]] || fail "Ambiguous release certificate"
[[ "$SIGN_IDENTITY" == "Developer ID Application:"* ]] || fail "SIGN_IDENTITY must be a 'Developer ID Application:' identity (got: ${SIGN_IDENTITY})"
if [[ -n "${APPLE_TEAM_ID:-}" && "$SIGN_IDENTITY" != *"(${APPLE_TEAM_ID})" ]]; then
    fail "SIGN_IDENTITY '${SIGN_IDENTITY}' does not match APPLE_TEAM_ID '${APPLE_TEAM_ID}'"
fi
grep -Fq -- "\"${SIGN_IDENTITY}\"" <<<"$identities" || fail "SIGN_IDENTITY '${SIGN_IDENTITY}' was not found in valid codesigning identities"

[[ $(grep -Fc -- "\"${SIGN_IDENTITY}\"" <<<"$identities") == 1 ]] || fail "Ambiguous release certificate"
export SIGN_IDENTITY
export HARDENED_RUNTIME=1

arch=${ARCH:-$(uname -m)}
version=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Packaging/Info.plist)
build=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" Packaging/Info.plist)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && "$build" =~ ^[1-9][0-9]*$ ]] || fail "Expected X.Y.Z and a positive build number"
[[ "$arch" == arm64 ]] || fail "Deep Remote Viewer releases require arm64"
command -v node >/dev/null || fail "Node.js is required for latest.json"
dist="$PWD/dist"
mkdir -p "$dist"

../tailrtc/scripts/build_mbedtls_min.sh
DRV_UI_TEST=0 ./build.sh --release
app="$PWD/.build/Deep Remote Viewer.app"
base="DeepRemoteViewer-${version}-${arch}"
zip_path="$dist/${base}.zip"
tar_xz_path="$dist/${base}.tar.xz"
dmg_path="$dist/${base}.dmg"
staging="$dist/.dmg-staging"

package_tar_xz() {
    rm -f "$tar_xz_path"
    if ! command -v xz >/dev/null 2>&1; then
        return 0
    fi
    COPYFILE_DISABLE=1 tar -C "$(dirname "$app")" -cf - "$(basename "$app")" \
        | xz -9e > "$tar_xz_path"
}

verify_codesign_metadata() {
    local target="$1"
    local require_runtime="$2"
    local meta
    meta=$(codesign -dv --verbose=2 "$target" 2>&1) || fail "codesign metadata inspection failed for $target"
    grep -q '^Authority=Developer ID Application:' <<<"$meta" || fail "$target is not signed with Developer ID Application"
    if grep -q '^Signature=adhoc$' <<<"$meta"; then
        fail "$target has an ad-hoc signature"
    fi
    grep -q '^Timestamp=' <<<"$meta" || fail "$target is missing a secure timestamp"
    if [[ "$require_runtime" == "1" ]]; then
        grep -Eq '^CodeDirectory .*flags=.*\(runtime\)' <<<"$meta" || fail "$target is missing hardened runtime"
    fi
    if [[ -n "${APPLE_TEAM_ID:-}" ]]; then
        grep -Fxq "TeamIdentifier=${APPLE_TEAM_ID}" <<<"$meta" || fail "$target TeamIdentifier does not match APPLE_TEAM_ID=${APPLE_TEAM_ID}"
    else
        grep -Eq '^TeamIdentifier=[A-Z0-9]{10}$' <<<"$meta" || fail "$target is missing a valid TeamIdentifier"
    fi
}

rm -f "$zip_path" "$tar_xz_path" "$dmg_path"
rm -rf "$staging"
mkdir -p "$staging"
cp -R "$app" "$staging/Deep Remote Viewer.app"
ln -s /Applications "$staging/Applications"

hdiutil create -volname "Deep Remote Viewer" -srcfolder "$staging" -fs HFS+ -fsargs "-c c=64,a=16,e=16" -layout NONE -ov -format ULMO "$dmg_path" >/dev/null
rm -rf "$staging"

codesign --force --sign "$SIGN_IDENTITY" --timestamp "$dmg_path"

echo "Submitting $dmg_path for Apple notarization (profile: $NOTARY_PROFILE)..."
xcrun notarytool submit "$dmg_path" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$dmg_path"
xcrun stapler staple "$app"

codesign --verify --deep --strict "$app"
verify_codesign_metadata "$app" 1
xcrun stapler validate "$app"
spctl -a -t exec -vvv "$app"

codesign --verify --strict "$dmg_path"
verify_codesign_metadata "$dmg_path" 0
xcrun stapler validate "$dmg_path"
spctl -a -t open --context context:primary-signature -vvv "$dmg_path"

ditto -c -k --norsrc --noextattr --keepParent "$app" "$zip_path"
package_tar_xz

tag="v${version}-build.${build}"
node ../scripts/generate-latest-json.mjs --macos-only --version "$version" --tag "$tag" \
    --artifacts-dir "$dist" --output "$dist/latest.json"
echo "Notarized and verified. Publish $tag with latest.json, the ZIP and the DMG:"
if [[ -f "$tar_xz_path" ]]; then
    ls -lh "$dmg_path" "$zip_path" "$tar_xz_path"
else
    ls -lh "$dmg_path" "$zip_path"
fi

bin_bytes=$(stat -f%z "$app/Contents/MacOS/DeepRemoteViewer")
web_bytes=$(find "$app/Contents/Resources/Web" -type f -exec stat -f%z {} + | awk '{s+=$1} END {print s+0}')
dmg_bytes=$(stat -f%z "$dmg_path")
xz_bytes=0
if [[ -f "$tar_xz_path" ]]; then
    xz_bytes=$(stat -f%z "$tar_xz_path")
fi
awk -v bin="$bin_bytes" -v web="$web_bytes" -v dmg="$dmg_bytes" -v xz="$xz_bytes" 'BEGIN {
    printf "Size ledger (macOS):\n"
    printf "  Binary:             %d B (%.1f KB)\n", bin, bin/1000
    printf "  Web assets:         %d B (%.1f KB)\n", web, web/1000
    printf "  Installer (.dmg):   %d B (%.1f KB)\n", dmg, dmg/1000
    if (xz > 0) printf "  Updater (.tar.xz):  %d B (%.1f KB)\n", xz, xz/1000
}'
