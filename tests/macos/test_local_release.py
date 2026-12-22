"""Exercise the local release path without a keychain, GitHub or a tap checkout."""

import base64
import json
import os
import plistlib
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
import local_release as local


class LocalReleaseTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.dist = self.root / "dist"
        self.dist.mkdir()
        self.enter_patch("local_release.DIST", self.dist)
        self.output = self.enter_patch("local_release.output")
        self.run = self.enter_patch("local_release.subprocess.run")
        self.api = self.enter_patch("local_release.api")
        self.head = "a" * 40
        self.tag = "v2.3.4-build.5"
        self.zip = self.dist / "DeepRemoteViewer-2.3.4-arm64.zip"
        self.zip.write_bytes(b"updater")
        self.zip.with_suffix(".dmg").write_bytes(b"installer")
        url = f"https://github.com/{local.REPO}/releases"
        (self.dist / "latest.json").write_text(json.dumps({
            "version": "2.3.4", "releaseUrl": f"{url}/tag/{self.tag}",
            "platforms": {"macos-arm64": {
                "version": "2.3.4", "sha256": local.sha(self.zip),
                "urls": [f"{url}/download/{self.tag}/{self.zip.name}"]
            }}
        }))

    def enter_patch(self, *args, **kwargs):
        mock = patch(*args, **kwargs)
        self.addCleanup(mock.stop)
        return mock.start()

    def test_draft(self):
        self.output.side_effect = [self.head, ""]
        self.api.return_value = []
        notes = "Release notes\nwith 'quotes' and $shell"
        local.draft("2.3.4", self.tag, self.head, notes)
        build, upload = self.run.call_args_list
        self.assertEqual(build.args[0], ["./macos/release.sh"])
        cmd = upload.args[0]
        self.assertEqual(cmd[:9], ["gh", "release", "create", self.tag, "--repo", local.REPO,
                                   "--target", self.head, "--draft"])
        self.assertIn(notes, cmd)
        self.assertEqual(json.loads((self.dist / "latest.json").read_text())["notes"], notes)
        self.assertIn(self.dist / "DeepRemoteViewer-arm64.dmg", cmd)
        self.assertIn(self.dist / "SHA256SUMS.txt", cmd)

    def test_existing_tag_or_wrong_commit_stops_before_build(self):
        self.output.side_effect = ["different", self.head, self.tag]
        self.api.return_value = []
        for _ in range(2):
            with self.assertRaises(ValueError):
                local.draft("2.3.4", self.tag, self.head, "")
        self.run.assert_not_called()

    def fixture(self):
        self.output.return_value = "42"
        files = local.release_files("2.3.4", self.tag, prepare=True)
        return dict(tag_name=self.tag, target_commitish=self.head, draft=True, prerelease=False,
                    html_url="draft", assets=[dict(name=p.name, state="uploaded",
                    digest="sha256:" + local.sha(p)) for p in files])

    def publish(self):
        local.publish("2.3.4", "5", self.tag, self.head)

    def test_mismatched_assets_or_release_fail_before_publication(self):
        draft = self.fixture()
        for bad in [dict(prerelease=True), dict(target_commitish="wrong"), dict(tag_name="wrong"),
                    dict(assets=draft["assets"][1:])]:
            self.api.return_value = {**draft, **bad}
            with self.assertRaises(ValueError):
                self.publish()
        self.api.return_value = draft
        self.zip.write_bytes(b"wrong bytes")
        with self.assertRaises(ValueError):
            self.publish()
        self.run.assert_not_called()
        self.assertTrue(all(len(call.args) == 1 for call in self.api.call_args_list))

    def test_bad_dmg_detaches_before_stopping(self):
        self.api.return_value = self.fixture()
        def mount(cmd, **kwargs):
            if cmd[:2] == ["hdiutil", "attach"]:
                info = cmd[-2] / "Deep Remote Viewer.app/Contents/Info.plist"
                info.parent.mkdir(parents=True)
                info.write_bytes(plistlib.dumps({"CFBundleShortVersionString": "2.3.4",
                                                "CFBundleVersion": "6"}))
        self.run.side_effect = mount
        with self.assertRaisesRegex(ValueError, "DMG"):
            self.publish()
        self.assertEqual(self.run.call_args.args[0][:2], ["hdiutil", "detach"])
        self.api.assert_called_once()

    def test_tap_failure_and_retry_never_republish(self):
        draft = self.fixture()
        live = dict(draft, draft=False, html_url="published")
        self.enter_patch("local_release.verify_dmg")
        self.enter_patch("local_release.prepare_cask", return_value={"content": "data"})
        self.api.side_effect = [draft, live, subprocess.CalledProcessError(1, "gh"),
                                live, {"commit": {"html_url": "tap"}}]
        with self.assertRaises(subprocess.CalledProcessError):
            self.publish()
        self.publish()
        writes = [call for call in self.api.call_args_list if len(call.args) > 1]
        self.assertEqual([call.args[1] for call in writes], ["PATCH", "PUT", "PUT"])
        self.assertEqual(writes[0].kwargs, {"draft": False, "make_latest": "true"})
        self.assertEqual(writes[-1].args[0], f"repos/{local.TAP}/contents/{local.CASK}")

    def test_existing_cask_is_checked_and_updated_conditionally(self):
        updater = self.root / "scripts/update_cask.rb"
        updater.parent.mkdir()
        updater.touch()
        self.api.side_effect = [[{"path": local.CASK, "sha": "old-sha"}],
                                {"content": base64.b64encode(b"old").decode()}]
        def update(cmd, cwd, **kwargs):
            self.assertEqual(cmd[:3], ["ruby", updater, "deep-remote-viewer"])
            self.assertEqual((cwd / local.CASK).read_bytes(), b"old")
            (cwd / local.CASK).write_bytes(b"new")
        self.run.side_effect = update
        with patch.dict(os.environ, HOMEBREW_TAP_DIR=str(self.root)):
            payload = local.prepare_cask(self.root, "2.3.4", "5", "sha", "url")
        self.assertEqual(payload["sha"], "old-sha")
        self.assertEqual(payload["branch"], "main")
        self.assertEqual(base64.b64decode(payload["content"]), b"new")
