#!/bin/bash -e
# Checks ffmpeg/1005-mediacodec-mstar-chroma on the build machine: takes
# fill_unmapped_chroma() out of the patched FFmpeg and runs it against a model
# of what the television's decoder hands out. Run after patch.sh.
# usage: tests/mstar_chroma.sh [ffmpeg source]
here="$(cd "$(dirname "$0")" && pwd)"
src="${1:-$here/../deps/ffmpeg}/libavcodec/mediacodec_sw_buffer.c"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
sed -n '/^static void fill_unmapped_chroma(/,/^}/p' "$src" > "$out/fill_unmapped_chroma.inc"
[ -s "$out/fill_unmapped_chroma.inc" ] || { echo "fill_unmapped_chroma() is not in $src"; exit 1; }
# Apple's address sanitizer hangs before main() on recent macOS.
sanitize=undefined
[ "$(uname)" = Linux ] && sanitize=address,undefined
${CC:-cc} -std=c11 -Wall -Werror -O2 -g -fsanitize=$sanitize -fno-sanitize-recover=all -I"$out" \
    "$here/mstar_chroma.c" -o "$out/test"
"$out/test"
