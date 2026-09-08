# v6.2 — the floating Research Script panel

One screen, one job: the interaction of the floating tool. Everything behind it is backdrop.

Open `index.html` directly, or serve the repo and visit `/v6.2/index.html`.

**There is a second skin.** [v6.21](../v6.21/README.md) is this panel with the script moved
onto a card inside a grey shell, built from Figma `688:34147` / `688:34234`. It behaves
identically — the two builds differ by a stylesheet and two numbers. The **6.2 / 6.21 switch**
on the Teams title bar, top right, flips between them and carries the query string across.

**v6.2 is v6.1's behaviour under a new script design.** Nothing about how Ria moves changed; the
chrome around her did. The behavioural notes below still describe what is built — see
`../v6.1/README.md` for the reasoning behind each of those decisions.

## Sources

| Part | Figma (file `tsSdoXbgADQZG1NBLUAkko`) |
| --- | --- |
| Viewport | `642:27350` "Desktop Template" — black macOS menu bar over Teams full screen, dark, mid-call. Measured at 1512 × 982, but it fills the window. |
| Panel | six 397 × 800 frames, one per state |

## The six frames

| # | Node | State |
| --- | --- | --- |
| 1 | `657:31295` | idle — **Start Recording** in the header, "Always ask for consent" under it |
| 2 | `667:32436` | recording — the badge moves into the header above the title, **Pause** on the right |
| 3 | `667:32521` | paragraph 1 dimmed |
| 4 | `667:32719` | paragraph 2 dimmed, scrolled to the last line — the script passes under the section title |
| 5 | `667:32785` | section spent — "Scrolling to next section" and a mark draining over three seconds |
| 6 | `667:32858` | Section 2 - Warm up |

## What changed from v6.1

| | v6.1 | v6.2 |
| --- | --- | --- |
| Header | 52 tall, title only | **81** — the recording badge sits above the title, and Start Recording moved up out of the footer |
| Start | green bar across the panel floor | a pill in the header: `#00823a` on `#c3ffde`, radius 26, with "Always ask for consent" beneath it |
| Recording badge | a pulsing dot in the section bar | a `#6DFF8A` three-bar meter beside "RIA IS TAKING NOTES", above the title |
| Section title | left-aligned bar, "Warmup · Sec 2 of 5" | centred between two rules, "Section 2 - Warm up", 18px `#d3d3d3` at y 101 |
| Script | 16px from y 114.25, 24px indent | **20px/1.4** from **y 160**, **36px** indent, 334 wide, 48 between beats |
| Notes bar | two rows, a separate footer above it | one row at y 763: chevron + "Your notes" left, **Take Quote** right; no footer at all |
| Countdown | four seconds, at the end of the section | **three**, bottom-centred chrome at y 741.6, only on screen while it runs |
| Notepad | 309 tall | **206** — two thirds of it |
| Notes chevron | a chevron that flips | two bars that slide together into a **cross** |
| Grip | a CSS dot grid | v5.2's own `assets/handle.svg` |

The script passing *under* the section title is the point of frames 4 and 5: the title is chrome,
and the text dissolves as it rises rather than being cut against an edge. That needs the body to
start at y 81, behind the title, with 79px of padding putting the first beat back at Figma's 160 —
clipping it at the body's own top edge is what made the title look like it sat on a solid block.
The fade over it is solid where it meets the header, still 88% behind the title so a ghost of the
line shows through, and clear by y 240. It only appears once the body has actually scrolled.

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

**A section remembers how far it got.** `beatIx` only describes the section you are standing in, so
on its own it cannot say what a section you scrolled away from looked like — every question came up
lit again on the way back, as though it had never been asked. `spent[si]` is the high-water mark
per section, and `paint()` uses the live beat where there is one and that mark everywhere else.

It also fixes a quieter lie: everything behind the current section used to be drawn as done. Skip a
section without answering it and it now stays lit, which is the truth about it.

