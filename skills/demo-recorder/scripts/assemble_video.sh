#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' 'Usage: assemble_video.sh --video FILE --narration FILE --output FILE [--overwrite]'
}

video=""
narration=""
output=""
overwrite=0

while (($#)); do
  case "$1" in
    --video) video="${2:?missing video}"; shift 2 ;;
    --narration) narration="${2:?missing narration}"; shift 2 ;;
    --output) output="${2:?missing output}"; shift 2 ;;
    --overwrite) overwrite=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) usage >&2; printf 'ERROR: unknown option %s\n' "$1" >&2; exit 2 ;;
  esac
done

command -v ffmpeg >/dev/null 2>&1 || { printf 'ERROR: install ffmpeg\n' >&2; exit 1; }
command -v ffprobe >/dev/null 2>&1 || { printf 'ERROR: install ffmpeg\n' >&2; exit 1; }
[[ -f "$video" && -f "$narration" && -n "$output" ]] || { usage >&2; exit 2; }
if [[ -e "$output" && "$overwrite" -ne 1 ]]; then
  printf 'ERROR: output exists; pass --overwrite to replace it: %s\n' "$output" >&2
  exit 1
fi

video_duration="$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$video")"
audio_duration="$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$narration")"
[[ "$video_duration" =~ ^[0-9]+([.][0-9]+)?$ && "$audio_duration" =~ ^[0-9]+([.][0-9]+)?$ ]] || {
  printf 'ERROR: unable to read input duration\n' >&2
  exit 1
}

mkdir -p "$(dirname "$output")"
replace=(-n)
[[ "$overwrite" -eq 1 ]] && replace=(-y)

if awk -v video="$video_duration" -v audio="$audio_duration" 'BEGIN { exit !(audio > video) }'; then
  target="$audio_duration"
  pad="$(awk -v video="$video_duration" -v audio="$audio_duration" 'BEGIN { printf "%.3f", audio-video }')"
  ffmpeg -hide_banner -loglevel warning -i "$video" -i "$narration" \
    -map 0:v:0 -map 1:a:0 -vf "tpad=stop_mode=clone:stop_duration=${pad}" -af "loudnorm=I=-16:TP=-1.5:LRA=11" \
    -t "$target" -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "${replace[@]}" "$output"
else
  target="$video_duration"
  pad="$(awk -v video="$video_duration" -v audio="$audio_duration" 'BEGIN { printf "%.3f", video-audio }')"
  ffmpeg -hide_banner -loglevel warning -i "$video" -i "$narration" \
    -map 0:v:0 -map 1:a:0 -af "loudnorm=I=-16:TP=-1.5:LRA=11,apad=pad_dur=${pad}" \
    -t "$target" -c:v copy -c:a aac -b:a 192k -movflags +faststart "${replace[@]}" "$output"
fi

printf 'PASS assembled %s (video %.2fs, narration %.2fs, final %.2fs)\n' "$output" "$video_duration" "$audio_duration" "$target"
