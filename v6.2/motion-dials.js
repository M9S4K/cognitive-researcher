// Motion dials — DialKit 2, for tuning the section transition by hand.
//
// Loaded only for ?dials=1. Every control writes a CSS custom property on the
// panel, which is where research-panel.css reads all of its durations, curves
// and travel from — so nothing here knows anything about the animations
// themselves, and adding a token to the stylesheet is all it takes to make one
// tunable.
//
// v5.2's dials needed Vue, because DialKit 1.x only shipped framework
// bindings. DialKit 2 has a `vanilla` entry with `createDialKit` and
// `createDialRoot`, so this is plain ES modules from esm.sh: no Vue, no
// importmap, no build step, and nothing loaded at all on the shipped page.
//
// Two things it depends on, each of which fails quietly rather than loudly:
//
//   1. `productionEnabled` — esm.sh serves production builds, and DialKit
//      renders nothing in production by default. Without it the panel mounts,
//      writes every property correctly, and shows you an empty corner.
//   2. Numeric dials are tuples, [value, min, max, step]. An object resolves
//      to undefined.

const DIALKIT = 'https://esm.sh/dialkit@2.0.0/vanilla';
const STYLES = 'https://esm.sh/dialkit@2.0.0/vanilla/styles.css';

const rp = document.getElementById('rp');
if (!rp) throw new Error('[dials] no panel to tune');

/* --- The spring, solved here ---------------------------------------------
   CSS has no spring(), so the stylesheet carries a linear() sampled from one.
   A dial that only changed the duration would leave the curve behind, so the
   curve is re-solved on every change: displacement of a damped harmonic
   oscillator released from rest, sampled and thinned to the points that
   actually bend. Same maths that produced the authored default. */
function springCurve(stiffness, damping, mass) {
  const w0 = Math.sqrt(stiffness / mass);
  const zeta = damping / (2 * Math.sqrt(stiffness * mass));

  // Position at t, for the underdamped and overdamped cases.
  let at;
  if (zeta < 1) {
    const wd = w0 * Math.sqrt(1 - zeta * zeta);
    at = (t) => 1 - Math.exp(-zeta * w0 * t) * (Math.cos(wd * t) + (zeta * w0 / wd) * Math.sin(wd * t));
  } else {
    at = (t) => 1 - (1 + w0 * t) * Math.exp(-w0 * t);
  }

  // Settled when it stays within a thousandth of its target.
  let dur = 4;
  while (dur > 0.05 && Math.abs(at(dur) - 1) < 1e-3) dur -= 0.004;
  dur = Math.min(4, dur + 0.004);

  const N = 200;
  const pts = Array.from({ length: N + 1 }, (_, i) => at((dur * i) / N));

  // Thin: keep a point only where a straight line from the last kept one
  // would drift more than 0.1% off the curve.
  const keep = [[0, pts[0]]];
  let i = 1;
  while (i < pts.length) {
    const [x0, y0] = keep[keep.length - 1];
    let j = i;
    while (j + 1 < pts.length) {
      const x1 = (j + 1) / N;
      const y1 = pts[j + 1];
      let ok = true;
      for (let k = i; k <= j + 1; k += 1) {
        const xk = k / N;
        const yk = x1 === x0 ? y1 : y0 + ((y1 - y0) * (xk - x0)) / (x1 - x0);
        if (Math.abs(yk - pts[k]) > 0.001) { ok = false; break; }
      }
      if (!ok) break;
      j += 1;
    }
    keep.push([j / N, pts[j]]);
    i = j + 1;
  }

  const stops = keep.map(([p, y]) => `${y.toFixed(4)} ${(p * 100).toFixed(1)}%`).join(', ');
  return { css: `linear(${stops})`, ms: Math.round(dur * 1000), zeta, points: keep.length };
}

/* --- Reading the stylesheet's own values ---------------------------------
   The panel never invents a default; the authored CSS is the source of truth
   for where the dials start. */
const read = (prop) => getComputedStyle(rp).getPropertyValue(prop).trim();
const msNum = (prop, fallback) => {
  const m = /(-?[\d.]+)\s*(m?s)/.exec(read(prop));
  if (!m) return fallback;
  return parseFloat(m[1]) * (m[2] === 's' ? 1000 : 1);
};
const pxNum = (prop, fallback) => {
  const m = /(-?[\d.]+)/.exec(read(prop));
  return m ? parseFloat(m[1]) : fallback;
};
const bezier = (prop, fallback) => {
  const parts = (read(prop).match(/-?[\d.]+/g) || []).slice(0, 4).map(Number);
  return parts.length === 4 ? parts : fallback;
};