**Chips.** A beat Ria has follow-ups for takes two presses: the first puts her on the question,
the second is her offering the probes. They appear under the beat — absolutely positioned, so the
72px question rhythm never shifts while she thinks — and on the call stage under the participant's
avatar, because that is where the researcher is actually looking. Both clear when she moves on.

The stage version has no card any more (Figma `688:34752`): the `#929292` label and the `#272727`
chips sit straight on the call, and the five-stop shadow moved off the container onto the chip row
— one shadow under the group rather than two overlapping ones.

**"Almost completed."** Figma `688:34761`: a `#939393` line naming the section over a `#292929`
pill offering the next one, and along the bottom of that pill a 24 × 1.083 stroke at half strength
*growing* from the left edge to the pill's full width over eight seconds. A progress bar, not a
mark travelling along a track: the length is how much of the offer is left, readable at a glance
rather than only in motion. When it reaches the far side the cue goes with it.

Scaled rather than widened — `scaleX` is composited, and a width animation on a child would
relayout the button eight seconds running.

**It sits at `bottom: 0`, not the frame's `-1px`.** `overflow: hidden` clips to the padding box, so
at `-1px` the 1.083px bar sat a pixel below its own clip with 0.04px showing, and ran the full
eight seconds where nobody could see it. Measured after: 2% → 17% → 32% → 47% → 61% → 76% of the
167px pill, linear.

Both lines name the section being *offered*, as the frame draws it — the cue is Ria saying she has
already heard most of what Section 4 was going to ask, not that you are nearly through the one you
are standing in. That is the same trick as `covers`, one level up.

It rides on a three-beat sequence in Section 3, which is the whole point of the cue:

| | |
| --- | --- |
| Q5 | offers `studio days?`, and its answer `covers: [3]` — so **Q8 dims** the moment Q5 is spent, because he has already said it |
| Q6 | offers `what gets dropped?` and `weekends too?` |
| after Q6 | the cue arrives: *Section 4 - Challenges almost completed* |

`CUE_AFTER_Q` is the one number that moves it.

Both cues live in one `.stage-cues` column, so neither has to know whether the other is up.

**End of a section.** There is nothing under the last beat until the section is spent. Then the
countdown row appears — a 14.4px mark *filling* over three seconds beside "Scrolling to next
section" — and the script scrolls on by itself. It fills rather than empties: the mark is how much
of the wait is done, so it grows towards the thing about to happen rather than eating itself down
to nothing. No resting label, no key cap: the row *is* the countdown. Any move cancels it; pausing
freezes the mark where it stands.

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
one, Enter on an empty item leaves the list, `⌘⇧8` / `⌘⇧7` toggle either, and Backspace at the
head of an item takes that item out of the list keeping whatever is written in it — the browser's
own answer there is to merge the item into the line above, which is why opening a list and
changing your mind used to throw you back onto the previous note. An item in the middle of a list
splits it and stands between the halves. Backspace at the head of the first paragraph does
nothing rather than eating the block. Every line is
stamped at the end of its own sentence, a size down, with the moment it was started. Blocks are built explicitly rather than
left to `contenteditable`, which otherwise produces bare text nodes and `<div>`s that a timestamp
cannot hang off.

**The live transcript.** A toggle beside Take Quote — three bars that stand at unequal heights
while it is on, the badge's meter at a smaller size — opens a 232 × 168 box just above the notes
bar. It is small on purpose: a transcript you can comfortably read is a transcript you read
*instead of the participant*, which is the opposite of what the panel is for. Three or four lines,
newest at the bottom, and it scrolls itself.

Ria transcribes whether or not you are watching, so the record is kept from the moment recording
starts and opening the box shows what is already there rather than beginning from nothing. What
goes in it is what actually happened: the question Ria put you on, and the answer the script holds
for it — the same `quote` Take Quote pulls from, nothing invented.

It hangs off the notes drawer rather than the panel, so it rides up with the pad and stays the
same 13px above the bar in either state. Only the newest line is at full strength; the older ones
are there to show it is running, not to be read back.

