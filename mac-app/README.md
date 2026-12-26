# Ria for Mac

The first native version of Ria. It records an interview as two separate tracks, you and
the participant, and shows a live transcript. Nothing joins the call.

It does not read a script, take notes or suggest probes yet. The prototype for those is
[`v6.21`](../v6.21/README.md).

## Run it

You need macOS 26 and Xcode 26 (open Xcode once so it can finish installing).

Double-click **Run Ria.command**. It builds the app and opens it. The first launch asks for
two permissions, the microphone and system audio, and downloads Apple's speech model.

macOS ties those permissions to one exact build, so it can ask again after the code changes.

## What to know before an interview

- Tell the participant they're being recorded.
- Wear headphones. On speakers, your microphone hears the participant too and their words
  show up on both tracks.
- Ria hears everything the Mac plays, so music and other videos end up on the participant's
  track.
- Pause stops listening completely. Paused time is left out of both tracks.

## Where things are saved

`~/Library/Application Support/Ria/Sessions/<date and time>/`, or **Show in Finder** when an
interview ends. Not Documents, because that is often synced to iCloud.

| File | |
| --- | --- |
| `you.caf`, `participant.caf` | the two tracks, the same length and lined up; about 115 MB an hour each |
| `transcript.md` | the conversation, to read |
| `transcript.json` | every line with its speaker, start and end |

The transcript is saved after every settled line and the audio as it arrives, so a crash
costs seconds, not the interview.

## Privacy

This version makes no network requests of its own. Recording and transcription both happen
on the Mac. macOS downloads the speech model from Apple.

## How it fits together

`Sources/Ria` is the window. Everything else is in `Sources/RiaKit`:

`MicSource` and `CallSource` capture audio → one `Track` each lines it up with the
`SessionClock` and writes the file → `LiveTranscriber` turns it into text → `Transcript`
merges both sides in order. `InterviewSession` runs all of it.

`swift test` runs the tests. The transcription test speaks sentences through the real model
and skips itself on hardware that can't run it.
