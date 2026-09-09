# v6.21 — the same panel, on a card

v6.21 is **v6.2 with one idea changed**: the script is no longer painted onto the panel
floor. The panel became a grey shell and the script moved onto a card inside it.

Nothing about how it behaves is different. Same script, same state machine, same keys, same
scrolling, same countdown, same session summary, same docking. `research-panel.js` differs
from v6.2's by two numbers, both of which are measurements of where the new card ends. If
you want to know *why* the panel does what it does, read [`../v6.2/README.md`](../v6.2/README.md) —
all of it still applies. This file is only about what it now looks like.

Open `index.html` directly, or serve the repo and visit `/v6.21/index.html`.

Every tweak since the baseline has its own version number and git tag —
[CHANGELOG.md](CHANGELOG.md) is the list, and `git checkout v6.21.2` goes back to one.
This file describes the current state.

## Sources

| Part | Figma (file `tsSdoXbgADQZG1NBLUAkko`) |
| --- | --- |
| Notes shut | `688:34147` — paused, section 2, the bar resting on the card's floor |
| Notes open | `688:34234` — the same moment with the pad up: the card is 178px shorter |
| Bar highlight | `736:35590` — the wash under the bar when it is about to be pressed |
| First run | `740:35592` — the keyboard card, beside the panel |
| Everything else | v6.2's frames, unchanged |

Both frames are the **paused** state, which is why they show End and Resume. Everything the
two frames do not draw — idle, recording, the follow-up chips, the countdown, "almost
completed", the session summary — is v6.2's, re-anchored to the card. The first-run card is
its own frame, `740:35592`, and is described below.

## What changed from v6.2

| | v6.2 | v6.21 |
| --- | --- | --- |
| Panel | `#1d1d1d`, radius 20 | **`#2d2d2d`, radius 24** — the header's grey, not the script's |
| Script | painted on the panel | on its own **387 × 711 card** at (5, 82), `#1d1d1d`, radius 12 |
| Header | 81 tall, a hairline under it | 81 tall, **no rule** — the card's own edge is the separation |
| Section title | panel y 101 | card y 13 (**panel 95**) |
| First beat | panel y 160, 36px indent | card y 87 (**panel 169**), **27px** indent inside the card |
| Beat type | 20px / 1.4, `#e3e3e3` | 20px / **1.5**, **`#fff`** — 30px rows on the same 48px gap |
| Notes bar | a row inside a `#303030` card, floating on the script | **bare type on the shell**, under the card, in both states — y 771 shut, y 623 open |
| Notes shut | the card's drawer collapsed onto the panel floor | the **script card is cut to 765** and the bar sits below it |
| Notes open | the drawer slid up over the script | the **card is cut to 615** and the pad fills the rest |
| Notes surface | `#303030`, its own colour, with a shadow | **`#2d2d2d` on `#2d2d2d`** — invisible, so what you see is the card getting shorter |
| Notes text | x 24 in the drawer | **x 14**, first line at **y 653**, per `688:34322` |

## The one thing worth explaining

**The card is clipped, not resized.**

Figma draws two card heights: 683 with the notes away (`688:34203`, floor at 765) and 533
with the pad up (`688:34290`, floor at 615), each ending on its own rounded corners with the
notes below it on the shell. The obvious way to build that is to animate the card's height —
and it is the wrong way. The script scroller *is* the card's box. Shrink it and every
measurement the script depends on moves underneath the reader: what counts as one screenful,
how far a section can scroll, where a section comes to rest. Opening the notes would shuffle
the script.

So the card keeps one 711px box and gives up *clip* instead:

```css
.rp-card { clip-path: inset(0 0 var(--rp-card-cut, 28px) 0 round 12px); }
.rp.notes-open .rp-card { --rp-card-cut: 178px; }
```

`inset(… round 12px)` rounds the cut edge as well, so the card ends on the corners Figma
gives it either way. The box, the scroller and every number inside it never move. Only what
you can see of the script changes — which is the truth about what opening a notepad does.

The pad below is nothing you can see: `#2d2d2d` on a `#2d2d2d` shell, no shadow, no border.
What reads as "the drawer opening" is the script card getting shorter.

## The other things worth explaining

