#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' 'Usage: inspect_timeline.sh --file FILE --output-dir DIR [--timestamps S1,S2,... | --count N]'
}

media_file=""
output_dir=""
timestamps=""
count="5"

while (($#)); do
  case "$1" in
    --file) media_file="${2:?missing file}"; shift 2 ;;
    --output-dir) output_dir="${2:?missing output directory}"; shift 2 ;;
    --timestamps) timestamps="${2:?missing timestamps}"; shift 2 ;;
    --count) count="${2:?missing count}"; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) usage >&2; printf 'ERROR: unknown option %s\n' "$1" >&2; exit 2 ;;
  esac
done

command -v ffmpeg >/dev/null 2>&1 || { printf 'ERROR: install ffmpeg\n' >&2; exit 1; }
command -v ffprobe >/dev/null 2>&1 || { printf 'ERROR: install ffmpeg\n' >&2; exit 1; }
[[ -f "$media_file" && -n "$output_dir" ]] || { usage >&2; exit 2; }
[[ "$count" =~ ^[1-9][0-9]*$ ]] || { printf 'ERROR: count must be a positive integer\n' >&2; exit 2; }

duration="$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$media_file")"
awk -v value="$duration" 'BEGIN { exit !(value > 0) }' || { printf 'ERROR: unable to read duration\n' >&2; exit 1; }

if [[ -z "$timestamps" ]]; then
  timestamps="$(awk -v duration="$duration" -v count="$count" 'BEGIN { for (i=1; i<=count; i++) printf "%s%.3f", (i==1 ? "" : ","), duration*i/(count+1) }')"
fi

mkdir -p "$output_dir"
find "$output_dir" -maxdepth 1 -type f -name 'frame-*.jpg' -delete

IFS=',' read -r -a timestamp_list <<< "$timestamps"
frame_count=0
for timestamp in "${timestamp_list[@]}"; do
  [[ "$timestamp" =~ ^[0-9]+([.][0-9]+)?$ ]] || { printf 'ERROR: invalid timestamp %s\n' "$timestamp" >&2; exit 2; }
  frame_count=$((frame_count + 1))
  frame_path="$(printf '%s/frame-%03d.jpg' "$output_dir" "$frame_count")"
  ffmpeg -hide_banner -loglevel error -i "$media_file" -ss "$timestamp" -frames:v 1 "$frame_path"
done

columns=4
((frame_count < columns)) && columns="$frame_count"
rows="$(( (frame_count + columns - 1) / columns ))"
ffmpeg -hide_banner -loglevel error -y -pattern_type glob -i "$output_dir/frame-*.jpg" \
  -filter_complex "scale=360:-2:flags=lanczos,tile=${columns}x${rows}:padding=8:margin=8" \
  -frames:v 1 "$output_dir/contact-sheet.jpg"

printf 'PASS inspected %s at %s; contact sheet: %s\n' "$media_file" "$timestamps" "$output_dir/contact-sheet.jpg"
