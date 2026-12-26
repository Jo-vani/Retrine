"""Choose the Home Screen icons, then scale and register them before signing."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import os
from pathlib import Path
import plistlib
import re
import shutil
import stat
import struct
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1] / "icons"
LIMIT = 8 * 1024 * 1024
MAX_ICONS = 128

# Normalized imports of existing designs. Keep the canonical collection IDs in
# the picker and register the legacy IDs against the same files for iOS.
GALLERY_IDS = {
    "Retrine": "SGIcon_Retrine_Original",
    "Retrine_Monochrome": "SGIcon_Retrine_Mono",
    **{f"Retrine_{tone}": f"SGIcon_Retrine_{tone}" for tone in (
        "Cobalt", "Crimson", "Ember", "Emerald", "Glacier", "Ivory", "Smoke", "Twilight")},
    "Asta_Liebe_Green": "SGIcon_Characters_Asta_Green",
    "Asta_Liebe_Red": "SGIcon_Characters_Asta_Red",
    "Eevee_Custom": "SGIcon_Characters_Eevee_Custom",
    "Eevee_Spotify_Anime": "SGIcon_Characters_Eevee_Anime",
    "Eevify": "SGIcon_Characters_Eevify",
    "Miku_Spotify": "SGIcon_Characters_Miku",
    "Spotify_Miku": "SGIcon_Characters_Miku_Alt",
    "Spotify_Frieren": "SGIcon_Characters_Frieren",
    "Superman_Spotify": "SGIcon_Characters_Superman",
    "Supermanify": "SGIcon_Characters_Supermanify",
    "Evil_Spotify_Disco": "SGIcon_Remixes_Evil_Disco",
    "Spotify_2012": "SGIcon_Spotify_2012",
    "Spotify_Dark_Blue": "SGIcon_Colours_Dark_Blue",
    "Spotify_Deep_Green": "SGIcon_Colours_Deep_Green",
    "Spotify_Pink": "SGIcon_Colours_Pink",
    "Spotify_Gloss": "SGIcon_Finishes_Gloss",
    "Spotify_Platinum": "SGIcon_Finishes_Platinum",
    "Spotify_Light": "SGIcon_Minimal_Light",
    "Spotify_Juicy": "SGIcon_Art_Juicy",
    "Spotify_Scribble": "SGIcon_Art_Scribble",
    "Spotify_Tennis": "SGIcon_Art_Tennis",
}


def entries(pack):
    """Read only PNG members. Never extract an archive path to the filesystem."""
    if pack.is_dir():
        root = pack.resolve()
        for path in sorted(pack.rglob("*")):
            if path.is_symlink() or not path.is_file() or path.suffix.lower() != ".png":
                continue
            if not path.resolve().is_relative_to(root):
                raise ValueError("Icon outside pack")
            with path.open("rb") as src:
                yield path.name, src.read(LIMIT + 1)
    else:
        with zipfile.ZipFile(pack) as archive:
            for info in sorted(archive.infolist(), key=lambda item: item.filename):
                path = Path(info.filename.replace("\\", "/"))
                if info.is_dir() or path.suffix.lower() != ".png" or "__MACOSX" in path.parts or path.name.startswith("._"):
                    continue
                if stat.S_ISLNK(info.external_attr >> 16):
                    raise ValueError("Symlink icon entry in archive")
                if path.is_absolute() or ".." in path.parts or ":" in info.filename:
                    raise ValueError("Unexpected icon path in archive")
                with archive.open(info) as src:
                    yield path.name, src.read(LIMIT + 1)


def select_icons(root, pack, primary, staging):
    excluded = root / "omit.txt"
    omit = set()
    if excluded.exists():
        for line in excluded.read_text(encoding="utf-8-sig").splitlines():
            name = line.partition("#")[0].strip()
            if name:
                omit.add(name.removesuffix(".png").casefold())
    # Keep existing alternate IDs (and thus iOS selections) stable. New artwork
    # uses a namespaced ID carrying the collection and its short display name.
    builtins = [(path.stem, path) for path in sorted(root.glob("*.png"))]
    for path in sorted((root / "Collections").glob("*/*.png")):
        group = path.parent.name
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9]*", group):
            raise ValueError(f"Invalid icon collection: {group}")
        builtins.append((f"SGIcon_{group}_{path.stem}", path))
    unknown = omit - {"*"} - {name.casefold() for name, _ in builtins}
    if unknown:
        raise ValueError("Unknown icons in omit.txt: " + ", ".join(sorted(unknown)))
    for alias, key in GALLERY_IDS.items():
        if alias.casefold() in omit:
            omit.add(key.casefold())
    icons = {}
    seen = set()
    primary_digest = hashlib.sha256(primary.read_bytes()).digest() if primary and primary.is_file() else None
    if primary_digest:
        seen.add(primary_digest)
    names = set()
    for name, path in builtins:
        key = GALLERY_IDS.get(name, name)
        if "*" in omit or key.casefold() in omit:
            continue
        if not re.fullmatch(r"[a-zA-Z0-9_-]+", path.stem):
            raise ValueError(f"Rename {path.name} or put it in Custom/")
        if name.casefold() in names:
            raise ValueError(f"Duplicate icon identifier: {name}")
        names.add(name.casefold())
        digest = hashlib.sha256(path.read_bytes()).digest()
        if digest == primary_digest:
            omit.add(key.casefold())
            icons.pop(key, None)
        elif digest not in seen:
            # Top-level files come first and have opaque, normalized artwork.
            icons.setdefault(key, path)
        seen.add(digest)

    if pack is None:
        packs = [p for p in (root / "Custom", root / "Custom.zip") if p.exists()]
        if len(packs) > 1:
            raise ValueError("Use either icons/Custom or icons/Custom.zip")
        pack = packs[0] if packs else None
    if pack is not None:
        if not pack.exists():
            raise ValueError(f"Missing icon pack: {pack}")
        total = count = 0
        for name, data in entries(pack):
            count += 1
            total += len(data)
            if count > MAX_ICONS or len(data) > LIMIT or total > 128 * 1024 * 1024:
                raise ValueError("Pack limit is 128 PNGs, 8 MiB each, 128 MiB total")
            if len(data) < 45 or not data.startswith(b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR") or not data.endswith(b"IEND\xaeB\x60\x82"):
                raise ValueError(f"Invalid PNG: {name}")
            w, h = struct.unpack(">II", data[16:24])
            if w != h or not 180 <= w <= 4096:
                raise ValueError(f"Expected a square icon from 180 to 4096 pixels: {name}")
            digest = hashlib.sha256(data).digest()
            if digest in seen:
                continue
            seen.add(digest)
            stem = re.sub(r"[^a-zA-Z0-9-]+", "_", Path(name).stem).strip("_")[:72] or "Icon"
            base = key = "Custom_" + stem
            index = 1
            while key.casefold() in names:
                index += 1
                key = f"{base}_{index}"
            names.add(key.casefold())
            icons[key] = staging / (key + ".png")
            icons[key].write_bytes(data)
        if not count:
            raise ValueError("No PNGs in the selected pack")
    return icons, "*" in omit


SIZES = ((120, "@2x.png"), (180, "@3x.png"), (152, "@2x~ipad.png"))


def render(output, icons):
    output.mkdir(parents=True, exist_ok=True)
    use_sips = shutil.which("sips")

    def scale(pair):
        name, path = pair
        if use_sips:
            for pixels, suffix in SIZES:
                subprocess.run(["sips", "-s", "format", "png", "-z", str(pixels), str(pixels),
                                str(path), "--out", str(output / (name + suffix))],
                               stdout=subprocess.DEVNULL, check=True)
        else:
            from PIL import Image
            with Image.open(path) as image:
                for pixels, suffix in SIZES:
                    image.resize((pixels, pixels), Image.Resampling.LANCZOS).save(output / (name + suffix))

    with ThreadPoolExecutor(max_workers=6) as pool:
        list(pool.map(scale, icons.items()))


def install_prebuilt(app, directory, home=None):
    names = sorted({path.name.split("@", 1)[0] for path in directory.glob("*.png")})
    if not names:
        raise ValueError(f"No icons in {directory}")
    # Older kits can contain either or both spellings.
    sources = {}
    for name in names:
        if not re.fullmatch(r"[A-Za-z0-9_-]+", name):
            raise ValueError(f"Invalid alternate icon name: {name}")
        key = GALLERY_IDS.get(name, name)
        if key not in sources or name != key:
            sources[key] = name
    for key, name in sources.items():
        for _, suffix in SIZES:
            shutil.copyfile(directory / (name + suffix), app / (key + suffix))
    register(app, sources, (directory / ".replace").is_file(), home)


def install(app, icons, replace, home=None):
    render(app, icons)
    register(app, icons, replace, home)


def register(app, icons, replace, home=None):
    plist = app / "Info.plist"
    raw = plist.read_bytes()
    data = plistlib.loads(raw)
    if home:
        # omit.txt filters the gallery. The release icon must still be available
        # when the user chooses a custom-only gallery.
        key = GALLERY_IDS.get(home, home)
        if key in icons:
            home = key
        else:
            if not re.fullmatch(r"[A-Za-z0-9_-]+", home) or not (ROOT / (home + ".png")).is_file():
                raise ValueError(f"Missing Home Screen icon: {home}")
            render(app, {home: ROOT / (home + ".png")})
        # Remove stale references to the source app's compiled AppIcon.
        for legacy in ("CFBundleIconName", "CFBundleIconFile", "CFBundleIconFiles"):
            data.pop(legacy, None)
    for key in ("CFBundleIcons", "CFBundleIcons~ipad"):
        section = data.get(key)
        if not isinstance(section, dict):
            if not home:
                continue
            section = data[key] = {}
        if home:
            section["CFBundlePrimaryIcon"] = {"CFBundleIconFiles": [home]}
        alternates = section.get("CFBundleAlternateIcons")
        if replace or not isinstance(alternates, dict):
            alternates = {}
        for name in icons:
            alternates[name] = {"CFBundleIconFiles": [name]}
        for alias, name in GALLERY_IDS.items():
            if name == home:
                alternates.pop(alias, None)
            elif name in icons:
                alternates[alias] = {"CFBundleIconFiles": [name]}
        if home:
            alternates.pop(home, None)
        if alternates:
            section["CFBundleAlternateIcons"] = alternates
        else:
            section.pop("CFBundleAlternateIcons", None)
    fmt = plistlib.FMT_BINARY if raw.startswith(b"bplist00") else plistlib.FMT_XML
    plist.write_bytes(plistlib.dumps(data, fmt=fmt))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    default_pack = os.environ.get("ICON_PACK") or os.environ.get("RETRINE_ICON_PACK") or None
    parser.add_argument("--pack", "--source", dest="pack", type=Path, default=default_pack)
    parser.add_argument("--primary", type=Path)
    target = parser.add_mutually_exclusive_group()
    target.add_argument("--app", type=Path)
    target.add_argument("--render", type=Path)
    parser.add_argument("--prebuilt", type=Path)
    args = parser.parse_args()
    home = os.environ.get("RETRINE_HOME_ICON") or None
    try:
        if args.prebuilt:
            if not args.app or args.primary or args.pack:
                parser.error("--prebuilt requires --app and cannot be used with --primary or --pack")
            install_prebuilt(args.app, args.prebuilt, home)
            raise SystemExit(0)
        with tempfile.TemporaryDirectory() as tmp:
            selected, replace = select_icons(ROOT, args.pack, args.primary, Path(tmp))
            print(f"{len(selected)} alternate icons:", ", ".join(selected))
            if args.render:
                if not selected:
                    raise ValueError("No icons selected for rendering")
                render(args.render, selected)
                marker = args.render / ".replace"
                if replace:
                    marker.touch()
                else:
                    marker.unlink(missing_ok=True)
            elif args.app:
                install(args.app, selected, replace, home)
    except (ValueError, OSError, zipfile.BadZipFile) as error:
        parser.error(str(error))
