#!/bin/sh
# krieger: turn any audio clip into the raw format LG's power-on/off sounds use
# (16-bit little-endian, mono, 44.1 kHz, no header), and print its sha256.
#   scripts/make_powersound.sh <clip> <start-seconds> <length-seconds> power-on|power-off
# The clip is yours to choose; this repo ships no audio.
set -eu
[ $# -eq 4 ] || { echo "usage: $0 <clip> <start> <length> power-on|power-off" >&2; exit 2; }
clip=$1; start=$2; len=$3; name=$4
case "$name" in power-on|power-off) ;; *) echo "name must be power-on or power-off" >&2; exit 2;; esac
out="$name-ondemand.pcm"
tmp="$out.tmp.$$"
trap 'rm -f "$tmp"' EXIT
# fade out over the last sixth (max 1.5 s); C locale so decimals use a dot
fade=$(LC_ALL=C awk -v l="$len" 'BEGIN{f=l/6; if(f>1.5)f=1.5; printf "%.2f %.2f", l-f, f}')
set -- $fade
ffmpeg -loglevel error -y -ss "$start" -t "$len" -i "$clip" \
  -af "afade=t=in:d=0.05,afade=t=out:st=$1:d=$2,loudnorm=I=-16" \
  -ac 1 -ar 44100 -f s16le "$tmp"
[ -s "$tmp" ] || { echo "no audio came out (is the start time past the end of the clip?)" >&2; exit 1; }
mv -f "$tmp" "$out"
echo "$out  $(wc -c < "$out" | tr -d ' ') bytes"
if command -v sha256sum >/dev/null 2>&1; then sha256sum "$out"; else shasum -a 256 "$out"; fi
