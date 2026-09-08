# v6 — high-fidelity

Built straight from Figma. **Desktop only** — these are desktop OS mocks, so they never reflow to a
phone layout. Below 1100px the page scrolls horizontally instead.

## What's here

| File | Figma source | Notes |
| --- | --- | --- |
| `desktop.html` | `MSK-Portfolio---Shared` → `681:7643` "Desktop Template" (1512 × 982) | Bare macOS desktop. |
| `safari.html` | `Term-3---UX-Final-Project` → `554:6798` "Safari Dark" (1500 × 854) | Safari open on that desktop, showing the Teams web app mid-call. |
| `os-shell.css` / `os-shell.js` | — | The shared desktop shell (wallpaper, menu bar, dock). Both screens use one copy so they can't drift apart. |

Open either directly (double-click) or serve the repo and visit `/v6/desktop.html`.

## Fidelity notes — desktop shell

Measured against the Figma frame at a 1512 × 982 viewport:

- Menu bar 1512 × 34, padding 5/10, items 13px SF Pro (Finder bold 700, rest semibold 590).
- Menu bar scrim: 72px tall, `backdrop-filter: blur(30px)` plus a black wash, both masked by the
  0.4 → 0 vertical alpha ramp exported from Figma (`assets/menubar-blur-mask.svg`, kept for reference).
- Dock measures 1199.34 × 78.57 at x 156.33, y 898.43 (Figma: 1199.47 × 78.58 at 156.27, 898.42).
- Every dock dimension derives from one variable, `--icon` (45.629px). Gap, padding, corner radius,
  border width and separator height are fixed ratios of it, so the whole dock scales as one unit.
- Menu item x-positions drift up to ~4px across the full bar versus Figma. That is SF Pro's browser
  text metrics against Figma's, not a layout difference — the padding and font sizes are exact.

## Fidelity notes — Safari window

Measured relative to the window's own top-left:

| | Figma | Built |
| --- | --- | --- |
| Window | 1500 × 854, radius 26 | 1500 × 854, radius 26 |
| Title bar | 52 tall | 52 tall |
| Traffic lights | 17, 19 · 14px · 9 gap | 17, 19 · 14px · 9 gap |
| Sidebar pill / nav pill | left 95 / 163, top 8 | left 95 / 163, top 8 |
| Address bar | 605 × 36, centred, top 8 | 605 × 36 at x 447, top 8 |
| Tool buttons | right 7, top 8 | x 1361 (= 1500 − 7 − 132), top 8 |
| Teams top bar | 48 tall · 425 / 636 / 439 columns | 48 tall · 425 / 636 / 439 |
| App rail | 68 wide from y 100 | 68 wide from y 100 |
| Meeting toolbar | x 68, 1432 × 60 | x 68, 1432 × 60 |
| Call stage | top 317.4 in-page, 180px avatar | top 369.4 in-window (= 52 + 317.4), 180px |

Two colour values are resolved rather than copied, because Figma expresses them as blend stacks:

- Title bar: `#ccc` in color-burn under `rgba(0,0,0,0.95)` over the white window → **`#0d0d0d`**.
- Glass pills: `#333` in color-dodge plus white 8% over that → **white at 9.1%** (plus a 20px backdrop blur).

## Assets

`assets/` holds the exact bytes exported from Figma — 19 dock icons, the Teams icon set, two avatars.
The wallpaper was re-encoded to JPEG at 2400px wide (4.5 MB PNG → 0.6 MB).

The Ria dock icon (`685:781`) is drawn in CSS rather than exported — gradient, rim and the
Ancizar Serif "R" at its Figma offsets — so it stays crisp at any dock size.

SF Symbols have no exportable vector, so they are hand-drawn SVG: the macOS menu-bar glyphs, and
Safari's sidebar / back / forward / reload / downloads / share / new-tab / tab-overview.

## Window behaviour

- **Above the dock, never over it.** The usable desktop runs from the bottom of the menu bar to the
  top of the dock, and a window is confined to that band — it cannot be dragged underneath the dock
  or behind the menu bar. The dock's top edge is measured live, so it tracks the dock's own size
  breakpoints.
- **Draggable.** Press anywhere on the title bar that isn't a control and the window follows the
  pointer. Traffic lights, the toolbar buttons and the address bar are excluded, so clicking them
  never starts a drag.
- Once dragged, the window keeps its position on resize instead of snapping back to centre.
- Horizontally it can hang off either edge, but at least 140px of title bar stays reachable.

At the 1512 × 982 reference desktop the window still renders at a true 1:1 1500 × 854 — the dock's
top is at y 898.4, so the window rests at top 44 with its bottom at 898. (Its Figma-ish resting
position of top 52 would have put the bottom at 906, i.e. 8px into the dock.) On a smaller desktop it
scales down as a unit until it fits the band: at 1280 × 800 it renders at 0.806 with its bottom
sitting exactly on the dock.

## Window placement

The Figma file has the Safari window as a standalone 1500 × 854 frame with no composite showing it on
a desktop, so its placement is a judgement call: centred, as high as the menu bar allows without
pushing into the dock. Tunable via `TOP` / `MENUBAR` / `KEEP_VISIBLE` in the page script.

## Still to build

- `MSK-Portfolio---Shared` → `681:7587` "Main Container" (467 × 814) — the Research Script panel.
