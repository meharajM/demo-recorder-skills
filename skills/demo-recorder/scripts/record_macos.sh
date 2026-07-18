#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' 'Usage: record_macos.sh --video-device INDEX [--audio-device INDEX|none] [--duration SECONDS] --output FILE [--fps N] [--overwrite]'
}

video_device=""
audio_device="none"
duration=""
output=""
fps="30"
overwrite=0

while (($#)); do
  case "$1" in
    --video-device) video_device="${2:?missing video device}"; shift 2 ;;
    --audio-device) audio_device="${2:?missing audio device}"; shift 2 ;;
    --duration) duration="${2:?missing duration}"; shift 2 ;;
    --output) output="${2:?missing output}"; shift 2 ;;
    --fps) fps="${2:?missing fps}"; shift 2 ;;
    --overwrite) overwrite=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) usage >&2; printf 'ERROR: unknown option %s\n' "$1" >&2; exit 2 ;;
  esac
done

[[ "$(uname -s)" == "Darwin" ]] || { printf 'ERROR: this capture helper requires macOS\n' >&2; exit 1; }
command -v ffmpeg >/dev/null 2>&1 || { printf 'ERROR: install ffmpeg\n' >&2; exit 1; }
[[ -n "$video_device" && -n "$output" ]] || { usage >&2; exit 2; }
[[ "$video_device" =~ ^[0-9]+$ ]] || { printf 'ERROR: video device must be an index\n' >&2; exit 2; }
[[ "$audio_device" == "none" || "$audio_device" =~ ^[0-9]+$ ]] || { printf 'ERROR: audio device must be an index or none\n' >&2; exit 2; }
[[ "$fps" =~ ^[0-9]+$ ]] || { printf 'ERROR: fps must be an integer\n' >&2; exit 2; }
[[ -z "$duration" || "$duration" =~ ^[0-9]+([.][0-9]+)?$ ]] || { printf 'ERROR: duration must be seconds\n' >&2; exit 2; }

if [[ -e "$output" && "$overwrite" -ne 1 ]]; then
  printf 'ERROR: output exists; pass --overwrite to replace it: %s\n' "$output" >&2
  exit 1
fi

mkdir -p "$(dirname "$output")"
input="${video_device}:${audio_device}"
track_timescale="$((fps * 1000))"
command=(ffmpeg -hide_banner -loglevel warning -f avfoundation -framerate "$fps" -pixel_format nv12 -capture_cursor 1 -i "$input")
if [[ -n "$duration" ]]; then
  command+=(-t "$duration")
fi
command+=(-r "$fps" -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -video_track_timescale "$track_timescale")
if [[ "$audio_device" == "none" ]]; then
  command+=(-an)
else
  command+=(-c:a aac -b:a 192k)
fi
command+=(-movflags +faststart)
if [[ "$overwrite" -eq 1 ]]; then
  command+=(-y)
else
  command+=(-n)
fi
command+=("$output")

printf 'INFO recording; press q to stop when no duration was supplied\n'
"${command[@]}"
printf 'PASS capture written to %s\n' "$output"
