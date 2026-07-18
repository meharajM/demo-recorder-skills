# Demo Recorder Skills

[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-open%20standard-111827)](https://agentskills.io/specification)
[![skills.sh](https://skills.sh/b/meharajM/demo-recorder-skills)](https://skills.sh/meharajM/demo-recorder-skills/demo-recorder)

An open, portable Agent Skill for producing trustworthy narrated product videos from live application flows. It plans a video, obtains explicit approval for the brief and narration, captures real clicks/inputs/uploads/results, generates approved voiceover, assembles the output, and validates timing, media, privacy, and on-screen evidence.

The product-flow rule is deliberate: a screenshot sequence must never stand in for an action the narration claims to show.

## Install

The canonical package is [`skills/demo-recorder`](skills/demo-recorder). It follows the [Agent Skills specification](https://agentskills.io) and uses only a `SKILL.md` entry point plus optional scripts, references, and assets.

```sh
# GitHub Skills CLI — replace `codex` with the host you use
gh skill install meharajM/demo-recorder-skills demo-recorder --agent codex --scope user

# Any host supported by the Skills CLI
npx skills add meharajM/demo-recorder-skills --skill demo-recorder --global

# Gemini CLI
gemini skills install https://github.com/meharajM/demo-recorder-skills.git --path skills/demo-recorder
```

For a manual installation, copy the `demo-recorder` directory into the host's skills folder:

| Host | User scope | Project scope |
| --- | --- | --- |
| Codex | `~/.codex/skills/` | `.agents/skills/` |
| Claude Code | `~/.claude/skills/` | `.claude/skills/` |
| Gemini CLI | `~/.agents/skills/` | `.agents/skills/` |
| GitHub Copilot / VS Code | `~/.agents/skills/` | `.github/skills/` or `.agents/skills/` |
| Other Agent Skills hosts | host-specific | `.agents/skills/` where supported |

For example:

```sh
git clone https://github.com/meharajM/demo-recorder-skills.git
mkdir -p ~/.agents/skills
cp -R demo-recorder-skills/skills/demo-recorder ~/.agents/skills/
```

The portable format is supported by Codex/ChatGPT, Claude Code, Gemini CLI, VS Code, and GitHub Copilot. A host may require its own permissions for screen recording, UI control, or running bundled scripts.

## What it requires

- `ffmpeg`, `ffprobe`, and Python 3 for the default assembly and validation path.
- macOS screen-recording permission for the bundled `record_macos.sh` helper. On other systems, use a verified native window/display recorder and retain the skill's take contracts and validation gates.
- An explicitly approved narration provider. The bundled generator supports OpenAI, ElevenLabs, and macOS `say`; external providers receive the approved narration text and can incur charges.

Before recording, the skill asks for missing decisions, prepares a brief containing the full narration and shot list, and requires the user's explicit approval. It stops at a credential, privacy, or publication boundary rather than improvising.

## Validate locally

```sh
cd skills/demo-recorder
scripts/preflight.sh
scripts/self_test.sh
```

`self_test.sh` creates a synthetic technical fixture only to validate the media pipeline; it is never product footage.

## Security and privacy

Read the full `SKILL.md` and scripts before installing. Keep credentials out of recordings, use synthetic documents for native-pickers, approve any external TTS provider before use, and never publish a video without explicit authorization.

## Compatibility and scope

The skill is portable across Agent Skills-compatible agents, not a promise that every host has identical UI-automation or screen-capture tools. It delegates live control to the host's available tools while preserving the same approval, capture, synchronization, and QA requirements.

## License

[MIT](LICENSE)
