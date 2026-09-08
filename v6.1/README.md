# v6.1 — the floating Research Script panel

One screen, one job: the interaction of the floating tool. Everything behind it is backdrop.

Open `index.html` directly, or serve the repo and visit `/v6.1/index.html`.

## Sources

| Part | Figma (file `tsSdoXbgADQZG1NBLUAkko`) |
| --- | --- |
| Viewport | `642:27350` "Desktop Template" — black macOS menu bar over Teams full screen, dark, mid-call. Measured at 1512 × 982, but it fills the window: everything that has to move with the width is anchored to the edge or the centre it was measured against, so it still lands 1:1 at that size. |
| Panel | page `642:25878` — thirteen 397 × 800 "Main Container" frames, one per state |

## The thirteen frames, and what each one says

| # | Node | State |
| --- | --- | --- |
| 1 | `642:25880` | idle — footer bar, "Ria will take notes silently", **Start Recording** |
| 2 | `642:25954` | recording just started; the section is fresh, every beat lit |
| 3 | `642:26019` | beat 1 spent, beat 2 live |
| 4 | `642:26084` | beat 2 spent, beat 3 live |
| 5 | `642:26149` | section spent — the next-section link takes over, with a filled mark beside it |
| 6 | `642:26215` | section 2 (Warmup) arrives, fresh again |
| 7 | `642:26287` | beat 4 dim although it was never live |
| 8 | `642:26359` | Ria's follow-up chips under the live beat |
| 9 | `642:26441` | chips move on with the live beat |
| 10 | `642:26517` | notes drawer open over the script |
| 11 | `642:26593` | a longer section |
| 12 | `642:26677` | paused — **End** + **Resume**, live badge gone |
| 13 | `642:26771` | notes drawer open, chevron flipped |

## The interaction, as read off the frames

**Fixed length.** 397 × 800, always. The panel never grows; the script scrolls inside it and the
drawer rides *over* the script rather than shortening it.

**Beats.** A section is a list of beats: paragraphs in the Intro, numbered questions everywhere
else. The numbering runs straight through the whole script rather than restarting each section —
Warmup is 1–4, Daily life 5–9, Challenges 10–13, Wrap-up 14–16 — so a question has one number a
researcher can refer to. Ria locks onto one beat at a time. A spent beat drops to 10% opacity; everything still
ahead of the live one stays lit. That is why frames 3 and 4 show a single dim paragraph and then
two, rather than a moving spotlight.

**Covered beats.** Frame 7 dims "Where are you from?" without it ever going live, while the beats
after it stay lit. That is Ria marking it answered on the way through beat 1 — the repo's own
Kingston script already carries the note *"Answered on the way through Q1, which is why the
assistant skips it."* Beats carry a `covers: [...]` list for this.

**Chips.** A beat Ria has follow-ups for takes two presses: the first puts her on the question,
the second is her offering the probes. They appear under the beat — absolutely positioned, so the
72px question rhythm never shifts while she thinks — and on the call stage as a "Follow-up with:"
card 26px under the participant's avatar (Figma `651:27776`), because that is where the
researcher is actually looking. Both clear when she moves on.

**End of a section.** There is nothing under the last beat until the section is spent. Then the
countdown row appears — a 14.4px mark draining over four seconds beside "Scrolling to next
section" — and the script scrolls on by itself. No resting label, no key cap: the row *is* the
countdown. Any move cancels it; pausing freezes the mark where it stands.

This is the only thing on a clock. Everything else waits to be moved.

**Pausing** takes the live badge off the section bar and stops the session clock.
**End** returns to idle and clears the notes.

**Ria moves only when she is moved**, by one of three routes that all land on the same
`advance()`: the keyboard, the next-section link, or the cue — two invisible buttons beside the
Teams search box, so the script can be driven mid-call without a participant seeing a control
being pressed. `?dev=1` labels them while building.

The script itself is text. Nothing in it is clickable, so a stray click never moves Ria, and the
copy stays selectable.

**Your notes** is the researcher's own document, not a readout of Ria's. Ria's notes are taken
silently and never appear here; they surface later, in the Insight Doc.

The bar is opaque and rests flush on the panel floor (757→800). While idle the Start Recording
bar stands on that same ground, so the notes are simply out of sight until the session begins.
Open, it lifts to the Figma position.
Inside it is a small editor: paragraphs by default, `- ` opens a bullet list, `1. ` a numbered
one, Enter on an empty item leaves the list, and `⌘⇧8` / `⌘⇧7` toggle either. Every line is
stamped at the end of its own sentence, a size down, with the moment it was started. Blocks are built explicitly rather than
left to `contenteditable`, which otherwise produces bare text nodes and `<div>`s that a timestamp
cannot hang off.