**Take Quote** sits on the bar: it pulls in what the participant said on the beat Ria is on, as a
stamped blockquote — or an empty one to type into if nothing has been said yet — and opens the
drawer if it is shut.

The stamps run at 36% white, quieter than the sentence they date but still 3.1:1 on the card —
they are a small piece of text you sometimes need to read back, not a rule.

**The badge says what Ria is doing, so a pause changes it.** "Ria is taking notes" becomes "Ria is
Paused", and the meter is *replaced* by the `#D2D2D2` pause mark rather than dimmed — a stopped
level meter still reads as a level meter. Only ending the session takes the badge away. Leaving it
reading "taking notes" while nothing is being recorded was the one thing in the panel that would
have been a lie.

**The header is one layout with three states, not three layouts.** Figma `688:33777` idle,
`688:33669` recording and `688:33374` paused differ in what is *on* the header, not in how it is
built, so everything that persists between them moves, everything new fades and rises in, and
everything leaving fades out — shorter, and with no travel of its own, because an exit should be
softer than the enter it answers.

All of it runs on transitions rather than keyframes, so a mode change caught mid-flight retargets
instead of finishing the old one and starting again. Caught 120ms into a pause, the pill measured
82.16px and went back to 79 from there rather than snapping.

| | |
| --- | --- |
| Badge | collapses to `height: 0` with `margin-bottom: -8px` when idle, handing the column its gap back — `688:33777` centres the title alone, so the title has to ride up. It travels 61.5 → 80.7 with the row, never jumps. |
| Meter ⇄ pause mark | one 9 × 11 slot, both icons always in the DOM, cross-faded on better-ui's icon recipe exactly: opacity 0→1, scale 0.25→1, blur 4px→0, `cubic-bezier(0.2, 0, 0, 1)`. |
| Start Recording ⇄ session | stacked in one grid cell, so the header's right edge is fixed and they cross-fade in place rather than one collapsing and the other appearing where it was. |
| Pause ⇄ Resume | Figma draws both as the same `#444` shape in the same slot, so it *is* one shape — the pill carries the background and only its contents cross-fade. Its width is a thing that changes (79 → 83), not a thing that swaps. |
| End | `688:33713` draws it at zero opacity during recording rather than removing it, so pausing does not shove the pill sideways. It is `visibility: hidden` there too — Figma's `opacity-0` is a layout device, and a control you cannot see must not be clickable or tabbable. |

Enters wait 90ms for the exit to be most of the way gone; better-ui stages an infrequent entrance
rather than crossing it.

**The two columns are built the same way.** The clock keeps the badge's line, the controls keep
the title's — same two rows, same 8px between them, nothing nudged, which is why they stay
aligned when a font or a line-height moves. The controls row is 29px and an End button is 31px,
so it overhangs; that is the point, or the row would grow to fit the button and drag the clock off
the badge's line. The clock carries the pill's own 9px inset, which is what puts the two right
edges on one line.

**Pause is quieter than Resume, by design.** `688:33720` gives Pause an 8.379px glyph and a label
both at 81% white; `688:33425` gives Resume a full 12px green glyph and full white. Resume is the
thing you want when the session is stopped; Pause is not.

Elapsed time runs in the same monospace as the note stamps, tabular so the row does not twitch as
the digits change width, and ticks twice a second for a display that only shows seconds — on a
whole-second interval the drift eventually eats a digit. It is `role="timer"` with
`aria-live="off"`: readable on demand, never announced, because a clock that spoke every second
would bury Ria.

**The script scrolls under its own header.** The body is masked at the top *only while content is
actually crossing it* — a section at rest sits at `scrollTop: 0`, where its first question has to
render whole. Sections keep one constant height whatever the drawer is doing.

**Where a section comes to rest.** Scrolled to its end, the last line stops 20px above the top of
the notes fade rather than against it — 112px of tail inside the section for the collapsed pad,
and 163px more on the body when the pad is open, which is exactly what the pad takes and no more.
The tail lives inside the section's `min-height` rather than on top of it, so a section that fits
is exactly one screenful and does not scroll at all.

