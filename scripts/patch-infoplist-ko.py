#!/usr/bin/env python3
"""Localize overlay permission prompts in Korean, Czech, Ukrainian, Polish and Italian InfoPlist.strings.

Usage: patch-infoplist-ko.py <ipa|app> <Payload/X.app/> [original-ipa]
Pass the original IPA after injection: the overlay may already have supplied
the otherwise absent local-network description in the output's Info.plist.
Adapted from SUB2-8687/vitrine (GPL-3).
"""
import json
from contextlib import ExitStack
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

# Language code: the motion prompt, the local-network prompt.
PROMPTS = {
    "ko": ("AirPods 제스처와 공간 음성은 회원님의 머리 움직임을 읽습니다. 고개를 두 번 끄덕여 노래에 좋아요를 표시하고, "
           "고개를 저어 건너뛰며, 회원님이 고개를 돌려도 노래방 기능의 목소리가 정면에 머물 수 있습니다.",
           "Spotify Connect 및 Cast에 사용할 주변 스피커와 기기를 찾습니다."),
    "cs": ("Gesta AirPods a Prostorový hlas čtou pohyb tvojí hlavy. Dvojím kývnutím označíš skladbu jako oblíbenou, "
           "zavrtěním ji přeskočíš a hlas v Karaoke zůstane před tebou, i když otočíš hlavu.",
           "Hledá reproduktory a zařízení v okolí pro Spotify Connect a Cast."),
    "uk": ("Жести AirPods і просторовий голос використовують дані про рухи голови. Двічі кивніть, щоб уподобати пісню, "
           "або похитайте головою, щоб пропустити її. У караоке голос звучатиме спереду, навіть коли ви повертаєте голову.",
           "Пошук динаміків і пристроїв поблизу для Spotify Connect і Cast."),
    "pl": ("Gesty AirPods i dźwięk przestrzenny wokalu odczytują ruchy głowy. Kiwnij dwa razy, aby polubić utwór, "
           "albo pokręć głową, aby go pominąć. W Karaoke głos pozostaje przed tobą, nawet gdy odwrócisz głowę.",
           "Szuka głośników i urządzeń w pobliżu dla Spotify Connect i Cast."),
    "it": ("I gesti degli AirPods e l’audio spaziale della voce usano i dati sui movimenti della testa. "
           "Annuisci due volte per mettere Mi piace a un brano o scuoti la testa per saltarlo. "
           "In modalità karaoke, la voce continua a provenire da davanti a te anche quando giri la testa.",
           "Cerca altoparlanti e dispositivi nelle vicinanze per Spotify Connect e Cast."),
}


def parse_openstep(text):
    pos = 0

    def skip():
        nonlocal pos
        while pos < len(text):
            if text[pos].isspace():
                pos += 1
            elif text.startswith("//", pos):
                pos = re.compile(r"[^\r\n]*").match(text, pos).end()
            elif text.startswith("/*", pos):
                end = text.find("*/", pos + 2)
                if end == -1:
                    raise ValueError(f"unterminated comment at {pos}")
                pos = end + 2
            else:
                break

    def take(char):
        nonlocal pos
        skip()
        if text.startswith(char, pos):
            pos += 1
            return True
        return False

    def string():
        nonlocal pos
        skip()
        bare = re.compile(r"[\w$./:-]+", re.ASCII).match(text, pos)
        if bare:
            pos = bare.end()
            return bare.group()
        if pos == len(text) or text[pos] not in "\"'":
            raise ValueError(f"expected string at {pos}")
        quote = text[pos]
        pos += 1
        chars = []
        while pos < len(text):
            char = text[pos]
            pos += 1
            if char == quote:
                # \U escapes are UTF-16 code units, including surrogate pairs.
                return "".join(chars).encode("utf-16-le", "surrogatepass").decode("utf-16-le")
            if char == "\\":
                if pos == len(text):
                    break
                char = text[pos]
                pos += 1
                if char == "U":
                    digits = text[pos:pos + 4]
                    if not re.fullmatch(r"[0-9a-fA-F]{4}", digits):
                        raise ValueError(f"invalid Unicode escape at {pos}")
                    char = chr(int(digits, 16))
                    pos += 4
                elif char in "01234567":
                    octal = re.compile(r"[0-7]{1,3}").match(text, pos - 1)
                    char = chr(int(octal.group(), 8))
                    pos = octal.end()
                else:
                    char = dict(zip("abfnrtv", "\a\b\f\n\r\t\v")).get(char, char)
            chars.append(char)
        raise ValueError("unterminated quoted string")

    result = {}
    braced = take("{")
    while True:
        skip()
        if braced and take("}"):
            skip()
            if pos != len(text):
                raise ValueError(f"unexpected text at {pos}")
            return result
        if not braced and pos == len(text):
            return result
        key = string()
        result[key] = string() if take("=") else key
        if not take(";"):
            raise ValueError(f"expected ';' at {pos}")


