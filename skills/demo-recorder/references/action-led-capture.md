# Action-led capture protocol

Use this protocol for every tutorial, demo, walkthrough, troubleshooting, or release-recap that claims to show a product. It requires real app user-flow footage, not a screenshot sequence with narration.

Static title cards, labels, and closing cards are allowed only outside the product flow and only when they do not stand in for an action, field, dialog, or result.

## Take contract

Give every narration beat one row in the timing manifest:

`start state -> one action -> target-state proof -> narration segment -> duration`

Prepare the start state before starting FFmpeg. If a route loads asynchronously, complete that navigation before the take; do not attempt several navigations and the proof action in a short recording.

Record two live pieces:

1. `NN-action`: the click, input, selection, or scroll the narration names.
2. `NN-hold`: an uninterrupted capture of the resulting field, audit panel, amount, or status.

Concatenate those pieces to the exact narration-segment duration. Do not loop stills, freeze a frame, or fill time with unrelated video. A visually unchanged hold must still be the continuous live capture immediately after the action—not a screenshot or image-derived clip.

## Foreground isolation

FFmpeg AVFoundation capture records a display, not an application window. Before every display take:

- close or hide unrelated apps, notifications, terminals, agent UIs, and personal data;
- keep the target app in front for the whole duration plus two seconds;
- keep the UI-control call active until capture has stopped, or stop capture before the control call returns;
- use OBS Window Capture when native dialogs are not required and desktop isolation is difficult.

For a real native file picker, use isolated display capture and only an approved synthetic source directory. Never expose an arbitrary folder, real document, credential, portal, or client data.

## Narration and timing

Generate one narration file per take. Store its measured duration in the timing manifest, then trim/concatenate visual footage to that duration before muxing.

Use a short action lead so the click or field is visible before the matching words finish. If a field is discussed, it must be legible while that line plays. Build VTT captions from the same manifest; MP4 captions use `mov_text`.

`assemble_video.sh` may pad the shorter stream. For action-led output, avoid that path by matching inputs first and then verify with `--max-av-delta`.

## Visual QA

After every action take and after assembly, run:

```sh
scripts/inspect_timeline.sh --file raw/03-action.mov --output-dir inspection/raw-03 --count 5
scripts/inspect_timeline.sh --file final.mp4 --output-dir inspection/final --timestamps 7,20,34,48
```

Open the contact sheet. Reject and recapture if any sample shows another app, an old state, a blank/black surface, missing source evidence, a hidden target field, a static-image substitute, or an action that the narration does not describe. Then reconcile the final cut with the shot list: every narrated user action and result must have live app-footage evidence.

Run `validate_media.sh` for stream and full-decode checks, then play the final end to end. Treat player telemetry as supporting evidence only: when it is unreliable under automation, record that fact and inspect the start, every shot boundary, and end frame manually.