A screenful is the body's height *less its own top padding*, which is the part of it hidden behind
the section title at rest. Measuring the whole box counted that padding twice: every section,
however short, then overflowed by 79px, so four of the five showed a thumb and a screen of nothing
to scroll into. It also broke the rule underneath it — the tail is what decides whether a section
is worth scrolling through at all, and a phantom 79px is not a tail.

**The open pad only asks for the room it actually takes.** How much a section has to be able to
scroll under the open drawer is a question about *that section*: only the part of it the pad
covers needs to come out from under. `fitNotesRoom()` measures where the last line comes to rest
and asks for the difference, capped at 163 and floored at nothing — so a question list you can
read whole above the open pad does not scroll, and does not grow a scrollbar for the privilege.
Only two of the five sections need any room at all, and section 1 needs 143 of the 163.

**The caret stays on screen as the pad fills.** The browser will not scroll a `contenteditable`'s
own scroller for you, so the editor measures the caret's client rect — not the block's, which is
in the wrong place on a wrapped line — and nudges the pad to keep it inside.

**The notes card paints its own surface.** Collapsed, the body inside it is at `opacity: 0`, so
without a background on the card the panel's own `#1d1d1d` showed through the few pixels between
the bar and the floor and read as a margin under it.

**The thumb only exists while you are using it.** A section that overflows by 30px would otherwise
flash a scrollbar the instant the wheel moved, which reads as something appearing rather than
something responding. It fades in over 260ms on the first scroll event and back out 750ms after
the last one. The gutter stays reserved either way, so nothing reflows.

**Clicking into the script puts the notes away; scrolling does not.** Reading on with the pad
open is something you do *while* thinking about what to write, so the wheel leaves it alone and
the body keeps enough room after the last beat to scroll the end of a section clear of the open
pad. Anywhere on the notes bar opens it, not just the words — so the whole bar is what lifts
under the cursor, and only while it is shut. Open, the bar is a heading with its own controls and
clicking it does nothing; a highlight there would be an offer it cannot keep.

**The fade above the drawer is a dismiss surface, but only while the drawer is open.** Open, it is
the drawer's own shoulder and clicking it puts the drawer away. Shut, it is decoration lying over
the script, and `pointer-events: none` lets a click reach the line underneath it rather than
being eaten by a gradient.

**The scrollbar has its own gutter.** `scrollbar-gutter: stable` reserves it whether or not the
thumb is showing, and the width it takes is measured once at boot into `--rp-gutter`, which the
text column gives back out of its right padding. So a question's measure is the same 345px
whether the section scrolls or not, and the layout still lands on the Figma values — text from
x 24, ending where it always did, with the gutter beyond it.

**One section is on screen at a time**, and moving between them is a cross-fade in place. Going
forward, the section you are leaving drifts up 8px as it goes and the one arriving drifts up into
the same slot; going back, both drift down instead.

**The movement is sprung; the fade is not.** Two animations, not one:

| | curve | over |
| --- | --- | --- |
| `translateY` | spring 100 / 17 / 1 — damping ratio 0.850, 0.6% overshoot | 876ms |
| `opacity` | `cubic-bezier(0.33, 0, 0.2, 1)` | 460ms |

Springing opacity is what made this feel rough. An overshoot pushes it past 1 and back, the
browser clamps it, and a clamp in the middle of a cross-fade is a visible hitch. Splitting them
gives the speed and the smoothness at once: the fade is over in 460ms while the position keeps
settling behind it. Traced in the browser, opacity climbs `0 → 0.581 at 193ms → 1.000 at 483ms`
and never reverses, while y runs `8 → 3.66 at 193ms → 0.41 at 387ms → −0.04 → 0`.

Six passes are recorded in the CSS, ending at 118 / 16.2 (0.746, 733ms, 3% overshoot) and then
softening from there: most of what read as sharp was the bounce at the end, not the speed. Both
halves carry `will-change: opacity, transform`, without which 20px text is re-rasterised by the
CPU every frame.

