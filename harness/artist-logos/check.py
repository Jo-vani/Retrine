"""Run the production logo store and ImageIO pipeline as Catalyst processes."""
from pathlib import Path
import base64
import json
import os
import plistlib
import shutil
import struct
import subprocess
import tempfile
import zlib

here = Path(__file__).resolve().parent
src = here.parents[1] / "tweak/Sources"
art = src / "Shared/AnimatedArtwork"
artist = "spotify:artist:0000000000000000000001"


def run(*args, **kwargs):
    return subprocess.run(args, check=True, timeout=60, **kwargs)


def chunk(name, data):
    return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data))


def png(path, w, h, rows, second=None):
    header = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"tEXt", b"Author\0private")
    if second:
        control = struct.pack(">IIIIHHBB", w, h, 0, 0, 1, 5, 0, 0)
        data += chunk(b"acTL", struct.pack(">II", 2, 0)) + chunk(b"fcTL", bytes(4) + control)
    data += chunk(b"IDAT", zlib.compress(rows))
    if second:
        data += chunk(b"fcTL", struct.pack(">I", 1) + control)
        data += chunk(b"fdAT", struct.pack(">I", 2) + zlib.compress(second))
    path.write_bytes(data + chunk(b"IEND", b""))


def main(tmp, mutation):
    binding = src/"Redesigned/Artist/ArtistLogoBinding.m"
    store = art/"SGArtistLogos.m"
    if mutation:
        binding_mutants = {
            "withdraw": ("if (_source == LogoCustom)", "if (_confirmed && _source == LogoCustom)", "deleted custom still visible without a URI", "lifecycle"),
            "ticket": ("return ticket == _ticket && ", "return ", "detached Apple completion painted the reattached artist", "lifecycle"),
            "blink": ("if (me->_source == LogoCustom) [me showName];", "[me showName];", "Apple blinked while its refresh was held", "lifecycle"),
            "notification-only": ("|| !current() || edit.superseded)", "|| !current())", "bulk-retired queued menu opened", "menu-order"),
            "tap-choice": ("if (!me || choice != me->_choice || !current()", "if (!me || !current()", "pre-commit tap opened a post-commit menu", "menu-order"),
            "unavailable": ("if (!edit) { [me storeUnavailable]; return; }", "", "unavailable store requested Apple", "binding"),
            "transient": ("if (definitive || (bound->_source != LogoApple && bound->_source != LogoFanart))", "if (!logo)", "transient lookup erased the same artist’s Apple logo", "lifecycle"),
        }
        store_mutants = {
            "race": ("_epoch != bulkEpoch || ", "", "stale import resurrected"),
            "global": ("artistRevisions[uri] = @(choiceGeneration);", "bulkEpoch++; artistRevisions[uri] = @(choiceGeneration);", "unrelated artist retired the queued menu"),
            "revision-only": ("artistRevisions[uri] = @(choiceGeneration);", 'if (![old isEqual:row[@"revision"]]) artistRevisions[uri] = @(choiceGeneration);', "metadata-retired queued menu opened"),
            "corruption": ("if (records) return authority(error);", "if (records) return YES;", "reported usage from stale manifest"),
            "matching-clock": ("![manifestDigest isEqualToData:sha256(data)]", "NO", "reported usage from stale manifest"),
            "initial-stat": ("if (unavailable) return fail(why, unavailable);", "", "candidate staged after loss of authority"),
        }
        read_mutants = {
            "miss-unadmitted": ("if (foreground && edit.superseded)",
                                (("queued-stat-failure", "retired queued read did not cancel after post-rename stat failure"),)),
            "cancel-admitted": ("if (edit.superseded)", (("decode-isolation", "admitted plain read lost its master"),
                                                         ("admitted-original", "admitted original lost its master"))),
            "deliver-stale": ("if (NO)", (("before-vision", "retired foreground delivered pixels"),
                                          ("after-vision", "retired foreground changed trimRect"))),
        }
        if mutation in read_mutants:
            source, before = store, "if ((foreground || !admitted) && edit.superseded)"
            after, cases = read_mutants[mutation]
        elif mutation in binding_mutants:
            source = binding
            before, after, expected, case = binding_mutants[mutation]
            cases = [(case, expected)]
        else:
            source = store
            before, after, expected = store_mutants[mutation]
            case = "menu-order" if mutation in ("global", "revision-only") else mutation
            cases = [(case, expected)]
        text = source.read_text()
        if text.count(before) != 1:
            raise RuntimeError(f"{mutation} mutation site changed")
        mutated = tmp/source.name
        mutated.write_text(text.replace(before, after))
        if source == store:
            store = mutated
        else:
            binding = mutated
    run("bash", here/"build.sh", tmp, store, binding)
    exe = tmp/"artist-logo-check"
    pixels = bytearray(8*4*4)
    pixels[(1*8+2)*4:(1*8+2)*4+4] = bytes([255, 0, 0, 1])
    pixels[(1*8+5)*4:(1*8+5)*4+4] = bytes([255, 0, 0, 255])
    png(tmp/"mark.png", 8, 4, b"".join(b"\0"+pixels[y:y+32] for y in range(0, 128, 32)))
    png(tmp/"blue.png", 3, 2, (b"\0"+bytes.fromhex("0000ffff")*3)*2)
    def sandbox(mode):
        private = tmp/mode
        private.mkdir()
        shutil.copyfile(tmp/"mark.png", private/"mark.png")
        shutil.copyfile(tmp/"blue.png", private/"blue.png")
        return private

    if mutation:
        for case, expected in cases:
            result = subprocess.run([exe, sandbox(case), case], capture_output=True, text=True, timeout=60)
            if result.returncode != 1 or expected not in result.stderr:
                raise RuntimeError(f"unexpected mutation outcome: {result.returncode}: {result.stderr}")
            print(f"Mutation caught: {expected}")
        return
    for case, status in (("album-before", 77), ("album-after", 78), ("album-fail", 0), ("album-stale", 0)):
        private = sandbox(case)
        run(exe, private, "album-seed")
        result = subprocess.run([exe, private, case], timeout=60)
        if result.returncode != status:
            raise RuntimeError(f"{case}: expected exit {status}, got {result.returncode}")
        run(exe, private, "album-new" if case == "album-after" else "album-old")
    layout = sandbox("layout")
    run(exe, layout, "seed-layout")
    run(exe, layout, "layout")
    run(exe, sandbox("accent"), "accent")
    full = sandbox("full-size")
    png(full/"full.png", 1200, 400, (b"\0" + b"\xff"*4800)*400)
    run(exe, full, "full-size")
    cold = sandbox("cold-catalog")
    logo = {"url":"https://fixture.invalid/logo.png", "width":1000, "height":1000}
    attributes = {"name":"Echo", "editorialArtwork":{"musicContentColorLogoTrimmed":logo}}
    (cold/"catalog.json").write_text(json.dumps({"results":{"artists":{"data":[{"attributes":attributes}]}}}))
    run(exe, cold, "cold-catalog", env={**os.environ, "RETRINE_TEST_ROOT":str(cold/"catalog")})
    for mode in ("freshness", "lifecycle", "fanart", "menu-order", "binding", "storage", "writes", "unaccounted", "corruption", "rollback", "equal", "higher", "missing-manifest", "directory-swap",
                 "restored-mtime", "matching-clock", "initial-stat", "xattr",
                 "directory-rename", "retire-retry", "decode-isolation", "admitted-original", "admitted-empty",
                 "queued-reads", "queued-stat-failure", "before-vision", "after-vision", "coordinated-copy", "before-rename", "after-rename"):
        private = sandbox(mode)
        root = private/"home/ArtistLogos"
        if mode in ("before-rename", "after-rename"):
            run(exe, private, "seed")
            early = mode == "before-rename"
            status = subprocess.run([exe, private, mode], timeout=60).returncode
            if status != (77 if early else 78):
                raise RuntimeError(f"missed process interruption: {mode} {status}")
        else:
            run(exe, private, mode)
        if mode in ("before-rename", "after-rename", "rollback"):
            before = {p.name:p.read_bytes() for p in root.iterdir()}
            if len(list(root.glob("*.png"))) < 2:
                raise RuntimeError("fixture did not leave both revisions on disk")
            run(exe, private, "cold-new" if mode == "after-rename" else "cold-old")
            if {p.name:p.read_bytes() for p in root.iterdir()} != before:
                raise RuntimeError(f"cold query changed files: {mode}")
            run(exe, private, "clear")
            if {p.name for p in root.iterdir()} != {"choices.plist"}:
                raise RuntimeError("explicit clear left regular debris")
        if mode == "missing-manifest":
            run(exe, private, "broken")
            if (root/"choices.plist").exists():
                raise RuntimeError("recreated a lost manifest")
    legacy = tmp/"legacy/home/ArtistLogos"
    legacy.mkdir(parents=True)
    revision = "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA"
    shutil.copyfile(tmp/"mark.png", legacy/(revision+".png"))
    rows = {artist: {"revision":revision,"rect":[0.25,0.25,0.5,0.25],"trim":True,"scale":1.25,"offsetY":8,"tint":1}}
    for fmt in (plistlib.FMT_BINARY, plistlib.FMT_XML):
        for generation, mode in ((42, "legacy"), (2**64-1, "exhausted")):
            (legacy/"choices.plist").write_bytes(plistlib.dumps({"artists":rows,"generation":generation}, fmt=fmt))
            run(exe, tmp/"legacy", mode)
    empty = tmp/"nonregular/home/ArtistLogos"
    empty.mkdir(parents=True)
    empty.chmod(0o755)
    folder = empty/(revision+".png")
    folder.mkdir()
    link = empty/"00000000-1111-2222-3333-444444444444.png"
    link.symlink_to(tmp/"mark.png")
    protected = (tmp/"mark.png").read_bytes()
    run(exe, tmp/"nonregular", "clear")
    if (empty.stat().st_mode & 0o7777 != 0o700 or not folder.is_dir() or not link.is_symlink()
            or link.read_bytes() != protected):
        raise RuntimeError("clear did not preserve nonregular entries in a private root")
    run(exe, tmp, "race")
    run(exe, tmp, "save")
    run(exe, tmp, "restart")
    root = tmp/"home/ArtistLogos"
    manifest = root/"choices.plist"
    data = manifest.read_bytes()
    snapshot = plistlib.loads(data)
    revision = snapshot["artists"][artist]["revision"]
    original = root/(revision+".png")
    for kind in ("missing", "damaged", "symlink", "directory"):
        private = tmp/kind
        shutil.copytree(root, private/"home/ArtistLogos")
        shutil.copyfile(tmp/"mark.png", private/"mark.png")
        file = private/"home/ArtistLogos"/original.name
        file.unlink()
        if kind == "damaged":
            file.write_bytes(original.read_bytes()[:36])
        if kind == "symlink":
            file.symlink_to(original)
        if kind == "directory":
            file.mkdir()
        run(exe, private, "fallback")
    orphan = root/"AAAAAAAA-BBBB-CCCC-DDDD-000000000000.png"
    orphan.write_bytes(b"not committed")
    bad = [b"invalid plist"]
    wide = plistlib.dumps({"artists":rows,"generation":2**64-1}, fmt=plistlib.FMT_BINARY)
    encoded = b"\x14" + (2**64-1).to_bytes(16, "big")
    if wide.count(encoded) != 1:
        raise RuntimeError("expected a single wide generation object")
    for value in (2**64+2, -(2**64)+2):
        fixture = wide.replace(encoded, b"\x14"+value.to_bytes(16, "big", signed=True))
        if plistlib.loads(fixture)["generation"] != value:
            raise RuntimeError("invalid wide-generation fixture")
        bad.append(fixture)
    bad.append(plistlib.dumps({"artists":rows, "generation":2}).replace(b"<integer>2</integer>", b"<integer>18446744073709551618</integer>"))
    for key, value in (("revision", revision.lower()), ("trim", 1), ("tint", 0.5), ("scale", float("nan")),
                       ("offsetY", 33), ("rect", [0, 0, 1, 0]), ("rect", [0.5, 0, 1, 1]), ("rect", [1, 0, 1e-20, 1])):
        snapshot = plistlib.loads(data)
        snapshot["artists"][artist][key] = value
        bad.append(plistlib.dumps(snapshot))
    for contents in bad:
        manifest.write_bytes(contents)
        run(exe, tmp, "broken")
        if manifest.read_bytes() != contents or orphan.read_bytes() != b"not committed" or not original.is_file():
            raise RuntimeError("unavailable store was modified")
    png(tmp/"empty", 8, 4, bytes(4*33))
    png(tmp/"large", 2400, 800, (b"\0" + b"\xff"*9600)*800)
    png(tmp/"area", 4096, 4097, b"")
    png(tmp/"side", 40000, 1, bytes(160001))
    with (tmp/"bytes").open("wb") as f:
        f.truncate(32*1024*1024+1)
    red, blue = ((b"\0" + pixel*64)*32 for pixel in (bytes.fromhex("ff0000ff"), bytes.fromhex("0000ffff")))
    png(tmp/"animation.png", 64, 32, red, blue)
    # Lossless animated WebP, 64x32, red then blue.
    (tmp/"animation.webp").write_bytes(base64.b64decode(
        "UklGRoQAAABXRUJQVlA4WAoAAAACAAAAPwAAHwAAQU5JTQYAAAAAAAAAAABBTk1GKAAAAAAAAAAAAD8AAB8AAGQAAAJW"
        "UDhMDwAAAC8/wAcABxD9j/4HIqL/AQBBTk1GKAAAAAAAAAAAAD8AAB8AAGQAAABWUDhMDwAAAC8/wAcABxDR//4HIqL/AQA="))
    run(exe, tmp, "media")
    print("Artist logos: authority, staged publication, interruption, admission, reclamation and media passed.")


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("--mutation", action="store_true")
    args = parser.parse_args()
    for mode in ("withdraw", "ticket", "blink", "notification-only", "tap-choice", "unavailable", "transient", "global", "revision-only", "race",
                 "corruption", "matching-clock", "initial-stat", "cancel-admitted", "deliver-stale", "miss-unadmitted") if args.mutation else (None,):
        with tempfile.TemporaryDirectory() as temp:
            main(Path(temp), mode)
