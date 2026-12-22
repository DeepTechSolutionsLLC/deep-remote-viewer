"""Deep Remote Viewer draft and tap publication. Invoke through mise from the repo root."""

import argparse
import base64
import hashlib
import json
import os
import plistlib
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

REPO = "DeepTechSolutionsLLC/deep-remote-viewer"
TAP = "DeepTechSolutionsLLC/homebrew-tap"
CASK = "Casks/deep-remote-viewer.rb"
DIST = Path("macos/dist")
TEAM = "SSA24RBZUK"


def output(*args):
    return subprocess.check_output(args, text=True).strip()


def api(path, method="GET", **fields):
    cmd = ["gh", "api", path]
    if method == "GET":
        return json.loads(output(*cmd))
    return json.loads(subprocess.check_output(
        [*cmd, "--method", method, "--input", "-"], input=json.dumps(fields), text=True
    ))


def identity():
    info = plistlib.loads(Path("macos/Packaging/Info.plist").read_bytes())
    version = info["CFBundleShortVersionString"]
    build = info["CFBundleVersion"]
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version) or not re.fullmatch(r"[1-9][0-9]*", build):
        raise ValueError("Expected X.Y.Z and a positive build number in Info.plist")
    return version, build, f"v{version}-build.{build}"


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def artifacts(version, tag):
    base = f"DeepRemoteViewer-{version}-arm64"
    dmg = DIST / f"{base}.dmg"
    archive = DIST / f"{base}.zip"
    manifest = DIST / "latest.json"
    data = json.loads(manifest.read_text())
    url = f"https://github.com/{REPO}/releases"
    expected = {"version": version, "urls": [f"{url}/download/{tag}/{archive.name}"],
                "sha256": sha(archive)}
    if (data["version"] != version or data["releaseUrl"] != f"{url}/tag/{tag}"
            or data["platforms"] != {"macos-arm64": expected}):
        raise ValueError("latest.json does not match the release tag and ZIP")
    return dmg, archive, manifest


def release_files(version, tag, prepare=False):
    dmg, archive, manifest = artifacts(version, tag)
    files = [dmg, archive, manifest]
    tar = DIST / f"DeepRemoteViewer-{version}-arm64.tar.xz"
    if tar.exists():
        files.append(tar)
    for path in files.copy():
        if path == manifest:
            continue
        alias = DIST / path.name.replace(f"-{version}-", "-")
        if prepare:
            shutil.copyfile(path, alias)
        elif sha(alias) != sha(path):
            raise ValueError(f"Alias does not match {path.name}")
        files.append(alias)
    sums = "".join(f"{sha(p)}  {p.name}\n" for p in files)
    checksums = DIST / "SHA256SUMS.txt"
    if prepare:
        checksums.write_text(sums)
    elif checksums.read_text() != sums:
        raise ValueError("Local release checksums have changed")
    return [*files, checksums]


def draft(version, tag, head, notes):
    if output("gh", "api", f"repos/{REPO}/commits/main", "--jq", ".sha") != head:
        raise ValueError("Build the commit on the remote main branch")
    tags = output("gh", "api", f"repos/{REPO}/releases", "--paginate", "--jq", ".[].tag_name")
    refs = api(f"repos/{REPO}/git/matching-refs/tags/{tag}")
    if tag in tags.splitlines() or any(ref["ref"] == f"refs/tags/{tag}" for ref in refs):
        raise ValueError(f"Release or tag already exists for {tag}")
    env = os.environ.copy()
    env.setdefault("NOTARY_PROFILE", "deep-remote-viewer")
    subprocess.run(["./macos/release.sh"], env=env, check=True)
    if notes:
        manifest = DIST / "latest.json"
        data = json.loads(manifest.read_text())
        data["notes"] = notes
        manifest.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")

    files = release_files(version, tag, prepare=True)
    title = f"Deep Remote Viewer {tag}"
    subprocess.run(["gh", "release", "create", tag, "--repo", REPO, "--target", head,
                    "--draft", "--title", title, "--notes", notes or title,
                    *files], check=True)