## Tuning it — `?dials=1`

`motion-dials.js` mounts a DialKit panel over the prototype. It is loaded only for `?dials=1`, so
the shipped page fetches none of it.

| Control | Writes | What it is |
| --- | --- | --- |
| Section → Move | `--rp-spring`, `--rp-spring-ms` | the cross-fade's displacement |
| Section → Fade | `--rp-fade`, `--rp-fade-ms` | its opacity, separately |
| Travel, Title travel | `--rp-shift`, `--rp-shift-title` | how far each half drifts |
| Scroll → Range | `--rp-tail` | the blank a section carries past its last line — and so the overflow below which a section counts as fitting |
| Scroll → Snap Ms | `--rp-snap-ms` | how long the panel takes to bring a live beat into view |
| Scroll → Snappiness | `--rp-snap` | the shape of that move: 1 drifts, 3 leaves at speed and coasts in, 5 is gone before you saw it go |
| Scroll → Lead | `--rp-reveal-lead` | how far past the notes pad a revealed beat rests |
| Scroll → Gesture Gap | `--rp-gesture-gap` | how long a gesture stays one gesture |
| Scroll → Band, Band Hold | `--rp-band`, `--rp-band-hold` | how far and how long you have to push at the end of a section before it goes |
| Scroll → Band Pull, Band Back | `--rp-band-pull`, `--rp-band-back` | how far the script stretches while you push, and how long it takes to spring back |
| Countdown | `--rp-arm-ms` | the drain before the script scrolls on |

Move is a real spring control — stiffness, damping, mass, with DialKit drawing the curve. CSS has
no `spring()`, so the panel re-solves the damped-oscillator displacement on every change, thins it
to the points that actually bend, and writes a fresh `linear()`. Changing only a duration would
otherwise leave the curve behind. **Copy CSS** hands back a `:root` block to paste into
`research-panel.css`.

Only the Section dials replay the transition. The Scroll dials show themselves on your next
gesture — having the panel jump a section under you while you drag a slider is the opposite of
useful — and `research-panel.js` reads all five at the moment it uses them, so nothing needs a
reload.

**DialKit's easing control measures duration in seconds** — its own default is `0.3` and the
slider caps at 2 — while the stylesheet is written in milliseconds. Passing `460` straight in put
the Fade dial past the end of its own range: dragging it snapped to `1.65`, which was then written
back out as `--rp-fade-ms: 2ms` and turned the cross-fade into a cut. The dial converts both ways
now, and the persistence key is versioned so a store written before the fix cannot restore `460`
as 460 seconds.

The stylesheet is the source of truth for where the dials start — the panel never invents a
default. `window.riaDials` is there for scripting from the console.

v5.2's dials needed Vue, because DialKit 1.x only shipped framework bindings. DialKit 2 has a
`vanilla` entry, so this is plain ES modules from esm.sh: no Vue, no importmap, no build step.

**The section title travels with the body it names.** It is chrome — Figma `659:32143` shows the
body scrolled underneath it — but on a section change it is displaced on the same spring, 3px, in
whichever direction the body is going. The body drifts 5px. Both are deliberately small: the move
is there to say which way the script went, not to carry the text across the panel.

**The section that leaves is held where the reader left it.** It goes `position: absolute` at the
top of the document while the scroller resets to zero, so unless it is pulled back by exactly the
distance that was scrolled away it jumps *down* by that much on the first frame of its own fade —
128px at the end of a long section, under a 5px drift. That jump was the jitter, and no easing
curve could have hidden it: it is a layout change dressed as an animation, and the fix is one line
of `top`, not a slower spring.

Inside a section that does not fit, the wheel is just the wheel — the browser scrolls it, and
there is nothing else in the scroller to run on into. At either end of a section a gesture is
worth one section, and that move is the cross-fade.