**The bar is one row in two places.** Same height, same contents, same x across the panel in
both states — chevron at 12, label at 30, Take Quote ending at 349, the transcript pill at
385. Only the y differs, and that is the block's rather than the row's, so nothing inside the
bar moves sideways when the pad opens. 146px between the two, on the same 420ms curve the
card's cut travels on. What does change is the glyph: `724:35565`'s chevron becomes
`724:35574`'s cross, which the two frames now draw explicitly.

**Two fades, both ending on an edge.** The script dissolves under the section title on the
way up and into the card's own floor on the way down; neither is allowed to paint the card's
`#1d1d1d` onto the shell's `#2d2d2d`. The bottom fade lives *in* the card and is pinned to
the cut — `bottom: var(--rp-card-cut)` — so it is over the script at 765 with the bar away
and at 615 with the pad up without having to know which.

**The top fade is 150px, not the frame's 94.52.** `688:34309` is a 398 × 94.52 bitmap pinned
to the card's ceiling. At that height the ramp has to fall to nothing in the 44px under the
title, and a line coming up through it steps rather than dissolves. 150 gives it 99px to do
that in, re-anchored to the card's top instead of the panel's. It is **solid** through the
title's foot rather than v6.2's 88% — see
[`v6.21.12`](CHANGELOG.md#v62112--the-fades-stop-leaking).

**Both fades are longer than the thing they have to hide.** A ramp shorter than a line of
script cannot dissolve one: the line enters at nearly full strength and meets the edge before
the ramp has done anything. The bottom is 84px — two and a bit lines — and solid 32px clear
of the card's floor.

**Every offset inside the card gives a pixel back.** Figma measures a frame's children from
the frame edge; CSS measures them from the padding box, which is inside the card's 1px
border and the panel's own 0.5px one. So the card sits at `left: 4.5px; top: 81.5px` and each
of its children is one less than the frame says — the section bar at 12 for 13, the body's
padding at 86 for 87, the beats' indent at 26 for 27. The measurements below are what came
out the other side.

**The countdown belongs to the notes bar, not to the frame.** `688:34147` has nothing at the
bottom of the script, so v6.2's y 741.6 carried over — and it was wrong three ways: 1.6px
*inside* the collapsed bar at 758, gone entirely once the pad opens and cuts the card at 615,
and under the drawer's fade, which washed the label to the grey of the script beneath it. It
now stands on the panel above that fade, 14px over wherever the bar is. The drawer's fade is
front-loaded to match — same envelope, so `readPad` is still 92, but solid by two thirds
instead of only at the bar, which is what gives the row ground.

**The transcript box is not in either frame.** Its *toggle* now is — `724:35553`, the pill
beside Take Quote with the caption mark in it — but what the pill opens is v6.2's, rebuilt as
a conversation in [`v6.21.4`](CHANGELOG.md#v6214--the-transcript-reads-as-a-conversation):
bubbles rather than name-prefixed paragraphs, because side and colour give you speaker and
content in one pass and a name in bold makes you read the thing you least need first.

**The first run is a seven-step walk beside the panel, not a card over it.** A card on a
scrim can only be read; one next to the thing it describes can be worked against. So there is
no scrim, no `aria-modal`, and clicking the panel does not dismiss it — pressing **N** and
**Escape** while the card is still on screen is the point of it.

Each step points at one thing, says one thing about it, and where a key belongs to that thing,
shows the key. `740:35592`'s single list is split across the steps that earn it.

The card is **`live-participant-testing`'s tour card** — 268 wide, 14px radius, a notch that
makes it point rather than float, and a ring drawn round whatever it names. What is not taken
is that build's scrim: it punches a hole in 55% black and swallows the pointer, and its own
comment names the trade — *"you can read about a control, not try it"*. This walk is built the
other way round, so nothing is dimmed and nothing is blocked, and the ring does the pointing
the hole was doing there.

A target inside the panel is anchored to the **panel's** edge rather than its own, or at 268
the card would stand on the script it is talking about.

| # | Points at | About |
| --- | --- | --- |
| 1 | The section title | The script, a section at a time |
| 2 | The question list | Asked dim, unasked lit, covered dim too |
| 3 | The live question + the participant | Probes, in both places — the chips animate in |
| 4 | The header | Recording starts; Ria notes everything · `↵` |
| 5 | The Pause button | Stop when it turns sensitive · `Ctrl / ⌘P` |
| 6 | The notes bar | The pad is still yours · `N` `Esc` `Space Space` |
| 7 | — | Sign off · **Got it** |

**The panel rehearses while the walk runs.** Steps 2–6 stand it on Section 2 with beat 1
spent, beat 2 live and beat 4 covered — which is not drawn, it is the real `paint()` with the
real `covers` list, so all three things the cards claim are true on screen. Step 3 runs the
actual follow-up code path with the script's own chips. `previewExit` puts every one of those
back, the clock included: run the walk six steps deep and the real session would otherwise
open at 00:40 having recorded nothing.

**Every key on the card works except one.** `Cmd/Ctrl+P` pauses and resumes the *rehearsal*,
which is why steps 5 and 6 say **Try the shortcuts out** above their caps — a step that invites
you to press a key has to answer when you do, and `previewExit` puts the mode and the clock
back either way. `↵` is the exception and stays held: it is the one that starts something real,
and you cannot take that back and press it again to see what it did.

**One thing is said after the walk, not in it.** The panel can be dragged and docked to either
edge, and that is the one affordance a coach mark cannot point at — the pointing gets in the
way of the gesture. So **Got it** leaves a line in the air above the panel, *Drag and dock the
script on the left or right*, and it goes on the first pull of the header. **Skip** does not
raise it: a researcher who skipped the walk has said they do not want to be taught, and one
more hint after that is not listening.

**Escape is off the card's dismiss list** for the same reason: pressed there it should close
the notepad you just opened with **N**, not put the lesson away mid-sentence. **Got it** and
**Skip** are the ways out.

**One thing in `688:34147` is deliberately not built.** `724:35568`, a round light button
over the script named "Button - Close onboarding". It belongs to the first-run overlay, not
to the notes bar, and v6.21 already dismisses that with its own **Got it**. Worth a decision
of its own rather than smuggling in here.

## Fidelity

Measured in the browser against `688:34147` / `688:34234`, panel-relative:

| | Figma | Built |
| --- | --- | --- |
| Panel | 397 × 800, radius 24 | 397 × 800, radius 24 |
| Header | 81 tall, 20 / 12 padding, x 24 | 81, x 24.5 (the 0.5px border) |
| Script card | 5, 82, 387 × 711, radius 12 | 5 / 82 / 387 × 711 |
| Section bar | card y 13, 39 tall | panel 95, 385 × 39 |
| Section title | x 112.5, 172 wide, 18px | 111.9 / 173.2 |
| First beat | x 32, y 169, 333 wide | 32 / 169 / 333 |
| Question rows | 30 tall on a 78 pitch (20/1.5 + 48) | 30 / 78 |
| Number column | 30 | 30 |
| Clock | x 324, 49 wide | 323.5 / 49 |
| End / Resume | 235 and 294, 31 and 28.86 tall | 231.5 / 289.5, 31 / 28.86 |
| Card cut, shut | 765 | 765 |
| Card cut, open | 615 | 615 |
| Notes bar, shut | row at y 771, chevron x 12 | 769 (23 tall, same centre) / 12 |
| Notes bar, open | row at y 623, chevron x 12 | 623 / 12 |
| Take Quote | 277.2 → 349.1, 19 tall | 278.2 → 349 / 19 |
| Transcript pill | 354.1 → 385, 30.9 × 18.63 | 354 → 385 / 31 × 18.6 |
| Notepad | 6, 646, 386 × 149 | 6 / 646 / 386 × 149 |
| Note placeholder | x 14, y 653 | 14 / **648** — see below |
| Bar highlight | 6.69, 767.98, 381.98 × 27.22 | 6.69 / 767.98 / 382 × 27.21 |

Sub-pixel drift is the two borders, which Figma draws inside the frame and CSS draws around
the box.

The collapsed bar is drawn 19 tall in the frame and 23 here, on the same centre, so that one
row height serves both states and nothing inside it shifts as the pad opens.

The top fade is deliberately not at its frame value — 150px against the frame's 94.52px
bitmap — for the reason given above.

Neither is the notepad's top padding: **2 against the frame's 7**. At 7 the first line sat
15px under the bar's own text once the line box's leading was counted on top of the padding,
and the pad read as a block that happened to be below the bar rather than the thing the bar
is the header of. At 2 that gap is 10 and the two join up.

## What moved in the JavaScript

Two constants, both of them measurements of the new geometry, in `research-panel.js`:

| | v6.2 | v6.21 | what it is |
| --- | --- | --- | --- |
| `readPadOpen()` | 255 | **225** | how far up from the script's box the open cut's fade starts |
| `readPad()` shut | 92 | **75** | the same, with the notes away |
| `NOTES_ROOM_MAX` | 163 | **150** | the most extra scroll the open pad can ever ask a section for |

The fade is 48 tall and pinned to the cut in both states, so both readings are just "the cut,
less the ramp" — 765 − 48 and 615 − 48, against a body whose box ends at 792 either way.
`--rp-tail` is 95 to match, which still rests a section's last line 20px clear of the ramp.
Nothing else in the file changed. Every other measurement it takes, it takes from the DOM.

## Files

| | |
| --- | --- |
| `CHANGELOG.md` | one version number per tweak, each one a git tag |
| `index.html` | v6.2's, with the script wrapped in `.rp-card` and the version switch added |
| `viewport.css` | v6.2's, plus the switch |
| `research-panel.css` | the skin — the card, the shell, the cut, the two fades, the bar's two shapes |
| `research-panel.js` | v6.2's, less two numbers |
| `survey.html` / `survey.css` / `survey.js` | the post-session questionnaire — SUS, then NUF, then the JSON |
| `live-session.js` / `live-config.js` | the shared session — inert without `?room=` on the address |
| `assets/` | v6.2's, unchanged |

Desktop only, as with the rest of v6: below 1100px the page scrolls sideways rather than
reflowing to a phone layout.

The questionnaire is the exception: it reflows under 720px, because a form is filled in
wherever the participant happens to be sitting. It is dark, on the panel's own two greys.

## Running it with a participant

Both of you open the **same link with the same room code** on the end, and whatever one of
you does the other sees:

```
https://m9s4k.github.io/cognitive-researcher/v6.21/index.html?room=p27
```

Any code will do — one per participant is the habit worth keeping, since a room is only a
name two browsers agree on. Without `?room=` nothing is shared and the prototype behaves
exactly as it always has.

It does not send pictures of the screen. Both browsers run the prototype themselves and
`live-session.js` keeps them in step by passing along what a person did: a click, typing —
the notepad included — the shortcuts, how far the script is scrolled, and where the panel was
dragged or docked. The questionnaire is shared too, which is what makes the file land on
both machines: Finish writes `ria-P27-…json` to your downloads as well as theirs.

Two things worth knowing before a session:

- **Both open the link before either of you starts.** A click made before the other browser
  has finished connecting is not applied — the room's backlog is deliberately discarded on
  arrival, or a latecomer would have the whole session replayed at them at once.
- **Reloading is shared.** It is the one thing that cannot be mirrored, so instead of trying
  to catch up, a reload sends the other side back to the start too and you carry on
  together. Walking from the panel to the questionnaire is not a reload, and does not.

Messages go through the Firebase Realtime Database named in `live-config.js` — the same one
the mid-fi round used. Rooms are separate, so a hi-fi session and an old mid-fi one cannot
hear each other.

## After the session

`End` now ends on a door that opens. `View insights` is inert — screen 3 is still not built
— and the way on is **Next**, bottom right on the desktop rather than on the panel. It goes
to `survey.html`: the ten SUS statements, then New / Useful / Feasible, then the participant
number. Enter finishes it, and the answers come out as one file:

```
ria-P07-sus-nuf-2026-09-09.json
```

Both instruments with their questions and scales written alongside the answers, the computed
SUS score, the NUF total, the reasoning, and how long the questionnaire took. Every answer is required — a SUS with a hole in it cannot be scored. The file is kept
in `localStorage` under the P number before it is downloaded, and the thank you offers it
again, so a blocked download does not cost a session. See
[`v6.21.22`](CHANGELOG.md#v62122--what-happens-after-the-session).
