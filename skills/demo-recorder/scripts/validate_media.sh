#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' 'Usage: validate_media.sh --file FILE [--min-width PIXELS] [--max-av-delta SECONDS] [--require-subtitles] [--skip-decode]'
}

media_file=""
min_width="1200"
skip_decode=0
max_av_delta=""
require_subtitles=0

while (($#)); do
  case "$1" in
    --file) media_file="${2:?missing file}"; shift 2 ;;
    --min-width) min_width="${2:?missing width}"; shift 2 ;;
    --max-av-delta) max_av_delta="${2:?missing duration}"; shift 2 ;;
    --require-subtitles) require_subtitles=1; shift ;;
    --skip-decode) skip_decode=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) usage >&2; printf 'ERROR: unknown option %s\n' "$1" >&2; exit 2 ;;
  esac
done

command -v ffprobe >/dev/null 2>&1 || { printf 'ERROR: install ffmpeg\n' >&2; exit 1; }
command -v ffmpeg >/dev/null 2>&1 || { printf 'ERROR: install ffmpeg\n' >&2; exit 1; }
[[ -f "$media_file" ]] || { usage >&2; exit 2; }
[[ "$min_width" =~ ^[0-9]+$ ]] || { printf 'ERROR: min width must be an integer\n' >&2; exit 2; }
[[ -z "$max_av_delta" || "$max_av_delta" =~ ^[0-9]+([.][0-9]+)?$ ]] || { printf 'ERROR: max AV delta must be seconds\n' >&2; exit 2; }

video_count="$(ffprobe -v error -select_streams v -show_entries stream=index -of csv=p=0 "$media_file" | awk 'NF {count++} END {print count+0}')"
audio_count="$(ffprobe -v error -select_streams a -show_entries stream=index -of csv=p=0 "$media_file" | awk 'NF {count++} END {print count+0}')"
subtitle_count="$(ffprobe -v error -select_streams s -show_entries stream=index -of csv=p=0 "$media_file" | awk 'NF {count++} END {print count+0}')"
width="$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of default=nw=1:nk=1 "$media_file")"
height="$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of default=nw=1:nk=1 "$media_file")"
video_codec="$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of default=nw=1:nk=1 "$media_file")"
audio_codec="$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of default=nw=1:nk=1 "$media_file")"
duration="$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$media_file")"

[[ "$video_count" -eq 1 ]] || { printf 'FAIL expected 1 video stream, found %s\n' "$video_count" >&2; exit 1; }
[[ "$audio_count" -eq 1 ]] || { printf 'FAIL expected 1 audio stream, found %s\n' "$audio_count" >&2; exit 1; }
if [[ "$require_subtitles" -eq 1 ]]; then
  [[ "$subtitle_count" -ge 1 ]] || { printf 'FAIL expected at least 1 subtitle stream, found %s\n' "$subtitle_count" >&2; exit 1; }
fi
[[ "$width" =~ ^[0-9]+$ && "$width" -ge "$min_width" ]] || { printf 'FAIL width %s is below %s\n' "$width" "$min_width" >&2; exit 1; }
awk -v value="$duration" 'BEGIN { exit !(value > 0) }' || { printf 'FAIL invalid duration %s\n' "$duration" >&2; exit 1; }

if [[ -n "$max_av_delta" ]]; then
  video_duration="$(ffprobe -v error -select_streams v:0 -show_entries stream=duration -of default=nw=1:nk=1 "$media_file")"
  audio_duration="$(ffprobe -v error -select_streams a:0 -show_entries stream=duration -of default=nw=1:nk=1 "$media_file")"
  av_delta="$(awk -v video="$video_duration" -v audio="$audio_duration" 'BEGIN { delta=video-audio; if (delta < 0) delta=-delta; printf "%.6f", delta }')"
  awk -v value="$av_delta" -v maximum="$max_av_delta" 'BEGIN { exit !(value <= maximum) }' || {
    printf 'FAIL AV duration delta %ss exceeds %ss\n' "$av_delta" "$max_av_delta" >&2
    exit 1
  }
fi

if [[ "$skip_decode" -ne 1 ]]; then
  ffmpeg -v error -i "$media_file" -map 0:v:0 -map 0:a:0 -f null -
fi

printf 'PASS %s: %sx%s, video=%s, audio=%s, subtitles=%s, duration=%.2fs, av_delta=%s, decode=%s\n' \
  "$media_file" "$width" "$height" "$video_codec" "$audio_codec" "$subtitle_count" "$duration" "${av_delta:-unchecked}" "$([[ "$skip_decode" -eq 1 ]] && printf skipped || printf full)"