**The stretch carries into the move.** When the band lets go, the pull cannot simply stay — it
lives on the document, which the arriving section is inside too. But zeroing it and *then*
starting the cross-fade is two movements where the hand made one, and that is what read as
bouncing and then scrolling. So the leaving section takes the stretch with it, folded into the
same `top` that already holds it where the reader left it, and the document's pull goes to zero in
the same frame. Measured at the handover: the leaving section is at y 130.4 before and 130.3
after. Nothing moves; the section just carries on from where it was pulled to.

**The end of a section gives before it goes.** Running into it used to hand you the next section
on the first event of the next gesture, which read as the panel deciding rather than you. Now the
script stretches under the push — asymptotically, `band / (band + trigger)`, so the first shove
moves it most and it never runs past `--rp-band-pull` however hard you shove — and lets go only
once you have pushed both far enough (60px of wheel) *and* long enough (140ms). Two conditions,
because either alone favours one device: a trackpad sends a dozen small deltas in the time a mouse
sends one notch of 100, so distance alone lets a single notch straight through and time alone lets
a flick through. Stop short and it springs back over 320ms, having said "that is the end" without
taking you anywhere you did not ask to go. The first section's top and the last one's end stretch
too, and never let go — which is the same sentence, said about the script.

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

## First run — `?tips=1`

Nearly everything the panel does is on a key, and none of the keys are written anywhere on it. So
a card says it once, over the panel, on the very first load: the four shortcuts, and that the
header is a handle you can drag to either edge to dock the panel there. `Got it`, `Esc` or a click
anywhere off the card dismisses it, and `localStorage` remembers. `?tips=1` brings it back.

The key chips are the same shape the follow-up chips are, so a key looks like a key wherever it
appears.

## Controls

| | |
| --- | --- |
| `↵` | Start recording, then move Ria on |
| `⌘P` / `Ctrl P` | Pause, and resume — one key for the transport · `⌘↵` also resumes |
| `Space Space` | Take a quote, without opening the pad |
| `N` | Open the notes drawer · `Esc` closes it |
| the meter button | Beside Take Quote — shows the live transcript |
| the cue | Two invisible buttons beside the Teams search box — forward and back |
| drag the header | Move the panel, or dock it to an edge |

`⌘P` stops what is running and starts what is stopped, so there is no
remembering which of the two states you are in. `⌘↵` stays as an explicit resume for anyone who
reaches for it.

**Space is the quote gesture, not the transport.** It used to pause and resume, but a single tap
that also paused would fire on the way to every double, so the transport moved to `⌘P` / `⌘↵` and
space became the double-tap. Two taps inside 400ms — long enough to be comfortable, short enough
that two sentences apart never counts. Held down it is one press, not forty.

The transport pair works while you are writing a note as well, since stopping the session is
something you may well want mid-sentence; the quote gesture does not, because a space in the pad
is a space. `⌘P` is the browser's print, so it has to be taken, and the `!shiftKey` guard keeps it
clear of the editor's own `⌘⇧7` / `⌘⇧8`.

**A quote taken by keyboard leaves the pad shut.** It would otherwise pull the drawer open over
the script you were reading when you took it. Confirmation is a small "Quote taken" above the Take
Quote button instead — it lives outside the notes card, which clips, and rides with the drawer so
it is in the same place either way. It arrives in 220ms with a 4px rise and the blur coming off,
and leaves over 520ms with no travel at all: an exit should be softer than the enter it answers.
Pressing the button keeps the old behaviour, because a press is its own confirmation and the pad
opens to show the quote landing.

No arrow keys: they belong to the page, and macOS binds `Ctrl →` to Mission Control anyway, so
the design's `Ctrl →` key cap could never have worked. The caps read `Ctrl ↵`, which does.

`?rec=1` starts recording, `?sec=3` opens on a section, `?notes=1` opens the drawer.

## Session complete — Figma `707:35170`

End does not put the panel back to idle; it hands over to a completion screen, which is where the
session's own numbers live. Idle comes back from there.

