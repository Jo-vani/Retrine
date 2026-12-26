#!/usr/bin/env bash
# Builds the spotifyglass tweak and injects it (plus FLEX) into a decrypted Spotify IPA.
#
#   scripts/pipeline.sh <decrypted.ipa> [-o out.ipa|out.app] [--no-flex] [--require-pixie|--no-pixie] [--install] [--name N] [--icon P.png] [--keep-watch] [--no-plugins] [--clean] [--prebuilt KIT]
#   Pixie is included by default; omit it with --no-pixie (make: PIXIE=0).
#   Pixie는 기본으로 포함됩니다. 제외하려면 --no-pixie (make: PIXIE=0)를 쓰세요.
#
# --keep-watch keeps Spotify's Apple Watch app, untested. Only its arm64 build is decrypted in an IPA dumped on an
# iPhone (the arm64_32 one older Watches run stays encrypted and is taken out), so it can only run on a Watch from
# Series 9 and Ultra 2 on. Its companion key names com.spotify.client until it is signed: the signer has to rename
# it and the Watch app's ids to the signing App ID, and sign the Watch app with a profile of its own that covers
# the Watch.
#
# Every icons/NAME.png becomes an alternate icon (icons/README.md).
#
# --install signs the folder in place; only an explicit -o *.ipa also builds an archive.
#
# The IPA is yours to supply: drop a decrypted Spotify .ipa in ipa/ and the Makefile finds it.
#
# Needs: Theos in $THEOS (default ~/theos), an iPhoneOS 26+ SDK from the selected Xcode (or in $THEOS/sdks without Pixie),
# gmake, ldid (brew) and cyan (uv tool install "cyan @ git+https://github.com/asdfzxcvbn/pyzule-rw").
#
# --prebuilt KIT assembles from a kit `scripts/prebuilt_kit.py build` compiled on a Mac from these same sources (a
# release's retrine-prebuilt-kit.tar.gz, extracted with `prebuilt_kit.py verify-extract`) instead of compiling,
# so it runs on Linux too with python3, unzip, ldid (scripts/install-ldid.sh) and cyan (with lief in cyan's
# environment on arm64 Linux, where cyan ships no insert_dylib).
set -euo pipefail
export WIREGUARD="${WIREGUARD-1}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
THEOS="${THEOS:-$HOME/theos}"
FLEX_DEB="$ROOT/vendor/com.hopeless.autoflex_0.0.1_iphoneos-arm.deb"
# The bundle id is left alone by default, the way EeveeSpotify and the YouTube mods leave it. Rewriting
# it only works when it ends up equal to the App ID of the profile that signs the IPA, and this build
# has no idea what that profile will be -- it is picked later, in Feather or whatever else the person
# signing uses. A mismatched pair still installs, but MediaRemote launches the now playing app by its
# application-identifier entitlement, so tapping the lock screen card asks for a bundle that does not
# exist and nothing opens. Set BUNDLE_ID only if you know it matches your App ID; scripts/install.sh
# reads that App ID out of the profile and can do it safely.
BUNDLE_ID="${BUNDLE_ID:-}"

IN="" OUT="" WITH_FLEX=1 INSTALL=0 NAME="" ICON="" ICON_PACK="${ICON_PACK:-}" KEEP_WATCH="" PIXIE="${PIXIE:-1}" NO_PLUGINS=0 CLEAN=0 PREBUILT=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o) OUT="$2"; shift 2 ;;
    --prebuilt) PREBUILT="$2"; shift 2 ;;
    --name) NAME="$2"; shift 2 ;;
    --icon) ICON="$2"; shift 2 ;;
    --icon-pack) ICON_PACK="$2"; shift 2 ;;
    --no-flex) WITH_FLEX=0; shift ;;
    --pixie|--require-pixie) PIXIE=1; shift ;;
    --no-pixie) PIXIE=0; shift ;;
    --install) INSTALL=1; shift ;;
    --keep-watch) KEEP_WATCH=1; shift ;;
    --no-plugins) NO_PLUGINS=1; shift ;;
    --clean) CLEAN=1; shift ;;
    -h|--help) sed -n '1d; /^#/!q; p' "$0"; exit 0 ;;
    *) IN="$1"; shift ;;
  esac
done
[ -n "$IN" ] || { echo "no IPA: put a decrypted Spotify .ipa in ipa/, or pass one (make build IPA=path.ipa)" >&2; exit 1; }
[ -f "$IN" ] || { echo "no such file: $IN" >&2; exit 1; }

