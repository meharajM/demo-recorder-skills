#!/usr/bin/env bash
set -euo pipefail

missing=0

check_command() {
  local command_name="$1"
  local install_hint="$2"
  if command -v "$command_name" >/dev/null 2>&1; then
    printf 'OK   %s\n' "$command_name"
  else
    printf 'MISS %s (%s)\n' "$command_name" "$install_hint"
    missing=1
  fi
}

check_command ffmpeg "brew install ffmpeg"
check_command ffprobe "brew install ffmpeg"
check_command python3 "install Python 3"

if [[ "$(uname -s)" == "Darwin" ]]; then
  check_command say "built into macOS"
else
  printf 'INFO record_macos.sh and local say narration require macOS\n'
fi

if [[ -n "${OPENAI_API_KEY:-}" ]]; then
  printf 'OK   OPENAI_API_KEY is set\n'
else
  printf 'INFO OPENAI_API_KEY is not set\n'
fi

if [[ -n "${ELEVENLABS_API_KEY:-}" ]]; then
  printf 'OK   ELEVENLABS_API_KEY is set\n'
else
  printf 'INFO ELEVENLABS_API_KEY is not set\n'
fi

if command -v ffmpeg >/dev/null 2>&1 && [[ "$(uname -s)" == "Darwin" ]]; then
  printf '\nAVFoundation devices:\n'
  ffmpeg -hide_banner -f avfoundation -list_devices true -i "" 2>&1 || true
fi

if (( missing )); then
  printf '\nFAIL install required default-stack tools above\n' >&2
  exit 1
fi

printf '\nPASS default-stack executables are available\n'