let dialkit;
try {
  const link = document.createElement('link');
  link.rel = 'stylesheet';
  link.href = STYLES;
  document.head.appendChild(link);
  dialkit = await import(DIALKIT);
} catch (error) {
  // The dials need the network; the prototype itself does not. Say so, rather
  // than leaving a ?dials=1 URL that looks like it simply did nothing.
  console.warn('[dials] DialKit could not be loaded — the panel needs network access.', error);
  throw error;
}

const { createDialKit, createDialRoot } = dialkit;

// A dial only changes the *next* transition, so changing one has to run one.
const replay = () => rp.dispatchEvent(new CustomEvent('ria:replay'));
let settle;
const replayWhenSettled = () => {
  window.clearTimeout(settle);
  settle = window.setTimeout(replay, 240);
};

const CONFIG = {
  section: {
    // The authored spring, as a real spring control: DialKit 2 solves and
    // draws it, and the curve below is re-solved from the same three numbers.
    move: { type: 'spring', stiffness: 100, damping: 17, mass: 1 },
    /* The fade is deliberately not sprung — see the stylesheet.
       DialKit's easing control measures duration in SECONDS (its own default
       is 0.3, and the slider is capped at 2), so the millisecond value the
       stylesheet is written in has to be converted on the way in and back on
       the way out. Passing 460 straight in put the dial past the end of its
       own range: dragging it snapped to 1.65, which apply() then wrote out as
       `--rp-fade-ms: 2ms` and collapsed the cross-fade to a cut. */
    fade: {
      type: 'easing',
      duration: msNum('--rp-fade-ms', 460) / 1000,
      ease: bezier('--rp-fade', [0.33, 0, 0.2, 1]),
    },
    travel: [pxNum('--rp-shift', 8), 0, 40, 1],
    titleTravel: [pxNum('--rp-shift-title', 5), 0, 24, 1],
  },
  /* The other half of the motion. The panel reads each of these at the moment
     it uses them, so these take effect on the next gesture — no replay. */
  scroll: {
    // How far a section carries past its last line. This is the scroll range:
    // it is both the blank the line comes to rest above, and the overflow
    // below which a section counts as fitting and a gesture changes section
    // instead of scrolling.
    range: [pxNum('--rp-tail', 112), 0, 240, 4],
    // How long the panel takes to bring a newly live beat into view.
    snapMs: [msNum('--rp-snap-ms', 460), 80, 1200, 20],
    // The shape of that move. 1 is a linear drift; 3 leaves at speed and
    // coasts in; 5 is gone before you saw it go.
    snappiness: [pxNum('--rp-snap', 3), 1, 6, 0.1],
    // How far past the notes pad a revealed beat comes to rest.
    lead: [pxNum('--rp-reveal-lead', 28), 0, 120, 2],
    // Wheel events closer together than this are one gesture.
    gestureGap: [msNum('--rp-gesture-gap', 90), 20, 300, 10],
    // The resistance at either end of a section: how much wheel it takes
    // before the script lets go, how far it stretches while you push, and
    // how long it takes to spring back if you stop short.
    band: [pxNum('--rp-band', 60), 0, 240, 5],
    bandHold: [msNum('--rp-band-hold', 140), 0, 600, 20],
    bandPull: [pxNum('--rp-band-pull', 12), 0, 48, 1],
    bandBack: [msNum('--rp-band-back', 320), 80, 900, 20],
  },
  countdown: {
    seconds: [msNum('--rp-arm-ms', 3000) / 1000, 1, 8, 0.5],
  },
  replayNow: { type: 'action', label: 'Replay' },
  copyCss: { type: 'action', label: 'Copy CSS' },
};

let latest = null;
let curve = null;

