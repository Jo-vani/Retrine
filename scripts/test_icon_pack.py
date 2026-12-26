import os
import plistlib
from pathlib import Path
import stat
import struct
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
import zipfile
import zlib

sys.path.insert(0, str(Path(__file__).resolve().parent))
from icon_pack import ROOT, install, install_prebuilt, select_icons


def make_png(width, height, rgb):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    row = b"\x00" + bytes(rgb) * width
    raw = row * height
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")


class IconPackTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.stage = self.root / "stage"
        self.stage.mkdir()
        self.one = make_png(256, 256, (55, 242, 0))
        self.two = make_png(256, 256, (250, 45, 72))
        self.three = make_png(256, 256, (58, 160, 255))
        (self.root / "BuiltIn.png").write_bytes(self.one)

    def choose(self, pack=None, primary=None):
        return select_icons(self.root, pack, primary, self.stage)

    def test_folder_and_skip(self):
        pack = self.root / "Custom"
        pack.mkdir()
        (pack / "New design.PNG").write_bytes(self.two)
        (self.root / "omit.txt").write_text("# skip this one\nBuiltIn.png\n")
        icons, replace = self.choose()
        self.assertFalse(replace)
        self.assertEqual(list(icons), ["Custom_New_design"])
        self.assertEqual(icons["Custom_New_design"].read_bytes(), self.two)
        self.assertEqual(self.choose(primary=pack / "New design.PNG")[0], {})

    def test_explicit_source_folder_and_zip(self):
        ext_dir = self.root / "external_pack"
        ext_dir.mkdir()
        (ext_dir / "Neon Wave.png").write_bytes(self.two)
        icons, replace = self.choose(pack=ext_dir)
        self.assertFalse(replace)
        self.assertEqual(list(icons), ["BuiltIn", "Custom_Neon_Wave"])

        ext_zip = self.root / "external_pack.zip"
        with zipfile.ZipFile(ext_zip, "w") as archive:
            archive.writestr("Pack/Solar Glow.png", self.three)
        icons, _ = self.choose(pack=ext_zip)
        self.assertEqual(list(icons), ["BuiltIn", "Custom_Solar_Glow"])

        with self.assertRaisesRegex(ValueError, "Missing icon pack"):
            self.choose(pack=self.root / "does_not_exist.zip")

    def test_archive_and_plist(self):
        (self.root / "omit.txt").write_text("*")
        with zipfile.ZipFile(self.root / "Custom.zip", "w") as archive:
            archive.writestr("A/A B.png", self.one)
            archive.writestr("B/A_B.png", self.two)
            archive.writestr("C/Duplicate.png", self.one)
            archive.writestr("__MACOSX/._x.png", b"ignored")
        icons, replace = self.choose()
        self.assertTrue(replace)
        self.assertEqual(list(icons), ["Custom_A_B", "Custom_A_B_2"])
        section = {"CFBundlePrimaryIcon": {"CFBundleIconName": "Default"}, "CFBundleAlternateIcons": {"old": {}}}
        path = self.root / "Info.plist"
        path.write_bytes(plistlib.dumps({"CFBundleIcons": section, "CFBundleIcons~ipad": section}))
        with patch("icon_pack.shutil.which", return_value="sips"), patch("icon_pack.subprocess.run") as scale:
            install(self.root, icons, replace)
            self.assertEqual(scale.call_count, 6)
        for result in plistlib.loads(path.read_bytes()).values():
            self.assertEqual(result["CFBundlePrimaryIcon"], section["CFBundlePrimaryIcon"])
            self.assertEqual(set(result["CFBundleAlternateIcons"]), set(icons))

    def test_rejects_unsafe_or_invalid_entries(self):
        for name, data in [("../unsafe.png", self.one), ("/abs/path.png", self.one), ("bad.png", b"oops"),
                           ("tall.png", make_png(256, 254, (1, 2, 3))), ("small.png", make_png(120, 120, (1, 2, 3)))]:
            with zipfile.ZipFile(self.root / "Custom.zip", "w") as archive:
                archive.writestr(name, data)
            with self.assertRaises(ValueError):
                self.choose()
        # Reject symlink members in zip archives.
        with zipfile.ZipFile(self.root / "Custom.zip", "w") as archive:
            info = zipfile.ZipInfo("link.png")
            info.external_attr = (stat.S_IFLNK | 0o777) << 16
            archive.writestr(info, "/etc/passwd")
        with self.assertRaisesRegex(ValueError, "Symlink"):
            self.choose()
        self.assertEqual(list(self.stage.iterdir()), [])

    def test_collections_preserve_ids_and_deduplicate(self):
        group = self.root / "Collections" / "Finishes"
        group.mkdir(parents=True)
        (group / "BuiltIn.png").write_bytes(self.two)
        (group / "Same.png").write_bytes(self.one)
        icons, _ = self.choose()
        self.assertEqual(list(icons), ["BuiltIn", "SGIcon_Finishes_BuiltIn"])
        self.assertEqual(icons["SGIcon_Finishes_BuiltIn"], group / "BuiltIn.png")
        (self.root / "omit.txt").write_text("SGIcon_Finishes_BuiltIn.png")
        self.assertEqual(list(self.choose()[0]), ["BuiltIn"])
        (self.root / "omit.txt").write_text("*")
        self.assertEqual(self.choose(), ({}, True))

    def test_collection_name_is_unambiguous(self):
        group = self.root / "Collections" / "Two_Parts"
        group.mkdir(parents=True)
        (group / "Blue.png").write_bytes(self.two)
        with self.assertRaisesRegex(ValueError, "collection"):
            self.choose()

    def test_saved_ids_share_one_icon_in_fresh_and_prebuilt_apps(self):
        alias, key = "Retrine_Cobalt", "SGIcon_Retrine_Cobalt"
        app = self.root / "App"
        app.mkdir()
        info = app / "Info.plist"
        (self.root / (alias + ".png")).write_bytes(self.two)
        icons, _ = self.choose()
        self.assertEqual(set(icons), {"BuiltIn", key})
        for prebuilt in (False, True):
            info.write_bytes(plistlib.dumps({"CFBundleIcons": {}, "CFBundleIcons~ipad": {}}))
            if prebuilt:
                for name in (key, alias):  # older kit with both encodings
                    for suffix in ("@2x.png", "@3x.png", "@2x~ipad.png"):
                        (self.stage / (name + suffix)).write_bytes(self.one)
                install_prebuilt(app, self.stage)
                self.assertEqual(len(list(app.glob("*.png"))), 3)
                self.assertTrue((app / (key + "@3x.png")).is_file())
            else:
                with patch("icon_pack.render") as scale:
                    install(app, icons, False)
                    scale.assert_called_once_with(app, icons)
            for section in plistlib.loads(info.read_bytes()).values():
                alternates = section["CFBundleAlternateIcons"]
                self.assertEqual(alternates[alias], alternates[key])
                self.assertEqual(alternates[key], {"CFBundleIconFiles": [key]})
        install_prebuilt(app, self.stage, alias)
        for section in plistlib.loads(info.read_bytes()).values():
            self.assertEqual(section["CFBundlePrimaryIcon"], {"CFBundleIconFiles": [key]})
            self.assertNotIn("CFBundleAlternateIcons", section)

    def test_unknown_exclusion(self):
        (self.root / "omit.txt").write_text("BultIn.png")
        with self.assertRaises(ValueError):
            self.choose()

    def test_prebuilt_collections(self):
        app = self.root / "App"
        app.mkdir()
        old = {"CFBundleAlternateIcons": {"Existing": {}}}
        original = plistlib.dumps({"CFBundleIcons": old, "CFBundleIcons~ipad": old}, fmt=plistlib.FMT_BINARY)
        name = "SGIcon_Light_Blue"
        for suffix in ("@2x.png", "@3x.png", "@2x~ipad.png"):
            (self.stage / (name + suffix)).write_bytes(self.one)
        for replace in (False, True):
            if replace:
                (self.stage / ".replace").touch()
            (app / "Info.plist").write_bytes(original)
            install_prebuilt(app, self.stage)
            data = (app / "Info.plist").read_bytes()
            self.assertTrue(data.startswith(b"bplist00"))
            for details in plistlib.loads(data).values():
                self.assertEqual(set(details["CFBundleAlternateIcons"]), {name} if replace else {name, "Existing"})
            self.assertEqual((app / (name + "@2x~ipad.png")).read_bytes(), self.one)

    def test_prebuilt_incomplete(self):
        (self.stage / "Missing@2x.png").write_bytes(self.one)
        with self.assertRaises(FileNotFoundError):
            install_prebuilt(self.root, self.stage)

    def test_release_home_icon(self):
        app = self.root / "App"
        app.mkdir()
        path = app / "Info.plist"
        old = {"CFBundleIdentifier": "app.retrine.player", "CFBundleIconName": "AppIcon",
               "CFBundleIconFiles": ["AppIcon"], "CFBundleIcons": {
                   "CFBundlePrimaryIcon": {"CFBundleIconName": "AppIcon"},
                   "CFBundleAlternateIcons": {"Retrine": {}, "Existing": {}}}}
        (self.root / "BuiltIn.png").rename(self.root / "Retrine_Ember.png")
        (self.root / "Retrine.png").write_bytes(self.two)
        logo = Path("Collections/Spotify/Spotify.png")
        (self.root / logo).parent.mkdir(parents=True)
        (self.root / logo).write_bytes(self.three)
        icons, _ = self.choose()
        for name, source in icons.items():
            for suffix in ("@2x.png", "@3x.png", "@2x~ipad.png"):
                (self.stage / (name + suffix)).write_bytes(source.read_bytes())
        for prebuilt in (False, True):
            path.write_bytes(plistlib.dumps(old, fmt=plistlib.FMT_BINARY))
            if prebuilt:
                install_prebuilt(app, self.stage, "Retrine")
            else:
                with patch("icon_pack.render") as scale:
                    install(app, icons, False, "Retrine")
                    scale.assert_called_once_with(app, icons)
            info = plistlib.loads(path.read_bytes())
            self.assertEqual(info["CFBundleIdentifier"], "app.retrine.player")
            self.assertNotIn("CFBundleIconName", info)
            self.assertNotIn("CFBundleIconFiles", info)
            for key in ("CFBundleIcons", "CFBundleIcons~ipad"):
                self.assertEqual(info[key]["CFBundlePrimaryIcon"], {"CFBundleIconFiles": ["SGIcon_Retrine_Original"]})
                self.assertNotIn("SGIcon_Retrine_Original", info[key]["CFBundleAlternateIcons"])
                self.assertNotIn("Retrine", info[key]["CFBundleAlternateIcons"])
                self.assertIn("SGIcon_Retrine_Ember", info[key]["CFBundleAlternateIcons"])
                self.assertEqual(info[key]["CFBundleAlternateIcons"]["SGIcon_Spotify_Spotify"],
                                 {"CFBundleIconFiles": ["SGIcon_Spotify_Spotify"]})
            self.assertIn("Existing", info["CFBundleIcons"]["CFBundleAlternateIcons"])

    def test_primary_outside_custom_gallery(self):
        path = self.root / "Info.plist"
        path.write_bytes(plistlib.dumps({}))
        with patch("icon_pack.render") as scale:
            install(self.root, {}, True, "Retrine")
            scale.assert_called_with(self.root, {"Retrine": ROOT / "Retrine.png"})
        info = plistlib.loads(path.read_bytes())
        self.assertNotIn("CFBundleAlternateIcons", info["CFBundleIcons"])
        with self.assertRaisesRegex(ValueError, "Missing Home Screen icon"):
            install(self.root, {}, True, "../Bad")

    def test_cli_rejects_prebuilt_with_pack(self):
        script = Path(__file__).resolve().with_name("icon_pack.py")
        app = self.root / "App"
        app.mkdir()
        prebuilt = self.root / "Prebuilt"
        prebuilt.mkdir()
        pack = self.root / "Pack"
        pack.mkdir()
        env = {k: v for k, v in os.environ.items() if k not in ("ICON_PACK", "RETRINE_ICON_PACK")}
        res = subprocess.run(
            [sys.executable, "-B", str(script), "--app", str(app), "--prebuilt", str(prebuilt), "--pack", str(pack)],
            capture_output=True, text=True, env=env,
        )
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("--pack", res.stderr)

    def test_cli_installs_custom_zip_pack(self):
        script = Path(__file__).resolve().with_name("icon_pack.py")
        app = self.root / "App"
        app.mkdir()
        info = app / "Info.plist"
        info.write_bytes(plistlib.dumps({"CFBundleIcons": {}, "CFBundleIcons~ipad": {}}))
        pack_zip = self.root / "custom_pack.zip"
        with zipfile.ZipFile(pack_zip, "w") as archive:
            archive.writestr("CustomPack/Solar Burst.png", self.three)
        env = {k: v for k, v in os.environ.items() if k not in ("ICON_PACK", "RETRINE_ICON_PACK")}
        res = subprocess.run(
            [sys.executable, "-B", str(script), "--app", str(app), "--pack", str(pack_zip)],
            capture_output=True, text=True, env=env,
        )
        self.assertEqual(res.returncode, 0, res.stderr)
        data = plistlib.loads(info.read_bytes())
        self.assertIn("Custom_Solar_Burst", data["CFBundleIcons"]["CFBundleAlternateIcons"])
        self.assertTrue((app / "Custom_Solar_Burst@3x.png").is_file())
