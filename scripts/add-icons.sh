#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PACK=()
POSITIONAL=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --pack|--source)
            [[ $# -ge 2 ]] || { echo "usage: add-icons.sh [--pack <dir-or-zip>] <app> [pre-rendered-icons] | --render <out>" >&2; exit 2; }
            PACK=(--pack "$2")
            shift 2
            ;;
        *)
            POSITIONAL+=("$1")
            shift
            ;;
    esac
done
set -- "${POSITIONAL[@]}"
if [[ $# -lt 1 || $# -gt 2 || ( "$1" == --render && $# -ne 2 ) ]]; then
    echo "usage: add-icons.sh [--pack <dir-or-zip>] <app> [pre-rendered-icons] | --render <out>" >&2
    exit 2
fi
if [[ "$1" == --render ]]; then
    args=(--render "$2")
else
    args=(--app "$1")
    if [[ $# -eq 2 ]]; then args+=(--prebuilt "$2"); fi
fi
exec python3 -B "$ROOT/scripts/icon_pack.py" "${PACK[@]+"${PACK[@]}"}" "${args[@]}"
