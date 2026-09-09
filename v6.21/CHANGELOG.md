# v6.21 — changelog

One version number per tweak, each one a commit and a git tag, so any of them can be
gone back to on its own.

```bash
git checkout v6.21.3          # look at that version
git checkout v6.21-tweaks     # come back
git revert <sha>              # undo one tweak and keep the ones after it
```

`git tag -l 'v6.21.*'` lists them. `git log --oneline v6.21-tweaks` gives the shas.

| Version | What changed |
| --- | --- |
| [`v6.21.37`](#v62137--move-to-section-4) | the pill says Move to Section 4 |
| [`v6.21.36`](#v62136--the-probes-come-into-focus) | the probes come into focus |
| [`v6.21.35`](#v62135--probe-suggestions-can-be-ignored) | the note names what it is about, and gets some air |
| [`v6.21.34`](#v62134--the-swipe-hint-goes-when-the-panel-gets-there-itself) | the swipe hint goes when the panel gets there itself |
| [`v6.21.33`](#v62133--the-offer-says-what-taking-it-does) | the section offer says what taking it does |
| [`v6.21.32`](#v62132--the-panel-grows-back-the-way-it-shrank) | the panel grows back the way it shrank |
| [`v6.21.31`](#v62131--suggestions-can-be-ignored) | suggestions can be ignored, said once |
| [`v6.21.30`](#v62130--fewer-probes-and-a-better-first-pair) | fewer probes, and a better first pair |
| [`v6.21.29`](#v62129--the-swipe-line-moves-up-to-the-line-it-is-about) | the swipe line moves up to the line it is about |
| [`v6.21.28`](#v62128--two-people-one-screen) | two people, one screen |
| [`v6.21.27`](#v62127--the-bare-link-opens-the-hi-fi-build) | the bare link opens the hi-fi build |
| [`v6.21.26`](#v62126--the-questionnaire-turns-the-lights-off) | the questionnaire turns the lights off, and the baselines go |
| [`v6.21.25`](#v62125--the-sus-goes-back-to-brookes-words) | the SUS goes back to Brooke's words |
| [`v6.21.24`](#v62124--view-insights-stops-resetting-the-prototype) | View insights stops resetting the prototype |
| [`v6.21.23`](#v62123--the-thank-you-says-thank-you) | the thank you says thank you |
| [`v6.21.22`](#v62122--what-happens-after-the-session) | the questionnaire the session hands over to |
| [`v6.21.21`](#v62121--three-things-the-panel-was-not-saying) | three things the panel was not saying |
| [`v6.21.20`](#v62120--one-line-after-the-walk) | one line after the walk |
| [`v6.21.19`](#v62119--the-ring-follows-the-pad) | the ring follows the pad |
| [`v6.21.18`](#v62118--one-move-per-step) | one move per step |
| [`v6.21.17`](#v62117--carried-rather-than-snapped) | the card is carried rather than snapped |
| [`v6.21.16`](#v62116--the-walk-answers-back) | the walk answers back |
| [`v6.21.15`](#v62115--the-tour-card) | the tutorial becomes a tour card |
| [`v6.21.14`](#v62114--the-tutorial-card-takes-live-participant-testings-size) | ~~the tutorial card takes live-participant-testing's size~~ — wrong card, superseded by .15 |
| [`v6.21.13`](#v62113--a-walk-round-the-panel) | the tutorial becomes a seven-step walk |
| [`v6.21.12`](#v62112--the-fades-stop-leaking) | the fades stop leaking |
| [`v6.21.11`](#v62111--recording-not-started-yet) | taking a quote before the session says so |
| [`v6.21.10`](#v62110--the-notepad-joins-its-header) | the notepad joins its header |
| [`v6.21.9`](#v6219--the-tutorial-moves-beside-the-panel) | the tutorial moves beside the panel |
| [`v6.21.8`](#v6218--the-highlight-is-a-wash-not-a-band) | the highlight is a wash, not a band |
| [`v6.21.7`](#v6217--the-notes-bar-lights-up) | the notes bar lights up |
| [`v6.21.6`](#v6216--the-notes-bar-and-notepad-rebuilt-on-the-revised-frames) | the notes bar and notepad, rebuilt on the revised frames |
| [`v6.21.5`](#v6215--the-summary-settles-rather-than-spins) | the summary settles rather than spins |
| [`v6.21.4`](#v6214--the-transcript-reads-as-a-conversation) | the transcript reads as a conversation |
| [`v6.21.3`](#v6213--nothing-yet) | double space with nothing to quote says so |
| [`v6.21.2`](#v6212--the-countdown-stands-on-the-notes-bar) | the countdown stands on the notes bar |
| [`v6.21.1`](#v6211--the-notes-bar-and-pad-closer-to-the-frames) | the notes bar and pad, closer to the frames |
| [`v6.21.0`](#v6210--the-panel-on-a-card) | the panel on a card |

---

## v6.21.37 — Move to Section 4

"Complete section 4 now" claimed too much: taking the offer moves you to the section, it does
not finish it. **Move to Section 4** — the name as the script writes it, capital and all.

## v6.21.36 — the probes come into focus

The chips resolve rather than slide: out of focus and a little oversized, settling to sharp
over 520ms with the stagger widened to match. A suggestion arriving as a thought Ria is coming
to, rather than a control being pushed onto the screen.

The blur is on `filter`, so the chip's shadow and its text soften together — on `backdrop-filter`
it would have blurred the call behind them instead.

## v6.21.35 — probe suggestions can be ignored

The word "probe" goes into the note, because "suggestions" on its own could as easily have
meant the script. And it gets 10px of air above it: hard up against the chips it read as a
third chip that had lost its background.

## v6.21.34 — the swipe hint goes when the panel gets there itself

"Swipe down to the next section" stayed up even once the panel had scrolled to the end of the
section on its own. It was pointing at something already on screen.

Two details. "The end" is the hint coming fully into view, not `scrollTop` hitting its maximum
— a landing stops at the last beat, which is a section's worth of trailing air short of the
bottom, so the maximum is never reached by the panel's own scrolling and the check would never
have fired. And this fade leaves the element in the flow: it is the last thing in the section,
so removing it while that section is still on screen would shorten the scroller and pull
everything above it down by the hint's own height. It is only taken out when the section
itself leaves.

## v6.21.33 — the offer says what taking it does

The pill said "Jump to Section 4". Jumping is the mechanism, not the point — the offer is
made because that section's ground has already been covered, and taking it finishes the
section. It says **Complete section 4 now**, which is the thing you are agreeing to.

Still built from the section's own name, so it follows the script rather than being typed in.

## v6.21.32 — the panel grows back the way it shrank

Picked up, the panel shrinks to a thumbnail over 220ms. Let go, it went back to full size in
a single frame — a snap, where the way in had been a settle.

Two things were needed. `transform` had to join the base rule's transition list, because
`is-dragging` carried the only one and dropping the class dropped the animation with it. And
the grab-point transform origin has to be *held* until the grow lands: it was cleared with
the class, which put the origin back to the panel's corner halfway through, so the panel
would have swung across the screen on its way up. It is cleared 260ms later now, and picking
the panel up again cancels that.

## v6.21.31 — suggestions can be ignored

Under the first set of probes Ria offers, in small grey type: *suggestions can be ignored.
The probes are worth reading as an offer rather than an instruction, and nothing else on the
call says so.

Once, and not again — it is a fact about what the probes *are*, not about any particular
pair, and repeating it under every offer would make it part of the furniture. The walk shows
it every time it demonstrates a probe but never uses it up, so a participant who has been
walked through still gets it on their own first probe in the real session.

## v6.21.30 — fewer probes, and a better first pair

The first probes anyone sees are now **which uni?** and **course length?** — "placement?" is
gone. The pair that opens the feature should be the two most obvious things to ask next, and
which university someone is at is a more natural follow-up to what they are studying than a
placement is.

Four probes elsewhere go entirely: "studio days?" and, under the balance question, "what gets
dropped?" and "weekends too?". Ria offering something at nearly every question made the offers
cheap. Fewer of them means each one reads as a judgement rather than a reflex.

## v6.21.29 — the swipe line moves up to the line it is about

“Swipe down to the next section” was sitting 70px under the last line of Section 1, which is
further apart than two beats of the script are. At that distance it stopped reading as a note
on the section and started reading as another line *in* it — one more thing the script was
saying, in a smaller, greyer voice.

It is 14px now: closer to the line above it than the lines are to each other, which is what
makes it read as an aside rather than an entry.

The one wrinkle is why the CSS says `calc(14px - 36px)` rather than `14px`. The section is a
flex column with a 36px gap, and a flex gap does not collapse with a margin the way ordinary
block margins do — the two add up. So the margin has to cancel the gap before it can set the
distance itself.

## v6.21.28 — two people, one screen

`?room=p27` on the address and two browsers run this build in step, the way
live-participant-testing's has since the mid-fi round. It is that file, ported, and the port
is four things.

**The thing that gets dragged is the panel.** `#rp` rather than `#research-toolbar`, and its
dock travels with its position, because which side it is docked to is a class rather than a
left and a top.

**Only the dock classes travel.** The first version sent the whole class attribute and the
session ate its own tail: pressing N changes the class, so the class arrived first and opened
the notes, then the keypress arrived and shut them again. What a person did travels as what
they did; only the position, which nothing else can express, travels as itself.

**The notepad is a contenteditable.** It has no `value` for the mid-fi mirror to copy, so its
contents travel as marked-up HTML — the panel's own time stamps included, or the other side
would re-stamp each line with its own clock.

**The shortcuts are this build's.** Enter, Space, N, Escape and the two transport keys, with
two rules that stop them doubling up with the typing: while the caret is in something
editable only the transport keys travel, and Space Space is sent as one message rather than
two, because the pair only counts as a quote if the second lands within 400ms of the first
and two messages crossing the internet separately cannot promise that.

**The room survives the walk to the questionnaire.** Every link that stays inside the
prototype takes the code with it, so Next does not drop one of you out of the session at the
moment the other walks into the SUS.

**The questionnaire mirrors as well**, which is what makes the file land on both machines:
Finish writes the JSON to the researcher's downloads as well as the participant's.

Two things this shook out of the questionnaire itself:

- **The thank you no longer waits on the download.** It used to be shown after the file was
  fetched, so a browser that refused the download left the participant on a filled-in form
  with no sign anything had happened — while the answers were, in fact, already saved. The
  screen changes first now and the file is fetched second.
- **Enter in the P number is handled by the page.** It was leaning on the browser's habit of
  submitting a form when Enter is pressed in one of its fields, and that habit wants a
  keypress the browser itself made — which is exactly what the watching side does not have.

## v6.21.27 — the bare link opens the hi-fi build

The Pages link at the root of the repo went to `live-participant-testing/windows.html`,
which was right for the mid-fi round and is now the wrong build to hand a participant. It
goes to `v6.21/index.html`.

The mid-fi build is still there and still runs; it is one card down on the picker at
`index.html?archive`, which nothing links to and which a participant has no way of reaching
by accident. That was already how the archive worked — the only change is which version is
the default and which one is behind the query string.

Live at <https://m9s4k.github.io/cognitive-researcher/>, mid-fi at
<https://m9s4k.github.io/cognitive-researcher/?archive>.

## v6.21.26 — the questionnaire turns the lights off

**Dark, like everything else in the build.** It was light on the argument that the panel is
the thing being judged and a form wearing the panel's chrome reads as part of what is being
rated. That argument loses to a simpler one: a participant who has spent half an hour in a
dark call and a dark panel gets a lit page in the face at the exact moment you are asking
them to think back over it. It is now the panel's own two greys — `#1d1d1d` for the ground,
`#2d2d2d` for anything you type in or press a number on — one step apart, so a field is a
thing you act on rather than a thing drawn on the page.

Three colours had to move rather than invert. The chosen rating and the button go from
`#1f4f42` to `#2f7a63`, which is 5.4:1 under white where the dark green was unreadable; the
mono numerals go to `#8fc9b4`; and what-is-missing goes from `#c8503f` to `#ff8b7a`, which is
6.1:1 on the ground where the red was 3.1 and effectively invisible.

**The mid-fi baselines are off the NUF rows.** A number printed beside the scale is an
anchor: a participant shown 4.6 before answering rates against the 4.6 rather than against
the thing in front of them, and the three baselines sat one line above three empty scales.
Comparing rounds is the analysis's job, done afterwards, where the comparison cannot move
the answer it is comparing. The three glosses are also in the second person now — the
participant is reading them, not the researcher.

The JSON drops `baseline` with them and carries each NUF item's question instead, so a file
still says what was asked. `nuf.scale` is `1–5`.

## v6.21.25 — the SUS goes back to Brooke's words

The ten statements had the product's name dropped into each one. Ten sentences beginning
"I found Ria…" stop being a scale and start being an advert: the name is the loudest word in
every row, it is the thing the participant has been hearing for half an hour, and by the
fourth statement they are agreeing with a brand rather than rating a system.

They are now the published wording, unchanged — "this system", "the system", the support of
a technical person and all. That is also the point of using a validated instrument: a score
is comparable to the benchmarks only if the sentences that produced it are the benchmark's
sentences.

What the standard wording cannot say is *which* system, so one line under the head says it
once: "The system" is Ria, the research panel you have just used. The eyebrow above it
already names the study.

Answers, keys, scoring and the JSON are untouched — only the sentences moved, and they are
carried into the file with the answers, so an export made before this version still says
which wording produced it.

## v6.21.24 — View insights stops resetting the prototype

It quietly reset the whole thing: numbers back to zero, notes emptied, script back to
section 1, panel back to idle. That was a reasonable loop while the completion screen was
the last thing in the build. It is not the last thing any more — Next is — and next to Next
it was a trap. The button promises *more* of the summary and instead took the summary away,
under a researcher who was still reading it, with no way back but a reload.

So it does nothing. Screen 3 is still not built (see CLAUDE.md), and a button that opens a
door which does not exist is better inert than pointed at the wrong room. `reset()` goes with
it — a fresh session is a page load, which is what happens between participants anyway.

Left looking like a button on purpose: the completion frame draws one, and this is a
prototype whose whole subject is what the panel *would* do. It just no longer does something
else instead.

## v6.21.23 — the thank you says thank you

The line under it — "P42 recorded. ria-P42-sus-nuf-2026-09-09.json has been saved to your
downloads" — was a filing receipt read out to the wrong person. The participant is the one
looking at that screen and the filename is not theirs; the researcher, who it is for, is
sitting next to them and can see the download. Gone. The tick, the two words, and the two
things you can do next.

The file it described is unchanged, and "Download the JSON again" still recovers it if the
browser refused the first one.

## v6.21.22 — what happens after the session

The prototype ended on a summary and a CTA that looped it back to the top. A live session
does not end there — the participant is asked to score it — and that ask was happening in a
different tool, which means a P number typed twice and two files to reconcile per session.
It is now the screen after the completion screen.

**Next is on the desktop, not on the panel.** "View insights" is what a *researcher* does
with a finished session; Next is what a *participant* does after one. Putting the second
inside the panel's frame would have made it a second CTA for the same thing, so it sits
bottom right on the Teams desktop instead — outside the panel, clear of its floor on either
dock, arriving 120ms after the last of the summary's four chunks so the numbers have been
read before leaving them is offered. It exists only while the completion screen is up: End
brings it, View insights takes it away with everything else.

**`survey.html` is two steps and a thank you.** Ten SUS statements with Ria's name in them,
then New / Useful / Feasible against the mid-fi baselines with a box for the reasoning, then
the P number — last, because it is the researcher's field rather than the participant's, and
required, because a file with no number on it is a file about nobody. Enter anywhere in the
form does what the button does.

**The questions are written from one list.** `survey.js` holds the wording, the key it lands
on in the JSON and the direction it is scored in as three properties of one object. A form
whose copy lives in the HTML and whose scoring lives in the script will eventually disagree
with itself, and the disagreement is invisible until the numbers are already wrong. The SUS
direction is stated per item rather than derived from the index, so reordering the list
cannot silently invert a score.

**Nothing is skippable.** A SUS with a hole in it cannot be scored and a NUF number that was
never given is not the same as a low one, so Next marks what is missing, says how many, and
scrolls the first one into the middle of the screen.

**The file comes out on Finish.** `ria-P07-sus-nuf-2026-09-09.json` — both instruments with
their questions and scales written alongside the answers, the computed SUS score, the NUF
total and baselines, and how long the questionnaire itself took. It is written to
`localStorage` under the participant's number *before* it is downloaded, and the thank you
keeps a Download again, so a blocked download is a nuisance rather than a lost session.

**Light, and the only light screen in the build.** The panel is the thing being judged; a
questionnaire in the panel's own dark chrome reads as part of what is being rated. It is the
one place the desktop-only rule is relaxed as well — under 720px the scale goes under its
question rather than shrinking below a thumb, because a form is filled in wherever the
participant happens to be sitting.

## v6.21.21 — three things the panel was not saying

**"Swipe down to the next section", under the first section's last line.** Scrolling on past the
end of a section is the one gesture the panel asks for that nothing on it suggests. It sits in
the blank the tail already leaves, at the weight of something suggested rather than said, and
it scrolls *with* the script — pinning it to the panel would put it somewhere the gesture is
not. It goes the first time a section changes, however that happened: the swipe, the countdown,
the cue and the jump all count as having done it.

**The notes bar lights from the left of Take Quote, not from anywhere on it.** The wash is
left-anchored and dies before it reaches the two buttons, so raising it from a hover *on* those
buttons was the bar offering to open on a press that would do something else entirely. The
toggle stretches to fill that left half, which makes it the hit area as well as the trigger.

**The jump offer waits while you consider it.** Hovering holds both clocks — the 8-second timer
in JS and the stroke under the pill in CSS, on the same hover. An offer that expires while you
are reading it is the panel deciding for you.

**And taking it dims the stroke out rather than snatching the pill away.** What is left of the
bar was a countdown and is now a mark on an offer that is over, so it fades over 320ms while
the script moves underneath. That needed `hideJump` to ignore everyone but its own timer once
the offer is taken — `goToSection` calls it as part of moving, which would otherwise have taken
the pill in the same frame the dim started.

## v6.21.20 — one line after the walk

Seven cards and none of them said the panel moves — because none of them could. Dragging is the
one affordance a coach mark cannot point at: the card would be standing in the gesture.

So it is said afterwards. **Got it** leaves a line in the air 26px above the panel, centred on
it — *Drag and dock the script on the left or right* — at the same weight as the panel's own
quiet chrome. It goes on the first `pointerdown` on the header, which is the gesture it is
describing: the hint's dismissal *is* the thing being taught.

**Skip does not raise it.** A researcher who skipped the walk has said they do not want to be
taught, and one more hint after that is not listening. That took a fix of its own — the Skip
listener was `closeTips` bare, so the click event arrived as the "was this Got it?" argument,
and an event is truthy.

*It stays until the panel is dragged.* If nobody ever drags, it sits there for the session —
say if it should also go when recording starts.

## v6.21.19 — the ring follows the pad

**Ring padding is 4, not 16.** The radius follows it — 4 outside a straight edge, 20 outside
the chips' 16px corner, 12 outside the toggle's 8.

**The ring grows with the notepad.** The notes step rings the bar alone while the pad is shut
and the bar and the pad together once it is open, which is a thing that changes *under* the
card rather than between steps — so the target is a function now, resolved at placement time,
and `openNotes` tells the ring twice: once for the height, and again when the drawer's own
420ms slide has finished, because until then the block is still where it was.

**Cards stay between the script's ceiling and floor** rather than the window's. A card that has
drifted above or below the panel is describing something off its own edge. Steps 4 and 5 both
land at 190 now, so there is no move between them at all.

**Steps that ask you to press something get their own ground for it** — the try line and the
keys sit in a `#2e2e2e` box, so they stop being a list under a paragraph and become the part of
the card you are meant to act on. Steps that only *name* a key keep it plain.

**Step 3 makes one move, finally.** The chips have an entrance of their own — 11px of rise and
a little scale over ~350ms — so a card placed the moment they appear spends that time chasing
them, which was the second and third correction. It holds where it was and moves once, 420ms
later, to where they end up. **Five moves across six steps**, measured, and two of those steps
share a position.

**Copy:** step 3 keeps both halves — *"When something is worth digging into, Ria offers a probe.
These are only suggestions, you can ignore them, you are in control"*.

## v6.21.18 — one move per step

**The card stopped wobbling, and the cause was not the curve.** Placement centres the card on
the target, which needs the card's height — and the height was still animating when the two
follow-up placements ran. The first used the final height, the next two caught it mid-resize:
`346 → 355 → 347`. Three writes, two of them corrections, which is exactly what a bounce looks
like. Placement now uses the height the card is *going* to have, and a re-place that computes
the same numbers writes nothing at all. **Six moves for six steps**, measured.

Step 3 had a second version of the same fault: the chips are half a second behind the step
that names them, so the card went to a centre fallback and then out to them — two moves where
the walk means one. A step waiting for its target now holds the card where it is and lets the
chips call it over.

**Step 1 rings the whole tool** rather than the section title. It is the "this is your script"
card; the script is all of it.

**Every ring gets 16px of air**, and the corner radius goes with it — a ring 16 outside a 24px
corner is a 40px corner, or the two curves fight. Straight-edged targets take the padding as
their radius. The card clears the ring rather than the target, since at 16 those are no longer
the same edge.

**The stroke is 30% white**, down from 82%. Quiet enough to sit over a live panel for the
length of a walk without becoming the thing you are looking at.

**Got it is white**, like every Next before it. Green made it look like it started the session
rather than closing the card.

**The caret lands on the line after a quote** when the quote was taken from inside the pad.
Quiet still means "do not pull the pad open over the script", but if the researcher was already
typing there, leaving the caret above a block that just appeared below strands them.

**The 6.2 / 6.21 switch is gone** from both builds, along with the query-string carrying it did.

## v6.21.17 — carried rather than snapped

**The foot loses its rule and the arrow goes back to saying Back.** Skip leaves the walk and
Back moves inside it; the gap between them says that without a line having to.

**The travel is slower and softer.** The card was on the panel's own `0.16 / 1 / 0.3 / 1` at
380ms — a curve for something snapping into place. A card crossing the screen is not snapping
anywhere, it is being carried, so it is **560ms on a quartic ease-out**: it leaves at a walk
rather than a bolt and settles without a hard stop. The **ring travels on the same curve**, so
the two read as one movement. The content fade goes 150 → 190 and the swap holds 180 before
repainting.

**Two spaces takes a quote inside the notepad too.** The window handler cannot do this one — it
stands aside for anything editable, and rightly, or every shortcut would fight the typing. So
the pad has its own: the first space is allowed to land, because at that point it is just a
space; the second is swallowed and **the first taken back out**, so what the gesture leaves
behind is the quote and not two stray spaces mid-sentence. The undo is selection surgery rather
than `execCommand`, which is deprecated and would put an edit the researcher never made on the
undo stack.

**"Ready when you are" lines up with the script.** The sign-off has nothing to point at, so it
stands where the script does — beside the panel with its top on the script card's, at 190. That
reads as the walk handing the panel back rather than as a last card floating in the middle of
the call.

## v6.21.16 — the walk answers back

**Pause moves up, to sit straight after "Ria takes notes for you"** — the two belong together,
and the notepad now follows them at 6.

**`Cmd/Ctrl+P` works during the walk.** It pauses and resumes the rehearsal, not a session, and
`previewExit` puts the mode and the clock back either way. Steps 5 and 6 say **Try the
shortcuts out** above their caps, because a step that invites you to press a key has to answer
when you do. `↵` is still held: it is the one that starts something real.

Step 5 is left **recording** rather than pre-paused for the same reason — a step that has
already pressed the key for you has nothing to show when you press it.

**The notepad no longer opens itself** on the notes step. `N` is the thing being taught, and it
has nothing left to do on a pad that is already up.

**The foot is Skip · rule · back arrow · Next.** The count moves above the title, which is where
it can be read without competing with three controls.

**The succession is gentle.** A step change is a 150ms fade of what the card says, the box
travelling and re-heighting while nothing on it is legible, and the new step fading in where it
lands. The height is animated by hand — the card is auto-height and auto does not transition.
The foot does not fade: the frame stays put while its contents change, which is what stops each
step reading as a new card.

**Placement is event-driven, not timed.** The follow-up chips arrive half a second after step 3
does, and a timed re-place either fired before them or raced whatever the next step had
started. Whatever moves the target now calls `reposition()` itself; one 360ms backstop remains
for the card's own height transition.

### Copy

- 1: "focus on the talk" → "focus on the **conversation**"
- 3: "These are only suggestions, you can ignore them, you are in control" — the user's line, verbatim
- 6: "Save your own thoughts" → "**Save your thoughts**"
- The "You can start/pause recording after clicking 'Got it'" note is gone, along with its element.

## v6.21.15 — the tour card

[`v6.21.14`](#v62114--the-tutorial-card-takes-live-participant-testings-size) matched the wrong
card. `live-participant-testing`'s **onboarding modal** is 770 × 579; its **tour card** — the
coach mark that points at a control — is **268 wide**, and that is the one this should have
been. It goes from 770 back to 268.

Taken from it: 268 wide, **14px** radius, `14 / 16 / 12` padding, the shadow, a **notch** that
makes it point rather than float, title 600 14/1.35 at −0.14 tracking, copy 400 13/1.5 in
`#c9c9c7` at −0.13, 16px square key caps on `#222121`, and a foot of *count · Skip · Next*
with Next as a 28px white pill.

Inverted for a dark app: the **ring** is white on a dark halo rather than `#1e1e1e` on a white
one, and the card is `#252525` rather than `#1e1e1e`, which on this stage would disappear.

**The scrim is not taken.** That build punches a hole in 55% black and swallows the pointer;
its own comment names the trade — *"you can read about a control, not try it"*. This walk is
the other way round: the panel rehearses while you read and the note-taking keys work where
they are taught. The ring does the pointing the hole was doing there.

**Placement is computed per step.** The card goes beside what it names — right by preference,
then left, then below — with the notch sliding along its edge to meet the target's centre and
the ring drawn round the target itself. A target *inside* the panel anchors to the **panel's**
edge instead of its own: at 268 the card would otherwise stand on the script it is describing.
Step 3's target is the follow-up chips on the call, so the card crosses to 942 and rings them
where they appear.

## v6.21.14 — the tutorial card takes live-participant-testing's size

`live-participant-testing`'s onboarding card — and v5.2's before it — is **770.353 × 579.293**
at radius **18.342**, centred on a dim backdrop. The card here was 348 wide, which next to it
read as a tooltip.

**The width is taken as-is.** 770.353, and the radius with it. At 1512 the card runs 522 to
1292 and still leaves 220 of margin beside the panel.

**The height is not, and cannot be.** 579 in a 982 window leaves 400px of clearance, and the
participant sits dead in the middle of it at 467–667. A card that tall covers the person step
3 is pointing at, wherever you put it. So the box is their width at content height — 287 for
most steps, 415 for the notepad's three key rows — with a 300 floor so the short ones do not
shrink back to a tooltip.

Type scaled to suit: title **19 → 34**, body **12 → 19** on a 560px measure, key labels 12 → 15,
caps 10 → 13, Next 32 → 46 tall. Padding 40 / 48 / 34.

Step positions retuned so the taller card still clears what the walk points at — verified on
step 3, where the card ends at 415, the participant starts at 467 and the follow-up chips at
693.

*(Their card is centred over everything on an 18%-black backdrop. This one stays beside the
panel: the walk points, and steps 2–6 need the panel visible while it rehearses.)*

## v6.21.13 — a walk round the panel

The one keyboard card becomes **seven steps**, each pointing at one thing and showing only the
keys that belong to it.

| # | Points at | About | Keys |
| --- | --- | --- | --- |
| 1 | Section title | The script, a section at a time | — |
| 2 | Question list | Asked dim, unasked lit, covered dim too | — |
| 3 | Live question + participant | Probes, in both places — chips animate in | — |
| 4 | Header | Recording starts; Ria notes everything | `↵` |
| 5 | Notes bar | The pad is still yours | `N` `Esc` `Space Space` |
| 6 | Pause button | Stop when it turns sensitive | `Ctrl / ⌘P` |
| 7 | — | Sign off | **Got it** |

**The panel rehearses.** Steps 2–6 stand it on Section 2 with beat 1 spent, beat 2 live and
beat 4 covered — the real `paint()` with the real `covers` list, not a drawing, so all three
claims are true on screen. Step 3 runs the actual follow-up path with the script's own chips.
`previewExit` restores every bit of it, the clock included: six steps deep and the real
session would otherwise have opened at 00:40 having recorded nothing.

**Recording stays shown, not tried.** `↵` and `⌘P` are inert throughout and the note says when
they start working. The note-taking keys are live where they are taught.

### Copy

Written by the user; four lines changed because they would have broken in the build.

| # | Was | Why |
| --- | --- | --- |
| 3 | "…Ria offers a probe, these are only suggestions and can be ignored. You are in control." | Comma splice at 124 chars. Same promise in one sentence. |
| 4 | "Hit enter to start recording." | An instruction for a key that does nothing until Got it. The cap says which key; the body says what she does. |
| 5 | "Pressing N brings up the notepad and tapping space twice captures…" | 131 chars, and it named the keys the caps below already show. |
| 6 | "…hit shortcut to stop recording…" | A hole where the key should have been. The key is a cap now, so the sentence closes. |

All seven titles fit one line at 19px in the 307px column — the longest, *Welcome to your
focused script*, measures 284.

## v6.21.12 — the fades stop leaking

Script text was showing through at both edges of the card. Two separate causes.

**The top fade was 88% behind the title, on purpose.** That is v6.2's, where it left "a ghost
of the line passing under it". On a 20px script the ghost is a whole legible sentence lying
across the section name at 12% — two texts in one place, which reads as a bleed rather than
as depth. It is solid through the title's foot now, and the 99px below still does the
dissolving.

**The bottom ramp was shorter than the line it had to dissolve.** At 48px a 30px line entered
at nearly full strength, was still at two thirds a third of the way down, and then met the
card's edge — a bright line cut in half rather than one going out. It is 84px now, two and a
bit lines, solid by 62% so there is nothing at all in the last 32px before the floor.

| | was | now |
| --- | --- | --- |
| Top fade at the title's foot | 88% opaque | **solid** |
| Bottom ramp | 48px, solid at 24 | **84px, solid at 52** |
| Clear space before the card's edge | 24px | **32px** |
| `readPad` shut / open | 75 / 225 | **111 / 261** |
| `--rp-tail` | 95 | **131** |

`NOTES_ROOM_MAX` stays 150 — it is the difference between the two readings, and both moved by
the same 36.

## v6.21.11 — "Recording not started yet"

There are three different reasons a quote might not land, and until now only one of them said
anything.

| | before | now |
| --- | --- | --- |
| Nothing is recording | keyboard did nothing at all; the button dropped an empty blockquote | **Recording not started yet** |
| Recording, nothing quotable yet | **Nothing yet** | unchanged |
| Recording, a quote to hand | the quote lands | unchanged |

"Nothing is recording" and "nothing worth quoting yet" are not the same answer. One is a
session that has not started, and the fix is a button away; the other is a session running
which has not reached a quotable beat, and the fix is a question away. They now read
differently.

Both routes get it. The **button** used to drop an empty blockquote here — a stub you then
have to delete before you have even begun — and the **keyboard** used to break early on
`mode === 'idle'` and do nothing at all, which was the one dead end left in the shortcuts.

That also finishes what [`v6.21.9`](#v6219--the-tutorial-moves-beside-the-panel) started:
`Space Space` is on the first-run card under *Note-taking*, so it has to answer when you try
it — and during the tutorial, recording not having started is precisely the thing being held
back.

## v6.21.10 — the notepad joins its header

**The gap under the bar is 2 rather than 7.** The frame's padding is 7, and on its own that
is right — but the first line's box carries 3px of leading above the cap on top of it, so
what you actually saw between the bar's text and the first note was 15px. The pad read as a
block that happened to sit below the bar rather than the thing the bar is the header of. At 2
that gap is 10 and the two join up. It is the second measurement in the build taken off the
frame on purpose, after the top fade.

**The pad's scroll ends fade over 3px.** Scrolled, the notes were sliced at the top and
bottom — a line cut in half by an edge reads as a rendering fault rather than as more text.
A `mask-image` ramp at each end dissolves it instead.

It costs nothing at rest: the top 3px sits inside the pad's own padding and the bottom 3
inside its 7, so there is nothing in the band to fade until something is scrolled into it. No
class to toggle and nothing for JS to watch.

## v6.21.9 — the tutorial moves beside the panel

**The transcript box lines up with the button that opens it.** It was `right: 14px` against a
bar whose right padding is 7, so it stood a pill's width short of the control it belongs to.
Both right edges are on 385 now.

**The first-run card is `740:35592`**, and it stands beside the panel rather than over it.
A card on a scrim can only be read; one next to the thing it describes can be worked against,
which is what "try out the keyboard shortcuts" asks for. So: no scrim, no `aria-modal`, and
clicking the panel no longer dismisses it — pressing **N** and **Escape** while the card is
still on screen is the point of it.

Two groups rather than one flat list, because the two halves are not the same offer.
**Note-taking** — `N`, `ESC`, `Space Space` — works right now. **Recording** — `↵` and
`CTRL / ⌘ P` — does nothing until *Got it*, which is what the card's own last line says.
Starting a session is the one move you cannot take back and press again to see what it did,
so it is listed, said to be inert, and is. The `preventDefault` stays either way, or Cmd+P
would open the browser's print dialog on a demo.

**Escape is off the card's dismiss list.** Escape is one of the things the card is teaching;
pressed there it should close the notepad you just opened with `N`, not put the lesson away
mid-sentence. *Got it* is the only way out.

*(`Space Space` is listed and live, but a quote needs a session — while nothing is recording
it has nothing to take, which is [`v6.21.3`](#v6213--nothing-yet)'s behaviour rather than the
gate's. The **Start Recording** button is also still live; the ask was about the keys.)*

## v6.21.8 — the highlight is a wash, not a band

`688:34147` gained the highlight as a real node — `736:35590`, a 381.98 × 27.22 rectangle at
(6.69, 767.98). [`v6.21.7`](#v6217--the-notes-bar-lights-up) had been built from a screenshot,
and it got the idea wrong in two ways.

**It is a gradient, not a fill.** `#4a4a4a` at the left edge, out to nothing by **54.133%**,
and nothing from there to the right. So it is brightest under the chevron and the words, and
by the time it reaches Take Quote and the transcript toggle it has gone — those two sit on
bare shell. Which is the honest thing for it to say: the bar-wide press it announces opens
the notes. It does not press either of those buttons, and they have grounds of their own for
that. The flat `#3a3a3a` band .7 drew lit all three equally and made the two pills look
inert, because it was the same grey as their fill.

**The radii are all different and all small** — 6 top left, 4 top right, 4 bottom right, 14
bottom left, where it turns the same way the panel's own corner does a few pixels below it.
Not the card's even 12.

It is also 382 × 27.21 at (6.69, 767.98) rather than .7's 386 × 28 at (6, 766.5).

Everything else from .7 stands: drawn as a pseudo-element so lighting the row up cannot
resize it, answers focus as well as hover, and only while the pad is shut.

## v6.21.7 — the notes bar lights up

Hovering the bar used to paint `#3a3a3a` straight onto the row: a hard-edged rectangle the
full width of the drawer, 23px tall, with square corners against a panel that has none. It
was v6.2's rule surviving into a bar that had moved off the card and onto the shell, where
nothing else has a square edge.

It is a **rounded ground** now — 28 tall, the card's own 12px radius, spanning the card's
width, in the same `#3a3a3a` the two pills use so they read by their border rather than their
fill. One hover grey for the whole bar rather than a ladder of three.

Drawn as a pseudo-element rather than laid out. The row's box is 23 tall and pinned to a
centre the card's cut is measured against — lighting it up must not resize it — so the ground
hangs 2.5px past it either way and the row never moves.

It answers **focus as well as hover**, so reaching the bar by keyboard gets the same offer as
reaching it by cursor.

Still only while the pad is **shut**. The bar's handler opens the notes and does nothing else;
open, there is nothing for a highlight to offer.

*(From a reference screenshot rather than a frame — there is no hover variant in the file.)*

## v6.21.6 — the notes bar and notepad, rebuilt on the revised frames

`688:34147` and `688:34234` had both moved on since .0 was built. The old read had the bar
living *on* the card's floor when shut and stepping down onto the shell when open. It does
not: **the bar is a row on the shell in both states**, and the card is cut short above it in
both. Everything below follows from that.

| | was built | frame now says |
| --- | --- | --- |
| Card, notes away | 711 tall, floor at 793 | **683**, floor at **765** |
| Card, pad open | 533, floor at 615 | unchanged |
| Bar, notes away | a `#2d2d2d` strip on the card's floor at 758, radius 4 / 18.63 | **bare row on the shell at y 771**, no ground |
| Bar, pad open | a bare row at 624.37, inset 22 → 378 | **y 623**, chevron at x 12 |
| Bar contents | moved sideways between the two states | **same x in both** — 12, 30, 349, 385 |
| Notepad | 379 wide at x 10, text at x 34 / y 651 | **386 at x 6**, text at **x 14 / y 653**, radius 12 / 20 |
| Chevron | 14px box | **16px**, per `724:35565` |
| Transcript toggle | a bare glyph ([`v6.21.1`](#v6211--the-notes-bar-and-pad-closer-to-the-frames)) | **a pill**, `724:35553`, 30.9 × 18.63, radius 6 / 10 |

**The bar is one row in two places now, not one shape in two shapes.** Its height, contents
and horizontal positions are identical in both states; only the block's y changes, by 146.
Nothing inside the bar moves sideways as the pad opens, which is what makes the two read as
one bar rather than two.

**The card is cut in both states.** `--rp-card-cut` was 0 → 178; it is 28 → 178. The clip
approach is unchanged and still the point: the box, the scroller and every number inside it
stay put, so opening the notes moves nothing in the script.

**The bottom fade moved into the card**, pinned to the cut with `bottom: var(--rp-card-cut)`,
so it lands over the script at 765 or 615 without having to know which. That drops the pair of
hand-fitted heights .2 needed. `readPad` becomes 75 shut and 225 open — both just "the cut,
less the 48px ramp" — `NOTES_ROOM_MAX` 150, and `--rp-tail` 95.

**The transcript pill is back.** [`v6.21.1`](#v6211--the-notes-bar-and-pad-closer-to-the-frames)
stripped it to a bare glyph on the reading that the frames put only Take Quote on the right of
the bar. The frames have since put the toggle there themselves, drawn as a pill, so the pill
is back — with the exported caption mark (`724:35554`) in place of the three CSS bars.

**The chevron becomes a cross, and now the frames say so.** `724:35565` is a chevron and
`724:35574` is a cross, at 16px. Kept as the two-bar morph rather than swapping two SVGs,
with the arm lengths taken off the exports: 5.51 offset 1.95 either side of centre for the
chevron, 9.81 through the middle for the cross.

**Not built:** `724:35568`, a round light "Button - Close onboarding" over the script in
`688:34147`. That belongs to the first-run overlay, which v6.21 already dismisses with its own
**Got it** — worth a decision of its own rather than smuggling in here.

## v6.21.5 — the summary settles rather than spins

**The counts are gentler.** Two things made the roll frantic rather than lively: a cubic
ease-out spends its first third at a speed no digit survives, so the opening was a blur
rather than a count; and stepping every 16ms redrew three numbers 56 times where about half
of those changed anything. It is 1150ms on a 2.1 exponent, sampled at 32 — the same idea said
quietly. You can see it counting now, which is the only reason to animate a number.

`ROLL_MS`, `ROLL_EASE` and `ROLL_STEP` sit together at the top of the roll, if it wants
tuning again.

**More air before the CTA.** The frame's gap is 32, but the frame has no "+8 probes". That
line hangs out of the metrics row's flow so the three numbers can keep one line, which means
it eats into the gap without the gap knowing — 32 measured from the labels was 16 measured
from the thing you can actually see. 48 puts the button back where 32 looked like it was.

## v6.21.4 — the transcript reads as a conversation

**Bubbles, not paragraphs.** Who is speaking used to be a name in bold at the head of each
line — the thing you have to read *first* and the thing you least need, because you know who
the two people are. Side and colour carry it now, the way every messaging app carries it, so
the eye gets speaker and content in one pass. Ria's transcription of the participant sits
left on `#4a4a4a`; your own side sits right on `#262626`, with the tail corner turning the
other way. Bubbles cap at 86% so the alternation is visible as alternation. The name stays on
the element as an `aria-label` for anyone listening rather than looking, where there is no
left and no right.

**The box is wider and lighter.** 272 rather than 232: at 232 a bubble wrapped after four
words and the alternation read as ragged text. And `#2e2e2e` rather than `#202020`, because
two-tone bubbles need a ground *between* the two tones — on `#202020` your own dark bubble
was the same colour as the box and stopped being a bubble at all. Type is 11.5px, up from
10.5.

**The scrollbar has its own lane.** `scrollbar-gutter: stable` plus 4px of padding, so the
thumb stops riding on the last word of every bubble and the bubbles do not change width the
first time the box overflows.

**It closes the way it opens.** Closing was `hidden` taking effect on the next frame — the
one transition in the panel that was a cut. There is now an exit: the same three properties
reversed, no travel of its own, 220ms against the 260 it arrives on, because an exit should
be softer than the enter it answers. Pressing the toggle mid-exit retargets rather than
hiding the box a moment later.

**It gets out of the countdown's way.** While a section is spent, "Scrolling to next section"
stands in the gap between the box and the bar. The box lifts 34px instead of 8 rather than
letting the label sit on its floor.

## v6.21.3 — "Nothing yet"

Two spaces before Ria has heard anything is a gesture aimed at nothing. It used to answer
with an empty blockquote and a caret in it.

That is a reasonable thing for the **button** to do — you pressed it, so you meant to write
something, and the pad opens to show you where. By keyboard it is not: the pad may well be
shut, so the reply was a stub appearing in a document you cannot see, at the one moment in a
session when your attention is least free.

The keyboard route now leaves the document alone and flashes **Nothing yet** above the bar,
in the same place and with the same 220ms in / 520ms out that "Quote taken" uses. Screen
readers get "Nothing to quote yet."

The Take Quote button is unchanged: it still drops an empty quote for you to type into.

## v6.21.2 — the countdown stands on the notes bar

"Scrolling to next section" was wrong in three ways at the frame's own y 741.6.

It ran **1.6px into the collapsed bar** at 758, which is what read as clipped. With the pad
**open** the card is cut at 615, so it was not on screen at all. And inside the card it sat
**under the drawer's fade**, which washed it to the same grey as the script it was lying on.

It now comes out of the card and stands on the panel above that fade, anchored to the bar
rather than to the frame: 14px of air over wherever the bar is, travelling on the same 420ms
curve the bar does.

The drawer's fade is **front-loaded** to go with it — same envelope, still starting 92 above
the script's floor so `readPad` is unchanged, but solid by the two-thirds mark instead of
only at the bar. That is what gives the row ground: it sits inside the opaque part of the
ramp, so an unscrolled script no longer reads through the label.

## v6.21.1 — the notes bar and pad, closer to the frames

Four things the build had that neither frame does.

**The pad stopped lighting up when you type in it.** v6.2's notepad was its own `#303030`
card, so stepping it to `#333` on focus read as that card coming forward. v6.21's pad has no
surface — it *is* the shell — so the same step drew a pale rounded box on a frame that has
none, and it was the first thing you saw when the caret landed. Gone. The caret is the
indicator, which is what v6.2's own comment said it was.

**The transcript toggle stopped being a second pill.** `688:34314` puts one thing on the
right of the bar: Take Quote. The toggle stays — the transcript is real and has to be
reachable — but it loses its pill and border, keeps the three bars, and only grows a ground
under the cursor or while it is on.

**The open bar sits where the frame puts it.** 22 to 378: 17 in from the card's left edge,
14 from its right. It was symmetric at 16/16, which moved both ends off the frame to fix an
asymmetry nobody can see.

**The chevron is the exported glyph's size.** `assets/icon-chevron-14.svg` is
`M3.5 5.25 L7 8.75 L10.5 5.25` — two 3.5 × 3.5 arms, so each bar is 4.95 long. They were 8,
which read as a caret laid flat beside the frame's.

## v6.21.0 — the panel on a card

The baseline. v6.2's panel with the script moved onto a `#1d1d1d` card inside a `#2d2d2d`
shell, built from `688:34147` and `688:34234`. Behaviour unchanged; `research-panel.js`
differs from v6.2's by two numbers. See [README.md](README.md).