KIT_ARG=()
if [ -n "$PREBUILT" ]; then
  [ -d "$PREBUILT" ] || { echo "no such kit: $PREBUILT" >&2; exit 1; }
  PREBUILT="$(cd "$PREBUILT" && pwd)"
  KIT_ARG=(--kit "$PREBUILT")
  [ -z "$KEEP_WATCH" ] || { echo "--keep-watch needs macOS's lipo; build without --prebuilt on a Mac" >&2; exit 1; }
  KIT_VARIANT=standard
  [ "$WIREGUARD" = 1 ] && KIT_VARIANT=wireguard
  [ "$WITH_FLEX" = 1 ] && KIT_VARIANT="$KIT_VARIANT-driver"
  [ -f "$PREBUILT/tweak/$KIT_VARIANT/spotifyglass.dylib" ] \
    || { echo "the kit has no $KIT_VARIANT tweak (FLEX builds need a kit built with --driver)" >&2; exit 1; }
  python3 -B "$ROOT/scripts/prebuilt_kit.py" check-ipa "$IN" --kit "$PREBUILT" --check-inputs \
      --enable-pixie "$PIXIE" --enable-wireguard "$WIREGUARD" --enable-clover "${CLOVER-1}" \
    || { echo "the kit cannot assemble this IPA from these sources; build on a Mac without --prebuilt" >&2; exit 1; }
fi

# Fail closed before flag generation, tweak compilation or any output mutation.
# This accepts the original decrypted IPA; the overlay later requires Retrine too.
MOD_VERSION="$(cat "$ROOT/version.txt" 2>/dev/null || true)"
: "${MOD_VERSION:=0.0.0}"
if [ "$PIXIE" = 1 ]; then
  PIXIE_NAME="$(python3 -B "$ROOT/NativeDownloads/tools/build_retrine_9190.py" "$IN" --check-input --artifact-name "$MOD_VERSION" ${OUT:+--output "$OUT"} ${KIT_ARG[@]+"${KIT_ARG[@]}"})"
else
  python3 -B "$ROOT/NativeDownloads/tools/build_retrine_9190.py" "$IN" --check-clean ${OUT:+--output "$OUT"} ${KIT_ARG[@]+"${KIT_ARG[@]}"}
fi
if [ "$WIREGUARD" = 1 ]; then
  if [ -z "$PREBUILT" ]; then
    command -v go >/dev/null 2>&1 || { echo "WIREGUARD=1 requires Go; install the toolchain from WireGuard/go.mod" >&2; exit 1; }
  fi
  WIREGUARD_SCAN="$(python3 -B "$ROOT/scripts/spotify-transport-scan.py" "$IN" --wireguard-compatible)"
fi
mkdir -p "$ROOT/out"

need() { command -v "$1" >/dev/null 2>&1 || { echo "missing $1 -> $2" >&2; exit 1; }; }
need ldid "brew install ldid, or scripts/install-ldid.sh <dir> on Linux"
need cyan "uv tool install 'cyan @ git+https://github.com/asdfzxcvbn/pyzule-rw'"
if [ -z "$PREBUILT" ]; then
  need gmake "brew install make"
  { ls -d "$THEOS"/sdks/iPhoneOS*.sdk "$(xcode-select -p 2>/dev/null)"/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS*.sdk 2>/dev/null || true; } \
    | grep -qE 'iPhoneOS(2[6-9]|[3-9][0-9])\.' \
    || { echo "no iPhoneOS 26+ SDK: xcode-select an Xcode 26 or newer, or put the SDK in $THEOS/sdks" >&2; exit 1; }
fi
# cyan skips -k with only a warning when its environment has no Pillow.
if [ -n "$ICON" ]; then
  [ -f "$ICON" ] || { echo "no such icon: $ICON" >&2; exit 1; }
  "$(dirname "$(readlink -f "$(command -v cyan)")")/python" -c 'import PIL' 2>/dev/null \
    || { echo "cyan has no Pillow for --icon -> uv tool install --force --with pillow 'cyan @ git+https://github.com/asdfzxcvbn/pyzule-rw'" >&2; exit 1; }
fi

# The name carries the mod's version, not Spotify's: it is the one the About page shows and the one
# worth telling builds apart by. version.txt is read the way tweak/Makefile reads it, so a build from
# a fork left behind by a release is named for the version it really is.
if [ -z "$OUT" ] && [ "$INSTALL" = 0 ]; then
  OUT="$ROOT/out/${PIXIE_NAME:-retrine-$MOD_VERSION.ipa}"
  python3 -B - "$ROOT/NativeDownloads/tools" "$IN" "$OUT" <<'PY'
