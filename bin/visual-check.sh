#!/usr/bin/env bash
# Screenshots pages at desktop, tablet and mobile widths with headless Firefox and a clean profile.
#
#   visual-check.sh [-o OUT_DIR] FILE_OR_URL...
#
# Prints the path of every screenshot. Open and inspect them: capturing alone verifies nothing.
set -euo pipefail

WIDTHS=(1280 820 390)
HEIGHT=3000                 # tall viewport so most of a page fits in one shot
TIMEOUT_SECONDS=60

out=""
if [[ ${1:-} == -o ]]; then out=${2:?missing output directory}; shift 2; fi
(($#)) || { echo "usage: visual-check.sh [-o OUT_DIR] FILE_OR_URL..." >&2; exit 2; }
command -v firefox >/dev/null || { echo "error: firefox not found" >&2; exit 1; }
[[ -n $out ]] || out=$(mktemp -d "${TMPDIR:-/tmp}/visual-check.XXXXXX")
mkdir -p "$out"
out=$(cd "$out" && pwd)

failed=0
for page in "$@"; do
  if [[ $page == *://* ]]; then url=$page; else url="file://$(realpath -e "$page")"; fi
  name=$(printf '%s' "${page#*://}" | tr -c 'A-Za-z0-9' '-' | tail -c 60)
  for width in "${WIDTHS[@]}"; do
    shot="$out/$name-$width.png"
    profile=$(mktemp -d)
    rm -f "$shot"
    timeout "$TIMEOUT_SECONDS" firefox --no-remote --profile "$profile" --headless \
      --screenshot "$shot" --window-size="$width,$HEIGHT" "$url" >/dev/null 2>&1 || true
    rm -rf "$profile"
    if [[ -s $shot ]]; then echo "$shot"; else echo "failed: $page at ${width}px" >&2; failed=1; fi
  done
done
exit $failed