def load_strings(raw):
    if not raw:
        return {}
    if raw.startswith(b"bplist"):
        return plistlib.loads(raw)
    if sys.platform == "darwin" and shutil.which("plutil"):
        return plistlib.loads(subprocess.run(
            ["plutil", "-convert", "binary1", "-o", "-", "--", "-"],
            input=raw, capture_output=True, check=True).stdout)
    encoding = "utf-16" if raw.startswith((b"\xff\xfe", b"\xfe\xff")) else "utf-8-sig"
    text = raw.decode(encoding)
    if text.lstrip().startswith("<"):
        return plistlib.loads(raw, fmt=plistlib.FMT_XML)
    return parse_openstep(text)


def patch(ipa, app_dir, original):
    if not re.fullmatch(r"Payload/[^/]+\.app/", app_dir):
        raise ValueError("app directory must be Payload/<name>.app/")
    with ExitStack() as stack:
        def root(path):
            if Path(path).is_dir():
                return Path(path)
            return zipfile.Path(stack.enter_context(zipfile.ZipFile(path)), app_dir)

        app = root(ipa)
        info = plistlib.loads((root(original) / "Info.plist").read_bytes())
        targets = {}
        for d in app.iterdir():
            if d.is_dir() and d.name.endswith(".lproj"):
                language = re.split("[-_]", Path(d.name).stem, maxsplit=1)[0]
                if language in PROMPTS:
                    targets[d.name] = PROMPTS[language]
        if not targets:
            print(f"warning: no matching app localization ({', '.join(PROMPTS)}); permission prompts unchanged", file=sys.stderr)
            return
        output = {}
        for locale, (motion, local_net) in sorted(targets.items()):
            member = f"{locale}/InfoPlist.strings"
            path = app / member
            raw = path.read_bytes() if path.exists() else b""
            binary = raw.startswith(b"bplist")
            data = load_strings(raw)
            if not isinstance(data, dict):
                raise ValueError(f"{member}: expected a strings dictionary")
            data["NSMotionUsageDescription"] = motion
            # Keep Spotify's localized wording even if its base plist lacks it.
            if not info.get("NSLocalNetworkUsageDescription") and not data.get("NSLocalNetworkUsageDescription"):
                data["NSLocalNetworkUsageDescription"] = local_net
            if binary:
                output[member] = plistlib.dumps(data, fmt=plistlib.FMT_BINARY)
            else:
                output[member] = ("\n".join(
                    f"{json.dumps(k, ensure_ascii=False)} = {json.dumps(v, ensure_ascii=False)};"
                    for k, v in data.items()) + "\n").encode("utf-8")
    with ExitStack() as stack:
        directory = Path(ipa)
        if not directory.is_dir():
            tmp = stack.enter_context(tempfile.TemporaryDirectory())
            directory = Path(tmp, app_dir)
        for member, blob in output.items():
            path = directory / member
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(blob)
        if not Path(ipa).is_dir():
            subprocess.run(["zip", "-q", str(Path(ipa).resolve()), *(app_dir + m for m in output)],
                           cwd=tmp, check=True)
    for member in output:
        print(f"    {member}: permission prompts updated")


if __name__ == "__main__":
    if len(sys.argv) not in (3, 4):
        sys.exit(__doc__)
    patch(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) == 4 else sys.argv[1])
