# Ria for Mac

The native version of Ria. It follows your interview script during a remote interview,
records both sides, and writes up what you heard. Nothing joins the call.

The flow follows the mid-fi prototype and the look follows [`v6.21`](../v6.21/README.md).

1. **A card** appears 15 minutes before an interview in your calendar.
2. **Your script** is suggested: the one the invite names, or the last one you used. Or find
   it by typing its name, or drop a file on the window. Word, PDF,
   Markdown, rich text and plain text all work.
3. **Review it**, meet Ria, and join the call.
4. **Research Script** stays on top of the call. Drag it by its top, or to the left or right edge to dock it.
   Questions dim as you ask them.
5. **Session complete** opens the insights, next to the transcript and the recording.

On first launch you sync the calendar you use. Ria reads Google, Outlook, Apple and other
calendars through the accounts already on your Mac, so it never sees a password. Add an
account in System Settings, Internet Accounts.

macOS doesn't let apps open files attached to a calendar invite. If the invite's text names
the script and the file is on your Mac, Ria finds it.

Still to come: scripts from OneDrive and Google Drive.

## Run it

You need macOS 26 and Xcode 26 (open Xcode once so it can finish installing).

Double-click **Run Ria.command**. It builds the app and opens it. The first launch asks for
permission to use the microphone, system audio, your calendar and your documents, and
downloads Apple's speech model.

macOS ties those permissions to one exact build, so it can ask again after the code changes.

## Claude

Add a Claude API key in Settings and Ria can spot questions answered early, suggest
follow-ups, take notes and write the insights. Without one, Ria still records, transcribes,
follows your script and keeps your notes and quotes.

## Shortcuts

Click the panel once to give it the keyboard. The call stays in front.

| | |
| --- | --- |
| ⌘P or ⌃P | Pause or resume. While recording, ⌃P works from any app |
| ⌘↵ | Resume when paused. Before the call, go to the next step |
| ↵ | Next question |
| N | Open your notes |
| Space Space | Take a quote |
| Esc | Close the transcript, then the notes |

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
| `interview.json` | the script, what was asked when, your notes and the insights |

The transcript is saved after every settled line and the audio as it arrives, so a crash
costs seconds, not the interview.

## Privacy

- **Audio** never leaves the Mac. Recording and transcription both happen on it.
- **Without a Claude key**, Ria makes no network requests of its own. macOS downloads the
  speech model from Apple.
- **With a key**, the transcript, your script and Ria's notes go to Claude as text. Your own
  notes and your calendar don't. Anthropic keeps what is sent for 30 days, so say so in your
  consent form.
- The key is kept in your Keychain.

## How it fits together

`Sources/Ria` is the windows, and `AppModel` moves between them. Everything else is in
`Sources/RiaKit`:

- **Recording:** `MicSource` and `CallSource` capture audio → one `Track` each lines it up with
  the `SessionClock` and writes the file → `LiveTranscriber` turns it into text → `Transcript`
  merges both sides in order. `InterviewSession` runs all of it.
- **The script:** `ScriptFile` opens a document → `InterviewScript` finds its sections and
  questions → `ScriptMatcher` hears them being asked → `ScriptProgress` keeps count.
- **Ria:** `NoteTaker` reads the transcript as it grows and `InsightWriter` writes it up, both
  through `Claude`. `Interview` ties the recording, the script and Ria together.

`swift test` runs the tests. The transcription test speaks sentences through the real model
and skips itself on hardware that can't run it. Set `RIA_SNAPSHOTS` to a folder to keep a
picture of every screen.