**Take Quote** sits on the bar: it pulls in what the participant said on the beat Ria is on, as a
stamped blockquote — or an empty one to type into if nothing has been said yet — and opens the
drawer if it is shut.

**The script scrolls under its own header.** The body is masked at the top *only while content is
actually crossing it* — a section at rest sits at `scrollTop: 0`, where its first question has to
render whole. Sections keep one constant height whatever the drawer is doing.

**Reaching for the script puts the notes away.** A click on the script, or a scroll anywhere in
the panel, collapses the drawer — you cannot be writing in one and reading the other, and the
drawer stands over the script. The one exception is a scroll over the notes themselves while
they have somewhere to go.

**The scrollbar has its own gutter.** `scrollbar-gutter: stable` reserves it whether or not the
thumb is showing, and the width it takes is measured once at boot into `--rp-gutter`, which the
text column gives back out of its right padding. So a question's measure is the same 345px
whether the section scrolls or not, and the layout still lands on the Figma values — text from
x 24, ending where it always did, with the gutter beyond it.

**One section is on screen at a time**, and moving between them is a cross-fade in place on a
spring — stiffness 440, damping 34, mass 1. Both halves start together, so it reads as one
dissolve rather than a hand-off. Going forward, the section you are leaving drifts up 8px as it
goes and the one arriving drifts up into the same slot; going back, both drift down instead, so
the movement always follows the direction you asked for. Nothing travels sideways and nothing
scrolls past.

Damping ratio `34 / (2 × √440)` = **0.810** — 90% of the way in 145ms, 99% by 193ms, settled at
408ms, overshooting 1.3%. CSS has no `spring()`, so the curve is sampled into a 26-point
`linear()` accurate to 0.1%, held in `--rp-spring`. Measured in the browser:
`y 8 → 2.40 at 103ms → 0.66 at 155ms → 0.03 → −0.01 by 414ms`.

Four passes to get here, each one recorded in the CSS: 118 / 16.2 at 741ms over 22px was slow and
loose; 340 / 30 at 466ms over 14px still drifted; 600 / 38 at 337ms over 8px was snappy but sharp.
This keeps that travel and softens the attack back to the middle of the last two. Travel is
`--rp-shift` / `--rp-shift-title`, one number each if it wants tuning again.

**The section title travels with the body it names.** It is chrome — Figma `659:32143` shows the
body scrolled underneath it — but on a section change it is displaced on the same spring, 5px, in
whichever direction the body is going.

Inside a section that does not fit, the wheel is just the wheel — the browser scrolls it, and
there is nothing else in the scroller to run on into. At either end of a section a gesture is
worth one section, and that move is the cross-fade.

The gesture detection is v5.2's, from `v5.2-paper/V5.2-CHANGES.md` §14: a gesture that has
already changed section is spent, so its tail does not then scroll the section it just arrived
in; arriving at the end of a section is not the same as asking to leave it, so the gesture that
ran you into the end stops there and the next one moves on; and a gesture ends when the hand
does, not when the events do — a 90ms gap plus the shape of the deltas, because a trackpad keeps
sending for a second after the fingers lift.

**Docking.** The header carries a dotted grip. Pick it up and the panel shrinks to a thumbnail
that rides *over* two targets at the edges, the way Dia offers a split. A target arms on the
cursor being inside it, hit-tested against its own box — the panel is wider than a target and
would otherwise arm one just by overlapping it. Pull the cursor into one and it lights up; let go and the panel snaps flush to that side at `top: 168` — 16px under the
Teams meeting toolbar, so the whole of Teams' own chrome stays reachable — squaring off the
corners that meet the screen edge. Drop it anywhere else and it stays where you put it.

## Controls

| | |
| --- | --- |
| `↵` | Start recording, then move Ria on |
| `Space` | Start, pause, resume |
| `N` | Open the notes drawer · `Esc` closes it |
| the cue | Two invisible buttons beside the Teams search box — forward and back |
| drag the header | Move the panel, or dock it to an edge |

No arrow keys: they belong to the page, and macOS binds `Ctrl →` to Mission Control anyway, so
the design's `Ctrl →` key cap could never have worked. The caps read `Ctrl ↵`, which does.

`?rec=1` starts recording, `?sec=3` opens on a section, `?notes=1` opens the drawer.

## Fidelity

Measured in the browser against the Figma frames, panel-relative:

