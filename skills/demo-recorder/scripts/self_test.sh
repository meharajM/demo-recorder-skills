#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
test_dir="$(mktemp -d "${TMPDIR:-/tmp}/demo-recorder-self-test.XXXXXX")"

printf '%s\n' 'This is an automated demo recorder self test.' >"$test_dir/narration.txt"
"$script_dir/generate_narration.py" --provider say --input "$test_dir/narration.txt" --output "$test_dir/narration.aiff"

audio_duration="$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$test_dir/narration.aiff")"
ffmpeg -hide_banner -loglevel error -f lavfi -i "color=c=0x1f2937:s=1200x676:r=30" -t "$audio_duration" \
  -c:v libx264 -pix_fmt yuv420p -y "$test_dir/capture.mp4"

"$script_dir/assemble_video.sh" --video "$test_dir/capture.mp4" --narration "$test_dir/narration.aiff" --output "$test_dir/final.mp4"
"$script_dir/validate_media.sh" --file "$test_dir/final.mp4" --min-width 1200

printf 'PASS self-test artifacts preserved at %s\n' "$test_dir"
