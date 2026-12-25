import importlib.util
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch


spec = importlib.util.spec_from_file_location("localize", Path(__file__).with_name("patch-infoplist-ko.py"))
localize = importlib.util.module_from_spec(spec)
spec.loader.exec_module(localize)


class PermissionStringsTests(unittest.TestCase):
    TABLE = r'''/* first */
        "이름" = "Test\n\"\\\UAC00\UD83D\UDE80"; // comment
        'url' /* unused */ = "https://example.org/*literal*/";
        bare;
    '''

    def fallback(self, raw):
        with patch.dict("os.environ", PATH=""):
            return localize.load_strings(raw)

    def test_comments_escapes_and_byte_order(self):
        for encoding in ("utf-8", "utf-8-sig", "utf-16-le", "utf-16-be"):
            with self.subTest(encoding=encoding):
                text = "\ufeff" + self.TABLE if encoding.startswith("utf-16") else self.TABLE
                self.assertEqual(self.fallback(text.encode(encoding)), {
                    "이름": 'Test\n"\\가🚀', "url": "https://example.org/*literal*/", "bare": "bare"})

    def test_fallback_preserves_plist_tables(self):
        for fmt in (plistlib.FMT_BINARY, plistlib.FMT_XML):
            with self.subTest(fmt=fmt):
                self.assertEqual(self.fallback(plistlib.dumps({"key": "값"}, fmt=fmt)), {"key": "값"})

    def test_czech_prompts_preserve_localized_network_description(self):
        with tempfile.TemporaryDirectory() as tmp:
            app = Path(tmp)
            (app / "Info.plist").write_bytes(plistlib.dumps({}))
            for locale in ("cs", "cs-CZ", "cs_CZ", "ko-KR", "kok"):
                (app / f"{locale}.lproj").mkdir()
            regional = app / "cs-CZ.lproj/InfoPlist.strings"
            regional.write_bytes(plistlib.dumps({"NSLocalNetworkUsageDescription": "Původní text"}))
            localize.patch(app, "Payload/Test.app/", app)
            for locale in ("cs", "cs-CZ", "cs_CZ", "ko-KR"):
                data = localize.load_strings((app / f"{locale}.lproj/InfoPlist.strings").read_bytes())
                self.assertIn("머리" if locale == "ko-KR" else "hlavy", data["NSMotionUsageDescription"])
                if locale == "cs-CZ":
                    self.assertEqual(data["NSLocalNetworkUsageDescription"], "Původní text")
                elif locale == "cs":
                    self.assertIn("reproduktory", data["NSLocalNetworkUsageDescription"])
            self.assertFalse((app / "kok.lproj/InfoPlist.strings").exists())

    def test_ukrainian_prompts_match_only_uk_language_code(self):
        with tempfile.TemporaryDirectory() as tmp:
            app = Path(tmp)
            (app / "Info.plist").write_bytes(plistlib.dumps({}))
            locales = ("uk", "uk-UA", "uk_UA")
            for locale in (*locales, "ukr"):
                (app / f"{locale}.lproj").mkdir()
            localize.patch(app, "Payload/Test.app/", app)
            for locale in locales:
                with self.subTest(locale=locale):
                    data = localize.load_strings((app / f"{locale}.lproj/InfoPlist.strings").read_bytes())
                    self.assertIn("рухи голови", data["NSMotionUsageDescription"])
                    self.assertIn("динаміків", data["NSLocalNetworkUsageDescription"])
            self.assertFalse((app / "ukr.lproj/InfoPlist.strings").exists())

    def test_polish_prompts_match_only_pl_language_code(self):
        with tempfile.TemporaryDirectory() as tmp:
            app = Path(tmp)
            (app / "Info.plist").write_bytes(plistlib.dumps({}))
            locales = ("pl", "pl-PL", "pl_PL")
            for locale in (*locales, "pls"):
                (app / f"{locale}.lproj").mkdir()
            localize.patch(app, "Payload/Test.app/", app)
            for locale in locales:
                with self.subTest(locale=locale):
                    data = localize.load_strings((app / f"{locale}.lproj/InfoPlist.strings").read_bytes())
                    self.assertIn("ruchy głowy", data["NSMotionUsageDescription"])
                    self.assertIn("głośników", data["NSLocalNetworkUsageDescription"])
            self.assertFalse((app / "pls.lproj/InfoPlist.strings").exists())

    def test_italian_prompts_match_only_it_language_code(self):
        with tempfile.TemporaryDirectory() as tmp:
            app = Path(tmp)
            (app / "Info.plist").write_bytes(plistlib.dumps({}))
            locales = ("it", "it-IT", "it_IT")
            for locale in (*locales, "ita"):
                (app / f"{locale}.lproj").mkdir()
            localize.patch(app, "Payload/Test.app/", app)
            for locale in locales:
                with self.subTest(locale=locale):
                    data = localize.load_strings((app / f"{locale}.lproj/InfoPlist.strings").read_bytes())
                    self.assertIn("movimenti della testa", data["NSMotionUsageDescription"])
                    self.assertIn("altoparlanti", data["NSLocalNetworkUsageDescription"])
            self.assertFalse((app / "ita.lproj/InfoPlist.strings").exists())

    def test_no_partial_table_for_malformed_tail(self):
        for tail in ('"open', "/* unfinished", 'x="y"', 'x="\\U00gg";', 'x=;', '}'):
            with self.subTest(tail=tail), self.assertRaises(ValueError):
                self.fallback(('a="first";' + tail).encode())

    @unittest.skipUnless(sys.platform == "darwin" and shutil.which("plutil"), "needs Apple plutil")
    def test_matches_apple_strings_reader(self):
        for raw in (self.TABLE.encode(), self.TABLE.encode("utf-16"), ("\ufeff" + self.TABLE).encode("utf-16-be")):
            converted = subprocess.run(["plutil", "-convert", "binary1", "-o", "-", "--", "-"],
                                       input=raw, capture_output=True, check=True)
            self.assertEqual(self.fallback(raw), plistlib.loads(converted.stdout))


if __name__ == "__main__":
    unittest.main()