| | Figma | Built |
| --- | --- | --- |
| Panel | 397 × 800, radius 20 | 397 × 800, radius 20 |
| Header | 52 tall, title at x 24 | 52, x 24.5 (the 0.5px border) |
| Section bar | y 52, 398 × 31 | y 52.5, 398 × 31 |
| Body | first beat at y 114.25 | 114.25 |
| Intro prose | block 424 tall, para 1 = 120 | 424 / 120 |
| Question rows | 24 tall on a 72 pitch | 24 / 72 |
| Chips | y 285.35, x 49 | 285.25 / 49.5 |
| Next link (intro) | x 24.52, y 554.5 | 24.5 / 554.5 |
| Next link (questions) | y 390.25 | 390.25 |
| Notes open | y 497, 398 × 309; fade 61.508; head 43; body 198.492 | 496.5 / 309 / 61.51 / 43 / 198.49 |
| Notes collapsed | y 632 | 631.5 |
| Footer | y 738.7, 61.3 tall | 738.41 / 61.09 |

Sub-pixel drift is the 0.5px border, which Figma draws inside the frame and CSS draws outside.

## Judgement calls

- **Where the panel sits.** No Figma frame composites the panel onto the viewport. Its shadow
  falls to the *right* (101 → 4px, all at x+), so it belongs on the left. It is placed at
  `left: 97px` — clear of the 73px Teams app rail — and `top: 108px`, which centres 800 in the
  948px band under the menu bar. Both are one line each at the top of `research-panel.css`.
- **Section bar type size.** Frames 1–5 set it at 12px in a 27px bar; frames 6–13 set it at
  14px in a 31px bar. Taken as the designer growing it mid-way, so the later value is used
  throughout. The body still starts at 114.25 either way, as in both frames.
- **Copy.** Sections 1 and 2 are the frames verbatim. Frame 11's list repeats its last question
  twice, so sections 3–5 use the Kingston interview script already in
  `v5.2-paper/research-toolbar.js`, kept in the same shape. The mock's note text is placeholder
  ("chekcing", a name from another study) — the real notes from that script are used instead.
- **The notes fade** is a flat `#1c1c1c` alpha ramp in the export, so it is drawn in CSS rather
  than shipped as a PNG.
- **The panel pins its own scroll to zero.** It is `overflow: hidden`, which is still scrollable
  programmatically — and the browser scrolls it whenever focus lands on something outside its
  visible area. Focusing the notes editor while the drawer is collapsed (so the editor sits below
  the floor) scrolled the panel by the height of what was hidden, taking the header off the top of
  it. Only `.rp-body` and the notes document scroll; a listener on the panel snaps it back.
- **The shadow.** Figma leans the whole stack to the right (101 → 4px, every offset x+), which
  only works with the panel pinned to the left edge. It docks either side now, so the shadow is
  centred and softened — ambient below, contact close in — and swings to the outside edge when
  the panel is docked.
- **Frames `659:32143` / `659:32236` are also a design change** — the section title centred
  between rules, the live badge moved up into the header above the title — which is deliberately
  not built here. Only the movement they describe is.
- **The pulse.** One slow ring every 2.6s with the core breathing against it. Figma draws three
  static discs; this is the smallest motion that reads as *live* across a room without becoming
  the loudest thing on the panel.
- **Advancing.** The frames show the states but not what moves between them. Nothing here moves
  on its own: every state change traces back to a key press, the cue, or a click.
- **Frame 5's label.** The frame reads "Scrolling to next section" because it was mid-countdown.
  With no timer, nothing is scrolling, so the label stays "Scroll to next section" and the armed
  state is carried by weight and the filled mark instead.
- **Six contrast values differ from Figma.** Each one is marked in `research-panel.css` with the
  Figma value and both measurements — the next-section label (2.0:1 → 4.5:1), the key caps
  (2.1 → 4.6), Ria's chips (2.8 → 4.5), the note stamps (2.6 → 4.6), the note placeholder
  (3.0 → 4.6). All of them were unreadable text, not decoration. Revert any one by putting the
  Figma value back on the line above the comment. The 10% "spent beat" is left exactly as
  designed — it means *finished*, not *unreadable* — but hovering or focusing one brings it to
  60% so a question can be re-read before you click back to it.

## Files

| | |
| --- | --- |
| `index.html` | markup for both the viewport and the panel |
| `viewport.css` | menu bar + Teams, full screen, dark |
| `research-panel.css` | the panel — every Figma value, to 3dp |
| `research-panel.js` | script data and the state machine |
| `assets/` | pause / end / resume / chevron exported from Figma; the Teams icon set from v6, recoloured for dark |

Desktop only, as with the rest of v6: below 1100px the page scrolls sideways rather than
reflowing to a phone layout. Above that it is a real responsive desktop — the Teams chrome
reflows with the window, and only the panel holds its shape, scaling as one unit on a window too
short to hold its 800px.