function apply(v) {
  latest = v;
  const s = v.section.move;
  curve = springCurve(s.stiffness ?? 100, s.damping ?? 17, s.mass ?? 1);

  rp.style.setProperty('--rp-spring', curve.css);
  rp.style.setProperty('--rp-spring-ms', `${curve.ms}ms`);
  rp.style.setProperty('--rp-fade-ms', `${Math.round(v.section.fade.duration * 1000)}ms`);
  if (v.section.fade.ease) {
    rp.style.setProperty('--rp-fade', `cubic-bezier(${v.section.fade.ease.join(', ')})`);
  }
  rp.style.setProperty('--rp-shift', `${Math.round(v.section.travel)}px`);
  rp.style.setProperty('--rp-shift-title', `${Math.round(v.section.titleTravel)}px`);

  rp.style.setProperty('--rp-tail', `${Math.round(v.scroll.range)}px`);
  rp.style.setProperty('--rp-snap-ms', `${Math.round(v.scroll.snapMs)}ms`);
  rp.style.setProperty('--rp-snap', String(v.scroll.snappiness));
  rp.style.setProperty('--rp-reveal-lead', `${Math.round(v.scroll.lead)}px`);
  rp.style.setProperty('--rp-gesture-gap', `${Math.round(v.scroll.gestureGap)}ms`);
  rp.style.setProperty('--rp-band', `${Math.round(v.scroll.band)}px`);
  rp.style.setProperty('--rp-band-hold', `${Math.round(v.scroll.bandHold)}ms`);
  rp.style.setProperty('--rp-band-pull', `${Math.round(v.scroll.bandPull)}px`);
  rp.style.setProperty('--rp-band-back', `${Math.round(v.scroll.bandBack)}ms`);

  rp.style.setProperty('--rp-arm-ms', `${Math.round(v.countdown.seconds * 1000)}ms`);
}

async function copyCss() {
  if (!latest || !curve) return;
  const v = latest;
  const s = v.section.move;
  const indented = curve.css
    .replace(/^linear\(/, 'linear(\n    ')
    .replace(/\)$/, '\n  )')
    .replace(/((?:[^,]*,){4}[^,]*),\s*/g, '$1,\n    ');
  const css = [
    ':root {',
    `  /* spring ${s.stiffness} / ${s.damping} / ${s.mass}`
      + ` — damping ratio ${curve.zeta.toFixed(3)}, settled at ${curve.ms}ms,`,
    `     sampled into ${curve.points} points */`,
    `  --rp-spring-ms: ${curve.ms}ms;`,
    `  --rp-spring: ${indented};`,
    `  --rp-shift: ${Math.round(v.section.travel)}px;`,
    `  --rp-shift-title: ${Math.round(v.section.titleTravel)}px;`,
    `  --rp-fade-ms: ${Math.round(v.section.fade.duration * 1000)}ms;`,
    `  --rp-fade: cubic-bezier(${v.section.fade.ease.join(', ')});`,
    '',
    `  --rp-tail: ${Math.round(v.scroll.range)}px;`,
    `  --rp-snap-ms: ${Math.round(v.scroll.snapMs)}ms;`,
    `  --rp-snap: ${v.scroll.snappiness};`,
    `  --rp-reveal-lead: ${Math.round(v.scroll.lead)}px;`,
    `  --rp-gesture-gap: ${Math.round(v.scroll.gestureGap)}ms;`,
    `  --rp-band: ${Math.round(v.scroll.band)}px;`,
    `  --rp-band-hold: ${Math.round(v.scroll.bandHold)}ms;`,
    `  --rp-band-pull: ${Math.round(v.scroll.bandPull)}px;`,
    `  --rp-band-back: ${Math.round(v.scroll.bandBack)}ms;`,
    `  --rp-arm-ms: ${Math.round(v.countdown.seconds * 1000)}ms;`,
    '}',
  ].join('\n');
  try {
    await navigator.clipboard.writeText(css);
    console.log('[dials] copied to clipboard:\n' + css);
  } catch {
    console.log('[dials] clipboard blocked, here it is:\n' + css);
  }
}

createDialRoot({ position: 'bottom-right', defaultOpen: true, productionEnabled: true });

const dials = createDialKit('Section motion', CONFIG, {
  /* Bumped whenever an authored default changes, because a saved store wins
     over the stylesheet and would quietly hold the old value — that is how a
     store written before the fade was in seconds restored 460 as 460s. */
  persist: { key: 'ria-v62-dials-3', storage: 'localStorage', presets: true },
  onAction: (action) => {
    if (action === 'replayNow') replay();
    else if (action === 'copyCss') copyCss();
  },
});

let first = true;
let lastMove = null;
dials.subscribe((v) => {
  apply(v);
  // Applying the stylesheet's own values on mount is not a change worth
  // replaying.
  if (first) { first = false; lastMove = JSON.stringify(v.section); return; }
  // Only the section transition needs a replay to be seen. Dragging a scroll
  // dial and having the panel jump sections under you is the opposite of
  // useful — those show themselves on your next gesture.
  const move = JSON.stringify(v.section);
  if (move === lastMove) return;
  lastMove = move;
  replayWhenSettled();
});

// Handy from the console while tuning: riaDials.setValue('section.travel', 14),
// riaDials.getValues(), riaDials.resetValues().
window.riaDials = dials;

console.log('[dials] ready — spring is re-solved on every change; "Copy CSS" gives you the block to paste back into research-panel.css');
