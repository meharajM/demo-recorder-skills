# Tooling and troubleshooting

Read only the section needed for the selected stack.

## Default stack

| Need | Tool | Install |
| --- | --- | --- |
| Capture and assembly | FFmpeg / ffprobe | `brew install ffmpeg` |
| High-quality TTS | OpenAI Python SDK | `python3 -m pip install openai` |
| Alternate high-quality TTS | ElevenLabs Python SDK | `python3 -m pip install elevenlabs` |
| Offline fallback TTS | macOS `say` | built in |
| Scenes/overlays/webcam | OBS Studio | `brew install --cask obs` |
| Manual fallback capture | QuickTime Player | built in |
| macOS fallback automation | AppleScript, Automator, Shortcuts | built in |

Prefer purpose-built computer/browser control for UI actions. Use AppleScript, Automator, or Shortcuts only when direct UI control is unavailable.

## Preflight and permissions

Run:

```sh
scripts/preflight.sh
scripts/self_test.sh
ffmpeg -f avfoundation -list_devices true -i ""
```

`self_test.sh` uses local `say` only for a disposable technical test; it does not select the voice for a real video.

On macOS, grant Screen & System Audio Recording to the terminal/agent host. Grant Microphone only for live narration. A black capture or missing screen device normally means the screen-recording permission is absent; restart the host app after granting it.

Use the device index shown under `AVFoundation video devices` for `--video-device`. Use `--audio-device none` for generated narration, or the approved microphone index for live narration.

## Automated narration

The bundled generator supports three providers:

```sh
# Quality default; requires OPENAI_API_KEY
python3 scripts/generate_narration.py --provider openai --input narration.txt --output narration.mp3

# Alternate; requires ELEVENLABS_API_KEY
python3 scripts/generate_narration.py --provider elevenlabs --input narration.txt --output narration.mp3 --voice VOICE_ID

# Offline macOS fallback
python3 scripts/generate_narration.py --provider say --input narration.txt --output narration.aiff
```

OpenAI defaults to `gpt-4o-mini-tts` and voice `marin`. ElevenLabs defaults to `eleven_multilingual_v2`; provide the desired voice ID. For an Indian-English brief, select a provider voice that demonstrably supports that accent, generate a short approved sample first, and then keep the selected voice and pace consistent across all takes. Use `--instructions` for pace and tone and `--help` for overrides.

External TTS sends the narration text to the selected provider and may incur usage charges. Approval of the brief must include the provider. OpenAI requires clear disclosure to end users that its TTS voice is AI-generated.

If an SDK call fails after installation, check current official provider documentation with the configured documentation tool; do not guess renamed models or parameters.

## Capture choices

Use FFmpeg for deterministic capture. Use a fixed duration for automated shot lists; omit `--duration` only when the controlling agent can stop the running process cleanly.

Use OBS when the brief requires scenes, overlays, cursor emphasis beyond the OS cursor, webcam, or reusable layouts. Relevant launch options include `--startrecording`, `--profile`, and `--scene`; OBS also includes obs-websocket. Configure and smoke-test the scene before the approved take.

Use QuickTime only when automated capture is blocked. QuickTime is suitable for manual screen recording but provides less deterministic start/stop control. On Windows or Linux, choose an installed recorder that can capture an isolated application window or display, record each take contract separately, and export a standard H.264/AAC MP4 for the bundled assembly and validation helpers.

## Assembly and QA

`assemble_video.sh` normalizes narration near -16 LUFS and pads the shorter stream rather than truncating narration. It preserves video when possible and re-encodes only when a final-frame hold is needed.

`validate_media.sh` verifies one video stream, one audio stream, minimum width, positive duration, and full decode. This is technical validation only; the agent must still watch and listen to the entire result.

For batches, finish and obtain approval for one representative video before recording the remainder.