It is a whole-panel takeover, not a card on top of one: the header, section bar, script, countdown
row and notes drawer all leave, and the panel keeps its own 397 × 800 and its own `#2d2d2d`. What
changes is the contents, not the object.

**The numbers are the frame's, and they roll in.** 24 Insights, 16/16 Questions with `+8 probes`
under it, 30:49 Duration — the figures the screen is drawn around, not whatever the last two
minutes of clicking happened to produce. This is the one screen meant to show a *finished*
session; reporting a half-walked script on it would undercut the only thing it is for. They live
in one `DONE` object at the top of the end-of-session block.

Each count runs up to its value over 900ms on an ease-out, starting at 380ms — just after the
metrics chunk begins its own entrance, so they are already moving by the time you can read them.
Ease-out because a tally should run at the number you cannot read and settle into the one you can.
Traced: held at 0 through the entrance, 3 → 9 → 15 → 18 → 21 → 23, landing on 24 / 16 / 30:49 at
about 1.3s. Duration counts in whole seconds, so the minutes climb 00 → 30 with them.

Driven on a timer rather than `requestAnimationFrame`, for the same reason `landOn` is: rAF does
not run in a background tab, and a roll that never finished would leave a zero on the screen.
Leaving mid-roll cancels it, and `prefers-reduced-motion` writes the final values straight out.

`+8 probes` is out of flow — `position: absolute` under the Questions label — so the three big
numbers keep one line and the metrics row stays the 83px the frame gives it. In flow it would make
its own column taller and lift the other two off the row. It runs at 42% white, lighter than the
label it hangs under, because it is a footnote to the count rather than a fourth metric.

The screen carries the frame's own `#2d2d2d`, which is the header's grey rather than the script's
`#1d1d1d`. Without it the takeover was sitting on whatever the panel underneath happened to be —
measured at `rgb(29, 29, 29)` before the background went on.

`View insights` clears the pad on the way back, so the next session does not open with someone
else's notes in it.

**The mark is the background showing through.** `707:35328` is a stroke path on a transparent SVG,
in the panel's own `#2d2d2d` — the tick is knocked out of the gradient disc rather than drawn on
it. The disc's gradient centre sits at the top of the circle at its own radius, so the light falls
from above.

**The sparkle is anchored to the number, not the column.** The frame pins it at `left: 6.5` of the
83px Insights column, which lands exactly at the left edge of a two-digit count. A real session can
produce one digit or three, so it hangs off the number instead: same place at 17, still tucked in
at 3.

**The entrance is staged, the exit is not.** better-ui calls this an infrequent staged entrance
where sequence communicates hierarchy — a success state — so the screen is split into four semantic
chunks and staggered 100ms apart rather than animating one container: the mark at 140ms, what
happened at 240, what it came to at 340, what you do next at 440, each 420ms on opacity +
`translateY(12px)` + `blur(4px)`. The chrome it replaces goes together in 200ms with no travel at
all: five things sliding at once reads as the panel falling apart, and only one of them is what you
are looking at by then.

The delays are on the way in only. Leaving, everything goes at once — or ending a session twice in
a row makes you wait through a queue.

Whichever half is not on show is `inert`, so while the completion screen is up `View insights` is
the only thing Tab can reach.

- **`View insights` loops the prototype.** Screen 3 is not built (see `CLAUDE.md`), so the hand-off
  goes back to the top of the script rather than pretending at a door that does not open.
- **`+8 probes` is 3.7:1** at 42% white on `#2d2d2d`, under the 4.5 small text is meant to hold.
  Kept there deliberately, as with the note stamps: it is a gloss on a number that is already
  legible, not the number itself. `0.48` is where it would clear 4.5.
- **The CTA's `#c3ffde` on `#1578e9` is 3.5:1.** It is the frame's own value, carried over from
  Start Recording, and 16px semibold is not large text — so it is under the 4.5:1 that normal text
  needs. Left as designed because it is legible rather than unreadable, unlike the six values below
  that were fixed. White would only reach 4.0:1; `#eaf4ff` clears it.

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
