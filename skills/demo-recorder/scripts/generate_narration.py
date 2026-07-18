#!/usr/bin/env python3
"""Generate an approved narration track with OpenAI, ElevenLabs, or macOS say."""

from __future__ import annotations

import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys


DEFAULT_INSTRUCTIONS = "Speak clearly in a calm, polished product-tutorial tone at a medium pace."


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--provider", choices=("openai", "elevenlabs", "say"), required=True)
    parser.add_argument("--input", type=Path, required=True, help="Approved UTF-8 narration text")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--voice", help="Provider voice name or ElevenLabs voice ID")
    parser.add_argument("--model", help="Provider model override")
    parser.add_argument("--instructions", default=DEFAULT_INSTRUCTIONS)
    parser.add_argument("--rate", type=int, default=185, help="Words per minute for macOS say")
    parser.add_argument("--overwrite", action="store_true")
    return parser.parse_args()


def fail(message: str) -> None:
    raise SystemExit(f"ERROR: {message}")


def generate_openai(args: argparse.Namespace, text: str) -> None:
    if not os.environ.get("OPENAI_API_KEY"):
        fail("OPENAI_API_KEY is not set")
    try:
        from openai import OpenAI
    except ImportError:
        fail("OpenAI SDK missing; run: python3 -m pip install openai")

    formats = {".aac": "aac", ".flac": "flac", ".mp3": "mp3", ".opus": "opus", ".wav": "wav"}
    response_format = formats.get(args.output.suffix.lower())
    if not response_format:
        fail("OpenAI output must end in .aac, .flac, .mp3, .opus, or .wav")

    client = OpenAI()
    with client.audio.speech.with_streaming_response.create(
        model=args.model or "gpt-4o-mini-tts",
        voice=args.voice or "marin",
        input=text,
        instructions=args.instructions,
        response_format=response_format,
    ) as response:
        response.stream_to_file(args.output)


def generate_elevenlabs(args: argparse.Namespace, text: str) -> None:
    if not os.environ.get("ELEVENLABS_API_KEY"):
        fail("ELEVENLABS_API_KEY is not set")
    if args.output.suffix.lower() != ".mp3":
        fail("ElevenLabs helper output must end in .mp3")
    if not args.voice:
        fail("ElevenLabs requires --voice VOICE_ID")
    try:
        from elevenlabs.client import ElevenLabs
    except ImportError:
        fail("ElevenLabs SDK missing; run: python3 -m pip install elevenlabs")

    client = ElevenLabs(api_key=os.environ["ELEVENLABS_API_KEY"])
    chunks = client.text_to_speech.convert(
        text=text,
        voice_id=args.voice,
        model_id=args.model or "eleven_multilingual_v2",
        output_format="mp3_44100_128",
    )
    with args.output.open("wb") as output_file:
        for chunk in chunks:
            output_file.write(chunk)


def generate_say(args: argparse.Namespace) -> None:
    if sys.platform != "darwin" or not shutil.which("say"):
        fail("the say provider requires macOS")
    if args.output.suffix.lower() not in (".aif", ".aiff"):
        fail("macOS say output must end in .aif or .aiff")
    command = ["say", "-r", str(args.rate), "-o", str(args.output), "-f", str(args.input)]
    if args.voice:
        command[1:1] = ["-v", args.voice]
    subprocess.run(command, check=True)


def main() -> None:
    args = parse_args()
    if not args.input.is_file():
        fail(f"input file not found: {args.input}")
    if args.output.exists() and not args.overwrite:
        fail(f"output exists; pass --overwrite to replace it: {args.output}")
    text = args.input.read_text(encoding="utf-8").strip()
    if not text:
        fail("narration input is empty")

    args.output.parent.mkdir(parents=True, exist_ok=True)
    if args.provider == "openai":
        generate_openai(args, text)
    elif args.provider == "elevenlabs":
        generate_elevenlabs(args, text)
    else:
        generate_say(args)

    if not args.output.is_file() or args.output.stat().st_size == 0:
        fail("provider returned no audio")
    print(f"PASS narration written to {args.output}")


if __name__ == "__main__":
    main()
