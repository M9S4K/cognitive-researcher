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
| [`v6.21.3`](#v6213--nothing-yet) | double space with nothing to quote says so |
| [`v6.21.2`](#v6212--the-countdown-stands-on-the-notes-bar) | the countdown stands on the notes bar |
| [`v6.21.1`](#v6211--the-notes-bar-and-pad-closer-to-the-frames) | the notes bar and pad, closer to the frames |
| [`v6.21.0`](#v6210--the-panel-on-a-card) | the panel on a card |

---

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