def verify_dmg(dmg, version, build, tmp):
    team = f'anchor apple generic and certificate leaf[subject.OU] = "{TEAM}"'
    subprocess.run(["codesign", "--verify", "--strict", "-R=" + team, dmg], check=True)
    subprocess.run(["spctl", "-a", "-t", "open", "--context", "context:primary-signature", dmg], check=True)
    mount = tmp / "mount"
    subprocess.run(["hdiutil", "attach", "-readonly", "-nobrowse", "-mountpoint", mount, dmg], check=True)
    try:
        app = mount / "Deep Remote Viewer.app"
        requirement = team + ' and identifier "solutions.deeptech.remoteviewer"'
        subprocess.run(["codesign", "--verify", "--deep", "--strict", "-R=" + requirement, app], check=True)
        subprocess.run(["spctl", "-a", "-t", "exec", app], check=True)
        info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
        if (info["CFBundleShortVersionString"], info["CFBundleVersion"]) != (version, build):
            raise ValueError("DMG version or build does not match Info.plist")
    finally:
        subprocess.run(["hdiutil", "detach", mount], check=True)


def prepare_cask(tmp, version, build, digest, url):
    # Generate against the current remote cask without touching the tap checkout.
    updater = Path(os.environ.get("HOMEBREW_TAP_DIR", "../homebrew-tap")).resolve() / "scripts/update_cask.rb"
    if not updater.is_file():
        raise ValueError("Set HOMEBREW_TAP_DIR to the DeepTech homebrew-tap checkout")
    entries = api(f"repos/{TAP}/contents/Casks?ref=main")
    current = next((entry for entry in entries if entry["path"] == CASK), None)
    path = tmp / CASK
    path.parent.mkdir()
    payload = {"message": f"Update deep-remote-viewer to {version},{build}", "branch": "main"}
    previous = None
    if current:
        payload["sha"] = current["sha"]
        blob = api(f"repos/{TAP}/git/blobs/{current['sha']}")
        previous = base64.b64decode(blob["content"])
        path.write_bytes(previous)
    subprocess.run(["ruby", updater, "deep-remote-viewer", version, build, digest, url],
                   cwd=tmp, check=True)
    content = path.read_bytes()
    if content == previous:
        return None
    payload["content"] = base64.b64encode(content).decode()
    return payload


def publish(version, build, tag, head):
    release_id = output("gh", "release", "view", tag, "--repo", REPO, "--json", "databaseId",
                        "--jq", ".databaseId")
    endpoint = f"repos/{REPO}/releases/{release_id}"
    release = api(endpoint)
    if release["tag_name"] != tag or release["prerelease"] or release["target_commitish"] != head:
        raise ValueError("Expected a stable release targeting this exact commit")
    files = release_files(version, tag)
    dmg = files[0]
    digests = {a["name"]: a["digest"] for a in release["assets"] if a["state"] == "uploaded"}
    for path in files:
        if digests.get(path.name) != "sha256:" + sha(path):
            raise ValueError(f"GitHub asset missing or different from local {path.name}")
    url = f"https://github.com/{REPO}/releases/download/{tag}/{dmg.name}"
    with tempfile.TemporaryDirectory() as directory:
        tmp = Path(directory)
        verify_dmg(dmg, version, build, tmp)
        payload = prepare_cask(tmp, version, build, sha(dmg), url)

    # A retry after a failed tap update must never republish or replace artifacts.
    if release["draft"]:
        release = api(endpoint, "PATCH", draft=False, make_latest="true")
    if release["draft"] or release["prerelease"] or release["tag_name"] != tag:
        raise ValueError("GitHub did not return a published stable release")
    print(release["html_url"])
    if payload:
        result = api(f"repos/{TAP}/contents/{CASK}", "PUT", **payload)
        print(result["commit"]["html_url"])
    else:
        print("The Homebrew cask is already current.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("release").add_argument("--notes", default="")
    commands.add_parser("publish")
    args = parser.parse_args()
    version, build, tag = identity()
    if output("git", "status", "--porcelain"):
        raise ValueError("Use a clean checkout so the tag matches the build")
    head = output("git", "rev-parse", "HEAD")
    if args.command == "release":
        draft(version, tag, head, args.notes)
    else:
        publish(version, build, tag, head)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, OSError, subprocess.CalledProcessError) as error:
        raise SystemExit(f"Release stopped: {error}") from error
