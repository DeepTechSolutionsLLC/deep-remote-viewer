#!/usr/bin/env python3
"""Run both signed macOS hosts on loopback with isolated settings, without Tailscale or login registration."""

from contextlib import ExitStack
from pathlib import Path
import json
import os
import plistlib
import socket
import subprocess
import tempfile
import time
import urllib.request


BUILD = Path(__file__).resolve().parents[2] / "macos/.build"
CHANNELS = [
    ("Deep Remote Viewer", "solutions.deeptech.remoteviewer", 17581, 7444),
    ("Deep Remote Viewer Dev", "solutions.deeptech.remoteviewer.dev", 17582, 7446),
]
http = urllib.request.build_opener(urllib.request.ProxyHandler({}))


def get_status(port):
    with http.open(f"http://127.0.0.1:{port}/api/status", timeout=3) as response:
        return json.load(response)


def check_bundle(name, bundle_id, port):
    app = BUILD / f"{name}.app"
    contents = app / "Contents"
    binary = contents / "MacOS/DeepRemoteViewer"
    info = plistlib.loads((contents / "Info.plist").read_bytes())
    if not info.get("DRVUITestHost"):
        raise SystemExit(f"Build {name} with UI tests enabled before running this test")
    signature = f'anchor apple generic and identifier "{bundle_id}" and certificate leaf[subject.OU] = "SSA24RBZUK"'
    subprocess.run(["codesign", "--verify", "--strict", "--deep", "-R=" + signature, app], check=True)
    assert info["CFBundleDisplayName"] == info["CFBundleName"] == name
    daemon = f"{bundle_id}.daemon"
    plists = list((contents / "Library/LaunchDaemons").glob("*.plist"))
    assert [p.name for p in plists] == [f"{daemon}.plist"]
    assert plistlib.loads(plists[0].read_bytes())["Label"] == daemon
    if subprocess.check_output(["lsappinfo", "find", f"bundleID={bundle_id}"]).strip():
        raise SystemExit(f"Quit {name} before testing")
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", port))
    return binary


def stop(child):
    if child.poll() is None:
        child.terminate()
        try:
            child.wait(timeout=4)
        except subprocess.TimeoutExpired:
            child.kill()
            child.wait()


def main():
    binaries = [check_bundle(name, bundle, port) for name, bundle, port, _ in CHANNELS]
    cli = BUILD / "bin/drv-dev"
    assert cli.samefile(binaries[1])
    with tempfile.TemporaryDirectory(prefix="drv-dual-") as tmp, ExitStack() as cleanup:
        children = []
        for exe, (_, bundle, _, _) in zip(binaries, CHANNELS):
            env = dict(os.environ, DRV_SETTINGS_PATH=f"{tmp}/{bundle}.json")
            child = subprocess.Popen([exe, "--headless", "--ui-host"], env=env)
            cleanup.callback(stop, child)
            children.append(child)
        names = []
        for child, (name, _, port, direct) in zip(children, CHANNELS):
            deadline = time.monotonic() + 15
            while True:
                if child.poll() is not None:
                    raise RuntimeError(f"{name} exited before serving")
                try:
                    status = get_status(port)
                    break
                except OSError:
                    if time.monotonic() > deadline:
                        raise
                    time.sleep(0.1)
            assert status["direct"]["port"] == direct and not status["direct"]["enabled"]
            assert status["localSettings"] is True
            names.append(status["name"])
            print(f"{name} responded on {port}, LAN default {direct}")
        assert all(p.poll() is None for p in children)
        update = subprocess.run([cli, "update"], capture_output=True, text=True, timeout=5)
        assert update.returncode != 0 and "disabled" in update.stderr
        assert names[1] == names[0] + " (Dev)"
        for exe, device in zip([binaries[0], cli], names):
            result = subprocess.run([exe, "status"], capture_output=True, text=True, timeout=20)
            assert result.stdout.splitlines()[0].strip() == f"Device:   {device}", "CLI connected to the wrong app"
        subprocess.run([cli, "stop"], check=True, timeout=5)
        children[1].wait(timeout=8)
        assert children[0].poll() is None and get_status(17581)["direct"]["port"] == 7444
        print("PASS: both hosts and CLIs isolated, production survived drv-dev stop")


if __name__ == "__main__":
    main()