import sys
from pathlib import Path
sys.path.insert(0, sys.argv[1])
from build_retrine_9190 import require_separate_output
require_separate_output(Path(sys.argv[2]).resolve(), Path(sys.argv[3]).resolve())
PY
fi
if [[ "$OUT" == *.app && ( -e "$OUT" || -L "$OUT" ) ]]; then
  echo "app output already exists: $OUT" >&2
  exit 1
fi
PARENT="$(dirname "${OUT:-$ROOT/out/Spotify.app}")"
mkdir -p "$PARENT"
WORK="$(mktemp -d "$PARENT/.retrine-build.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
APP="$WORK/Spotify.app"
APP_DIR="Payload/Spotify.app/"
HOST_INFO_PLIST="$WORK/Info.plist"
unzip -p "$IN" "${APP_DIR}Info.plist" > "$HOST_INFO_PLIST"
SPOTIFY_VERSION="$(python3 -B -c 'import plistlib, sys; print(plistlib.load(sys.stdin.buffer)["CFBundleShortVersionString"])' < "$HOST_INFO_PLIST")"
echo "==> Retrine $MOD_VERSION on Spotify $SPOTIFY_VERSION -> ${OUT:-local install}"

if [ -n "$PREBUILT" ]; then
  echo "==> taking the $KIT_VARIANT tweak from the prebuilt kit"
  TWEAK_DYLIB="$PREBUILT/tweak/$KIT_VARIANT/spotifyglass.dylib"
  STAGE="$PREBUILT/tweak/$KIT_VARIANT/Retrine.bundle"
else
  echo "==> building tweak"
  export THEOS
  # Theos resolves its toolchain through `xcrun -sdk iphoneos`, which needs full Xcode. With only the
  # Command Line Tools installed, name the tools directly instead.
  if ! xcrun -sdk iphoneos --find clang >/dev/null 2>&1; then
    export TARGET_CC=clang TARGET_CXX=clang++ TARGET_LD=clang++ \
           TARGET_STRIP=strip TARGET_LIPO=lipo TARGET_CODESIGN_ALLOCATE=codesign_allocate TARGET_LIBTOOL=libtool
  fi
  # Theos builds its Swift support tools only at MAKELEVEL 0, and `make release` hands this script MAKELEVEL 1.
  # A build with FLEX carries the phone driver too (tweak/Makefile, SG_DRIVER); --no-flex leaves it out.
  # Incremental by default (tweak/Makefile's .link-mode handles relinking and stage wipes the staging dir);
  # pass --clean to force a full rebuild.
  TWEAK_TARGETS=(stage)
  [ "$CLEAN" = 1 ] && TWEAK_TARGETS=(clean stage)
  env -u MAKELEVEL gmake -C "$ROOT/tweak" "${TWEAK_TARGETS[@]}" SG_DRIVER="$WITH_FLEX"
  TWEAK_DYLIB="$ROOT/tweak/.theos/obj/spotifyglass.dylib"
  # cyan injects every dylib in a deb as a host load command. Give it the
  # staged tweak and resources, not the on-demand Go sibling.
  STAGE="$(find "$ROOT/tweak/.theos/_" -type d -path '*/Library/Application Support/Retrine.bundle')"
fi
[ "$PIXIE" = 0 ] || python3 -B "$ROOT/scripts/check-pixie.py" "$TWEAK_DYLIB"
cp -R "$STAGE" "$WORK/Retrine.bundle"
if [ -n "$PREBUILT" ]; then
  cp -R "$ROOT/tweak/CloverShaders" "$WORK/Retrine.bundle/"
fi
python3 -B "$ROOT/scripts/extract-flags.py" "$IN" -o "$WORK/Retrine.bundle/flags.plist"
FILES=("$TWEAK_DYLIB" "$WORK/Retrine.bundle")
[ "$WITH_FLEX" = 1 ] && FILES+=("$FLEX_DEB")

# Source-built Live Activity, share-sheet action and Safari extensions.
if [ "$NO_PLUGINS" = 1 ]; then
  echo "==> --no-plugins: not building Live Activity or Open in Retrine extensions"
