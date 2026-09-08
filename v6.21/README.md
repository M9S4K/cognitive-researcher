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

## Switching between the two

Both builds carry a **6.2 / 6.21 switch** on the Teams title bar, top right, next to the
overflow menu. It reloads the other build at the same URL and carries the query string
across, so `?skip=call`, `?dials=1` and the rest survive the change of skin.

It is deliberately in the Teams chrome and not on the panel: it is demo furniture, not part
of what is being demonstrated, and the panel moves.

## Sources

| Part | Figma (file `tsSdoXbgADQZG1NBLUAkko`) |
| --- | --- |
| Notes shut | `688:34147` — paused, section 2, the bar resting on the card's floor |
| Notes open | `688:34234` — the same moment with the pad up: the card is 178px shorter |
| Everything else | v6.2's frames, unchanged |

Both frames are the **paused** state, which is why they show End and Resume. Everything the
two frames do not draw — idle, recording, the follow-up chips, the countdown, "almost
completed", the session summary, the first-run card — is v6.2's, re-anchored to the card.

## What changed from v6.2

| | v6.2 | v6.21 |
| --- | --- | --- |
| Panel | `#1d1d1d`, radius 20 | **`#2d2d2d`, radius 24** — the header's grey, not the script's |
| Script | painted on the panel | on its own **387 × 711 card** at (5, 82), `#1d1d1d`, radius 12 |
| Header | 81 tall, a hairline under it | 81 tall, **no rule** — the card's own edge is the separation |
| Section title | panel y 101 | card y 13 (**panel 95**) |
| First beat | panel y 160, 36px indent | card y 87 (**panel 169**), **27px** indent inside the card |
| Beat type | 20px / 1.4, `#e3e3e3` | 20px / **1.5**, **`#fff`** — 30px rows on the same 48px gap |
| Notes shut | a `#303030` card with a two-drop shadow, floating on the script | a **`#2d2d2d` strip on the card's floor** at y 758, radius 4 / 18.63, no shadow |
| Notes open | the card slid up over the script | the **script card is cut to 615** and the pad stands on the shell below it |
| Notes surface | `#303030`, its own colour | **none** — the pad *is* the shell, `#2d2d2d` on `#2d2d2d` |
| Notes text | x 24 in the drawer | **x 34**, first line at **y 651**, per `688:34322` |

## The one thing worth explaining

**The card is clipped, not resized.**

Figma draws the open state as a shorter card: 533 instead of 711, ending at 615 with its own
rounded corners, and the notes standing on the shell underneath. The obvious way to build
that is to animate the card's height — and it is the wrong way. The script scroller is the
card's own box. Shrink it and every measurement the script depends on moves underneath the
reader: what counts as one screenful, how far a section can scroll, where a section comes to
rest. Opening the notes would shuffle the script.

So the card keeps its 711 and gives up 178px of *clip* instead:

```css
.rp-card { clip-path: inset(0 0 var(--rp-card-cut, 0px) 0 round 12px); }
.rp.notes-open .rp-card { --rp-card-cut: 178px; }
```

`inset(… round 12px)` rounds the cut edge as well, so the card ends at 615 with the corners
Figma gives it. The box, the scroller and every number inside it never move. Only what you
can see of the script changes — which is the truth about what opening a notepad does.

The pad below is nothing at all: no surface, no shadow, no border. `#2d2d2d` on `#2d2d2d` is
`#2d2d2d`. What you read as "the drawer" is the card ending.

## The other things worth explaining

**The bar is one element in two shapes.** On the card's floor it is 385 wide with 8px of
padding, the `#2d2d2d` ground and the rounded foot from `688:34227`. On the shell it is 355
of bare row: no padding, no ground, because the ground is already there. Every property
between those two is animatable, so it morphs on the same 420ms curve the drawer travels on
rather than swapping.

**Two fades, both ending on an edge.** The script dissolves under the section title on the
way up and into the notes bar on the way down; neither one is allowed to paint the card's
`#1d1d1d` onto the shell's `#2d2d2d`. The bottom fade therefore ends at the bar when the pad
is shut and at the cut when it is open — 57.37px and 48px of the same ramp.

**The top fade is 150px, not the frame's 94.52.** `688:34309` is a 398 × 94.52 bitmap pinned
to the card's ceiling. At that height the ramp has to fall from 88% to nothing in the 44px
under the title, and a line coming up through it steps rather than dissolves. 150 keeps
v6.2's ramp — solid at the ceiling, 88% at the title's foot, clear 100px later — re-anchored
to the card's top instead of the panel's.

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

**The chevron still becomes a cross.** Both frames draw a `^` in both states. v6.2 turns the
two bars into a cross when the pad is open, which is a truer thing for a control that closes
what it opened, and it is behaviour rather than skin — so it stays. It is the only place the
build knowingly disagrees with these two frames.

**The transcript is not in either frame at all.** It is v6.2's, rebuilt as a conversation in
[`v6.21.4`](CHANGELOG.md#v6214--the-transcript-reads-as-a-conversation): bubbles rather than
name-prefixed paragraphs, because side and colour give you speaker and content in one pass
and a name in bold makes you read the thing you least need first. Its toggle also loses the
pill it had in the notes bar — the frames put one thing on the right of that bar, and Take
Quote is it.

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
| Notes bar, shut | 6, 758, 385 × 34.63 | 6 / 758 / 385 × 34.63 |
| Notes bar, open | 22, 624.37, 356 × 18.63 | 22.5 / 624.4 / 356 × 18.6 |
| Card cut, open | 615 | 615 |
| Note placeholder | x 34, y 651 | 34.5 / 651 |

Sub-pixel drift is the two borders, which Figma draws inside the frame and CSS draws around
the box.

Two things are deliberately **not** at their frame values, both in
[`v6.21.2`](CHANGELOG.md#v6212--the-countdown-stands-on-the-notes-bar): the countdown row,
which the frame puts 1.6px inside the collapsed notes bar, and the top fade, which the frame
draws as a 94.52px bitmap. Both are explained below.

## What moved in the JavaScript

Two constants, both of them measurements of the new geometry, in `research-panel.js`:

| | v6.2 | v6.21 | what it is |
| --- | --- | --- | --- |
| `readPadOpen()` | 255 | **226** | how far up from the script's floor the open pad's fade starts |
| `NOTES_ROOM_MAX` | 163 | **134** | the most extra scroll the open pad can ever ask a section for |

`readPad()`'s collapsed value stays at 92: the bottom fade was placed to keep it there, so a
section's `--rp-tail` of 112 still rests its last line 20px clear. Nothing else in the file
changed. Every other measurement it takes, it takes from the DOM.

## Files

| | |
| --- | --- |
| `CHANGELOG.md` | one version number per tweak, each one a git tag |
| `index.html` | v6.2's, with the script wrapped in `.rp-card` and the version switch added |
| `viewport.css` | v6.2's, plus the switch |
| `research-panel.css` | the skin — the card, the shell, the cut, the two fades, the bar's two shapes |
| `research-panel.js` | v6.2's, less two numbers |
| `assets/` | v6.2's, unchanged |

Desktop only, as with the rest of v6: below 1100px the page scrolls sideways rather than
reflowing to a phone layout.