elif [ -n "$PREBUILT" ]; then
  echo "==> taking the extensions from the prebuilt kit"
  EXT_DIR="$WORK/extension"
  cp -R "$PREBUILT/extension" "$EXT_DIR"
  for appex in "$EXT_DIR"/*.appex; do
    python3 -B "$ROOT/scripts/extension-plist.py" "$HOST_INFO_PLIST" "$appex/Info.plist" "$appex/Info.plist"
  done
  FILES+=("$EXT_DIR/SpotifyGlassLiveActivity.appex" "$EXT_DIR/OpenInRetrine.appex" "$EXT_DIR/OpenInRetrineSafari.appex")
elif xcrun --sdk iphoneos --find swiftc >/dev/null 2>&1; then
  EXT_DIR="$ROOT/out/extension"
  # Built again only when what it is made from changed: its sources, the host's Info.plist or Xcode.
  EXT_STAMP="$( { cat "$ROOT/scripts/build-extension.sh" "$ROOT/scripts/extension-plist.py" \
    "$ROOT"/extension/LiveActivity/*.{swift,plist} "$ROOT"/extension/LiveActivity/*.lproj/*.strings \
    "$ROOT"/extension/OpenInRetrine/*.{m,plist} "$ROOT"/extension/OpenInRetrine/*.lproj/*.strings \
    "$ROOT"/tweak/Sources/Shared/Navigation/LinkURL.{h,m} \
    "$ROOT"/tweak/Sources/Shared/LiveActivity/*.swift "$HOST_INFO_PLIST" "$ROOT/icons/Retrine.png"
    (cd "$ROOT" && find extension/OpenInRetrineSafari -type f | LC_ALL=C sort | while IFS= read -r file; do shasum "$file"; done)
    xcodebuild -version; } | shasum | cut -d' ' -f1)"
  if [ "$(cat "$EXT_DIR/.stamp" 2>/dev/null)" = "$EXT_STAMP" ] && [ -d "$EXT_DIR/SpotifyGlassLiveActivity.appex" ] \
     && [ -d "$EXT_DIR/OpenInRetrine.appex" ] \
     && [ -d "$EXT_DIR/OpenInRetrineSafari.appex" ] \
     && [ -e "$EXT_DIR/app/Metadata.appintents" ]; then
    echo "==> SpotifyGlassLiveActivity.appex is up to date"
  else
    rm -f "$EXT_DIR/.stamp"
    "$ROOT/scripts/build-extension.sh" "$HOST_INFO_PLIST" "$EXT_DIR"
    echo "$EXT_STAMP" > "$EXT_DIR/.stamp"
  fi
  FILES+=("$EXT_DIR/SpotifyGlassLiveActivity.appex" "$EXT_DIR/OpenInRetrine.appex" "$EXT_DIR/OpenInRetrineSafari.appex")
else
  echo "==> no Xcode selected: building without the Live Activity and Open in Retrine extensions"
fi

# Spotify's widget reads what the app writes through App Group suites the re-signed IPA is not entitled
# to, and Siri reads the login from a keychain group it is not entitled to either; this dylib, loaded by
# the app and its extensions, puts them all on groups the signature does have.
if [ -n "$PREBUILT" ]; then
  GROUPS_DYLIB="$PREBUILT/appgroups/SpotifyGlassAppGroups.dylib"
else
  echo "==> building the App Group shim"
  GROUPS_DYLIB="$ROOT/out/SpotifyGlassAppGroups.dylib"
  "$ROOT/scripts/build-appgroups.sh" "$GROUPS_DYLIB"
fi
FILES+=("$GROUPS_DYLIB")

# A key in plist/ replaces Spotify's own of that name, so the Bonjour services Connect discovery
# (Shared/Connect) browses go in after the ones Spotify lists, Spotify's own local network wording
# is kept where it has one, and an ATS exception is merged under Spotify's own ATS policy rather
# than replacing it (scripts/merge-overlay.py).
OVERLAY="$WORK/overlay.plist"
python3 -B "$ROOT/scripts/merge-overlay.py" "$ROOT/plist/liquid-glass.plist" "$HOST_INFO_PLIST" "$OVERLAY"
# WireGuard's runtime admission accepts only the Spotify images the transport preflight checked.
WIREGUARD_SCAN="${WIREGUARD_SCAN:-}" python3 -B - "$HOST_INFO_PLIST" "$OVERLAY" <<'PY'
import json, os, plistlib, sys
with open(sys.argv[1], 'rb') as f:
    host = plistlib.load(f)
with open(sys.argv[2], 'rb') as f:
    overlay = plistlib.load(f)
types = list(host.get('CFBundleURLTypes', []))
for scheme in ('vitrine', 'retrine'):
    if not any(scheme in item.get('CFBundleURLSchemes', []) for item in types):
        types.append({'CFBundleURLName': scheme, 'CFBundleURLSchemes': [scheme]})
overlay['CFBundleURLTypes'] = types
if os.environ['WIREGUARD_SCAN']:
    overlay['RetrineWireGuardTarget'] = json.loads(os.environ['WIREGUARD_SCAN'])['wireguard_target']
with open(sys.argv[2], 'wb') as f:
    plistlib.dump(overlay, f)
PY

echo "==> injecting"
# -w drops the Watch app: its companion-app key would still name com.spotify.client and block the install.
WATCH=(-w)
[ -n "$KEEP_WATCH" ] && WATCH=()
cyan -i "$IN" -o "$APP" -f "${FILES[@]}" -l "$OVERLAY" ${BUNDLE_ID:+-b "$BUNDLE_ID"} ${NAME:+-n "$NAME"} ${ICON:+-k "$ICON"} ${WATCH[@]+"${WATCH[@]}"} -s -u --overwrite

if [ "$WIREGUARD" = 1 ]; then
  if [ -n "$PREBUILT" ]; then
    cp "$PREBUILT/wireguard/libsgwg.dylib" "$APP/Frameworks/"
  else
    cp "$ROOT/WireGuard/build/libsgwg.dylib" "$APP/Frameworks/"
  fi
fi

if [ -n "$KEEP_WATCH" ]; then
  echo "==> keeping the Watch app, its arm64 build only (untested)"
  # The arm64_32 build is still encrypted with the App Store's DRM and could never run; the DRM records go too.
  find "$APP/Watch" -type f -perm -u+x -print0 | while IFS= read -r -d '' bin; do
    if lipo -archs "$bin" 2>/dev/null | grep -qw arm64_32; then lipo -remove arm64_32 "$bin" -output "$bin"; fi
  done
  find "$APP/Watch" -type d -name SC_Info -prune -exec rm -rf {} +
fi
# The widget reads the App Group suites; Siri (IntentsExtension) and the notification service sign in
# with the credentials the app keeps in the keychain (extension/AppGroups/AppGroups.m, issue #60).
if [ "$NO_PLUGINS" = 1 ]; then
  bash "$ROOT/scripts/remove-plugins.sh" "$APP"
else
  for EXT in WidgetExtension IntentsExtension NotificationServiceExtension; do
    EXT_BIN="$APP/PlugIns/$EXT.appex/$EXT"
    if [ -f "$EXT_BIN" ]; then
      echo "==> loading the App Group shim in $EXT"
      ldid -e "$EXT_BIN" > "$WORK/ents.plist"
      "$ROOT/scripts/insert-dylib.py" "$EXT_BIN" @rpath/SpotifyGlassAppGroups.dylib
      ldid -S"$WORK/ents.plist" "$EXT_BIN"
    else
      echo "    no $EXT.appex in this IPA"
    fi
  done
fi
# Localized InfoPlist.strings wins over the overlay's English permission text.
echo "==> Localized permission prompts (InfoPlist.strings)"
python3 -B "$ROOT/scripts/patch-infoplist-ko.py" "$APP" "$APP_DIR" "$IN"

if [ -n "$ICON_PACK" ]; then
  "$ROOT/scripts/add-icons.sh" --pack "$ICON_PACK" "$APP"
elif [ -n "$PREBUILT" ]; then
  "$ROOT/scripts/add-icons.sh" "$APP" "$PREBUILT/icons"
elif compgen -G "$ROOT/icons/*.png" >/dev/null; then
  "$ROOT/scripts/add-icons.sh" "$APP"
fi

if [ -n "${EXT_DIR:-}" ]; then
  echo "==> adding the Live Activity intents to Spotify's App Intents metadata"
  "$ROOT/scripts/merge-appintents.py" "$APP" "$APP_DIR" "$EXT_DIR/app/Metadata.appintents"
fi

if [ "$PIXIE" = 1 ]; then
  echo "==> adding the guarded Pixie companion"
  python3 -B "$ROOT/NativeDownloads/tools/build_retrine_9190.py" "$APP" --in-place ${KIT_ARG[@]+"${KIT_ARG[@]}"}
fi

if [[ -n "$OUT" && "$OUT" != *.app ]]; then
  PACKAGE=(--package-only --output "$OUT")
  [ "$WIREGUARD" = 1 ] && PACKAGE+=(--check-packaged-host)
  python3 -B "$ROOT/NativeDownloads/tools/build_retrine_9190.py" "$APP" "${PACKAGE[@]}"
else
  if [ "$WIREGUARD" = 1 ]; then
    python3 -B "$ROOT/scripts/spotify-transport-scan.py" "$APP" --check-packaged-host
  fi
  if [ -n "$OUT" ]; then
    mv "$APP" "$OUT"
    APP="$OUT"
  fi
fi

echo "==> done: ${OUT:-$APP}"
if [ "$INSTALL" = 1 ]; then
  find "$APP" -type d -name SC_Info -prune -exec rm -rf {} +
  "$ROOT/scripts/install.sh" "$APP"
fi
