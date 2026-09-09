/* ---------------------------------------------------------------------------
   v6.1 — Research Script panel behaviour

   Nothing here runs on a timer. Ria only moves when she is moved, by one of
   four routes that all land on advance():

     → / ↓ / ↵            keyboard
     the cue              an invisible button beside the Teams search box, so
                          the script can be driven mid-call without anyone
                          seeing a control being pressed
     the next-section link
     clicking a beat

   The script is one scrolling document. Advancing past the last beat of a
   section arms the link; the next move scrolls to the next section, which is
   why the label says what it says.

   Four states, read off the thirteen Figma frames on page 642:25878:

     idle       footer bar on show, Start Recording
     recording  Pause in the header, RIA IS TAKING NOTES in the section bar,
                one beat live at a time, chips under it
     paused     End + Resume, live badge gone
     notes-open the drawer rides up over the script

   Progression rule from the frames: a spent beat drops to 10% opacity;
   everything still ahead of the live one stays lit. A beat can also be marked
   covered by an earlier answer — that is why "Where are you from?" is dim
   from frame 7 onwards while the beats after it are not.

   "Your notes" is the researcher's own document — paragraphs, bullets and
   numbered lists, each block stamped. Ria's notes are taken silently and are
   never shown here.
--------------------------------------------------------------------------- */
(function () {
  'use strict';

  /* --- Script -------------------------------------------------------------
     Sections 1 and 2 are the copy in the frames verbatim. Sections 3 to 5
     come from the Kingston interview script already in the repo, kept in
     the same shape. --------------------------------------------------- */
  var SCRIPT = [
    {
      name: 'Section 1 - Intro',
      kind: 'prose',
      beats: [
        { text: 'Thank you for allowing me to observe your session today. As a reminder, I am here purely as a silent observer. I will not speak, interact with your participant, or intervene at any point during the session.' },
        { text: 'I will be taking brief observational notes for my own research purposes only. Once your session has finished and your participant has left, I would welcome 5 to 10 minutes of your time for a short debrief if you are willing, where I may ask you a few questions about your experience running the session.' },
        { text: 'You are free to decline the debrief at any point. Do you have any questions before we begin?' }
      ]
    },
    {
      name: 'Section 2 - Warm up',
      kind: 'questions',
      beats: [
        /* She answers "where are you from" on the way through this one,
           which is why beat 4 goes dim without ever going live. */
        { text: 'Could you please tell me about yourself?', covers: [3], quote: 'I\u2019m a product designer, mostly. I\u2019m doing a masters at the moment but honestly that\u2019s the smaller half of my week \u2014 work comes first and the course fits around it.' },
        { text: 'What course are you studying?', chips: ['which uni?', 'course length?'], quote: 'HCI, the MSc. I\u2019m not really learning to design \u2014 I\u2019ve been doing that for years. I\u2019m learning to prove I can.' },
        { text: 'Do you have any work experience?', chips: ['how long?'], quote: 'Six, near enough. All agency though. I\u2019ve never sat inside a product team, which I think is the gap on my CV.' },
        { text: 'Where are you from?', quote: 'I\u2019m not from London originally. I came down for the job and then just\u2026 stayed, really.' }
      ]
    },
    {
      name: 'Section 3 - Daily life',
      kind: 'questions',
      beats: [
        /* The answer to this one is also the answer to "what has been the most
           challenging part?" four questions later, so Ria marks that one spent
           rather than making him say it twice. */
        { text: 'What does a typical day or week look like for you?', covers: [3], quote: 'Studio Monday to Wednesday, campus Thursday, and the coursework is whatever is left of the weekend.' },
        { text: 'How do you usually balance studying, assignments, and your personal life?', quote: 'I don\u2019t balance it, I defer it. The assignment gets the hours nothing else wanted.' },
        { text: 'What do you enjoy most about being a student at Kingston?' },
        { text: 'What has been the most challenging part?', chips: ['deadlines?', 'group work?'], quote: 'Group work, easily. Everyone else can meet on a Tuesday afternoon and I cannot.' },
        { text: 'Was there anything you wanted to capture or do during the session that you could not get to?' }
      ]
    },
    {
      name: 'Section 4 - Challenges',
      kind: 'questions',
      beats: [
        { text: 'What is the hardest part of the week?' },
        { text: 'When did you last redo work you had already done?', chips: ['what triggered it?'], quote: 'A whole flow, twice. The brief changed after sign-off and nobody thought to tell me.' },
        { text: 'What slows a project down most often?' },
        { text: 'What have you stopped trying to fix?' }
      ]
    },
    {
      name: 'Section 5 - Wrap-up',
      kind: 'questions',
      beats: [
        { text: 'If one thing changed tomorrow, what would it be?', quote: 'One place where the decision and the reason for it live together. That is the whole wish.' },
        { text: 'Is there anything I should have asked?' },
        { text: 'Anyone else I should speak to?' }
      ]
    }
  ];

  var PANEL_W = 397;
  var PANEL_H = 800;
  /* The bottom of the Teams meeting toolbar (34 menu bar + 51.554 top bar
     + 66.406 toolbar), plus a margin. This is where a docked panel lands. */
  var DOCK_TOP = 151.96 + 16;

  /* --- Motion tokens -------------------------------------------------------
     Every number the movement is made of lives in research-panel.css, and is
     read here at the moment it is used rather than copied into a constant.
     That is what lets ?dials=1 retune the scroll while the session is running:
     the dial writes the property, the next gesture reads it. */
  /* --- Elements ----------------------------------------------------------- */
  var rp       = document.getElementById('rp');
  var elBody   = document.getElementById('rp-body');
  var elName   = document.getElementById('rp-secname');
  var elSay    = document.getElementById('rp-announce');
  var elDoc    = document.getElementById('rp-note-doc');
  var elNoteScroll = document.getElementById('rp-notes-body');
  var btnStart = document.getElementById('rp-start');
  var elNext   = document.getElementById('rp-next');
  var elClock  = document.getElementById('rp-clock');
  var elLive   = document.getElementById('rp-live-label');
  var btnPause = document.getElementById('rp-pause');
  var btnResume = document.getElementById('rp-resume');
  var btnEnd   = document.getElementById('rp-end');
  var btnNotes = document.getElementById('rp-notes-toggle');
  var btnCue   = document.getElementById('cue');
  var btnCueBack = document.getElementById('cue-back');
  var frame    = document.getElementById('viewport');
  var zones    = document.getElementById('dock-zones');
  var elDone   = document.getElementById('rp-done');
  var elTips   = document.getElementById('rp-tips');
  var elJump   = document.getElementById('jumpcue');
  var elQuoteFlash = document.getElementById('rp-quote-flash');
  var elScript = document.getElementById('rp-script');
  var elScriptBody = document.getElementById('rp-script-body');
  var btnScript = document.getElementById('rp-transcript');
  var chrome   = document.querySelectorAll('.rp-header, .rp-secbar, .rp-body, .rp-next, .rp-notes');
  var elFollow = document.getElementById('followup');
  var elFollowChips = document.getElementById('followup-chips');
  var elFollowNote = document.getElementById('followup-note');
  /* The note under the chips is a fact about what Ria's probes are, not about
     any one set of them, so it is said on the first offer and not again. */
  var followNoteSpent = false;

  /* One reader for all of them. Values written by the dials land in rp's own
     style attribute, which getComputedStyle sees over the :root default. */
  function tok(prop) { return getComputedStyle(rp).getPropertyValue(prop).trim(); }
  function tokNum(prop, fallback) {
    var m = /(-?[\d.]+)/.exec(tok(prop));
    return m ? parseFloat(m[1]) : fallback;
  }
  function tokMs(prop, fallback) {
    var raw = tok(prop);
    var m = /(-?[\d.]+)\s*(m?s)/.exec(raw);
    if (!m) return fallback;
    return parseFloat(m[1]) * (m[2] === 's' ? 1000 : 1);
  }

  /* The blank a section carries after its last line, and the overflow below
     which a section counts as fitting. Same number: an overflow no bigger
     than the tail hides nothing you need to read. */
  function sectionTail() { return tokNum('--rp-tail', 112); }
  function armMs()       { return tokMs('--rp-arm-ms', 3000); }

  /* --- State -------------------------------------------------------------- */
  var mode       = 'idle';   /* idle | recording | paused */
  var sectionIx  = 0;
  var beatIx     = -1;       /* -1 = nothing live in this section yet */
  var armed      = false;   /* section spent; the countdown is running */
  var probed     = false;    /* Ria has offered her follow-ups on this beat */
  var covered    = {};
  /* How many beats each section has spent. beatIx only describes the section
     you are standing in, so on its own it cannot say what a section you have
     scrolled away from looked like — arriving back in one, every question came
     up lit as though it had never been asked. */
  var spent      = {};
  var clockStart = 0;
  var clockPaid  = 0;
  var sections   = [];       /* the rendered .rp-section elements */

  /* The panel is overflow:hidden, which is still scrollable programmatically
     — and the browser scrolls it whenever focus lands on something outside
     its visible area, which is exactly what happens when the notes editor
     takes focus from under the floor. That drags the whole panel up by the
     height of whatever was hidden. Only .rp-body and the notes document are
     allowed to scroll; this pins the panel itself at zero. */
  rp.addEventListener('scroll', function () {
    if (rp.scrollTop || rp.scrollLeft) { rp.scrollTop = 0; rp.scrollLeft = 0; }
  });

  function beatsOf(ix) { return SCRIPT[ix].beats; }

  /* Questions carry one number across the whole script rather than restarting
     each section: Warmup is 1-4, Daily life 5-9, and so on. The Intro is prose
     and contributes none. */
  function numberFrom(ix) {
    var n = 0;
    for (var i = 0; i < ix; i++) if (SCRIPT[i].kind === 'questions') n += SCRIPT[i].beats.length;
    return n;
  }
  function questionNo(si, i) { return numberFrom(si) + i + 1; }
  var TOTAL_QUESTIONS = numberFrom(SCRIPT.length);
  function elapsed() {
    return clockStart ? clockPaid + (Date.now() - clockStart) / 1000 : clockPaid;
  }
  function clockText(secs) {
    var s = Math.max(0, Math.floor(secs));
    return String(Math.floor(s / 60)).padStart(2, '0') + ':' + String(s % 60).padStart(2, '0');
  }
  function stamp() { return clockText(elapsed()); }

  /* The clock under Pause. Half-second ticks for a display that only shows
     seconds: on a whole second the drift shows as a skipped digit. */
  var ticking = 0;
  function paintClock() { elClock.textContent = stamp(); }
  function runClock(on) {
    window.clearInterval(ticking);
    ticking = 0;
    paintClock();
    if (on) ticking = window.setInterval(paintClock, 500);
  }

  /* Ria's moves are visual only — opacity and scroll. Say them too. */
  function say(text) {
    elSay.textContent = '';
    window.setTimeout(function () { elSay.textContent = text; }, 30);
  }

  function setMode(next) {
    mode = next;
    rp.classList.toggle('is-idle', next === 'idle');
    rp.classList.toggle('is-recording', next === 'recording');
    rp.classList.toggle('is-paused', next === 'paused');
    rp.classList.toggle('is-done', next === 'done');
    /* Whichever half of the panel is not on show is out of the tab order as
       well as out of sight. */
    elDone.inert = next !== 'done';
    Array.prototype.forEach.call(chrome, function (el) { el.inert = next === 'done'; });
    /* The badge says what Ria is doing, so a pause has to change it — leaving
       "Ria is taking notes" up while nothing is being recorded is the one
       thing in the panel that would be a lie. */
    elLive.textContent = next === 'paused' ? 'Ria is Paused' : 'Ria is taking notes';
    runClock(next === 'recording');
    /* the footer slides out of sight when recording starts — take it out of
       the tab order too, or Tab lands on a button nobody can see */
    sizeSections();
  }

  /* --- Building the document ---------------------------------------------- */
  function build() {
    var doc = document.createElement('div');
    doc.className = 'rp-doc';

    SCRIPT.forEach(function (sec, si) {
      var wrap = document.createElement('section');
      wrap.className = 'rp-section' + (sec.kind === 'prose' ? ' rp-section--prose' : '');
      wrap.dataset.section = String(si);
      wrap.setAttribute('aria-label', sec.name);

      var beats = document.createElement('div');
      beats.className = 'rp-beats rp-beats--' + sec.kind;
      sec.beats.forEach(function (beat, i) {
        var row = document.createElement('div');
        row.className = 'rp-beat';
        row.dataset.beat = String(i);
        if (sec.kind === 'questions') {
          var num = document.createElement('span');
          num.className = 'num';
          num.textContent = questionNo(si, i) + '.';
          row.appendChild(num);
        }
        var txt = document.createElement('span');
        txt.className = 'txt';
        txt.textContent = beat.text;
        row.appendChild(txt);
        beats.appendChild(row);
      });
      wrap.appendChild(beats);

      /* Scrolling on past the end of a section is the one gesture the panel
         asks for that nothing on it suggests. It is said once, under the
         first section's last line where the hand is already heading, and it
         goes the first time the gesture works. */
      if (si === 0) {
        var swipe = document.createElement('p');
        swipe.className = 'rp-swipehint';
        swipe.id = 'rp-swipehint';
        swipe.textContent = 'Swipe down to the next section';
        wrap.appendChild(swipe);
      }

      doc.appendChild(wrap);
      sections.push(wrap);
    });

    elBody.appendChild(doc);
  }

  /* --- Painting ------------------------------------------------------------ */
  function paint() {
    sections.forEach(function (sec, si) {
      var rows = sec.querySelectorAll('.rp-beat');
      Array.prototype.forEach.call(rows, function (row, i) {
        /* One mark per section: the live beat where there is one, and the
           high-water mark everywhere else. A section you skipped past without
           answering stays lit, which is the truth about it. */
        var mark = (si === sectionIx && beatIx >= 0) ? beatIx : (spent[si] || 0);
        var live = si === sectionIx && beatIx === i;
        var done = i < mark;
        row.classList.toggle('is-done', done);
        row.classList.toggle('is-live', live);
        row.classList.toggle('is-covered', !!covered[si + ':' + i] && !live);
        var chips = row.querySelector('.rp-chips');
        if (chips && !live) chips.remove();
      });
    });
  }

  /* `back` displaces the title downward instead of up, so it always moves
     the way the body under it is moving. */
  function setHeading(ix, back) {
    if (elName.textContent === SCRIPT[ix].name) return;
    var bar = elName.parentElement;
    elName.textContent = SCRIPT[ix].name;   /* the name carries its number */
    bar.classList.remove('is-swapping', 'is-back');
    void bar.offsetWidth;
    bar.classList.toggle('is-back', !!back);
    bar.classList.add('is-swapping');
  }

  /* Ria's probes surface on the call stage as well as under the beat —
     Figma 651:27776 — because that is where the researcher is looking. */
  function showFollowUp(chips) {
    elFollowChips.innerHTML = '';
    chips.forEach(function (label) {
      var b = document.createElement('b');
      b.textContent = label;
      elFollowChips.appendChild(b);
    });
    /* The walk shows the note every time it demonstrates a probe but never
       uses it up: the participant has to still get it on their own first
       offer, once the session is actually running. */
    elFollowNote.hidden = followNoteSpent;
    if (!preview) followNoteSpent = true;
    elFollow.hidden = false;
  }
  function hideFollowUp() {
    elFollow.hidden = true;
    elFollowChips.innerHTML = '';
  }

  function showChips() {
    if (beatIx < 0) return;
    var beat = beatsOf(sectionIx)[beatIx];
    if (!beat || !beat.chips) return;
    var row = sections[sectionIx].querySelector('.rp-beat[data-beat="' + beatIx + '"]');
    if (!row || row.querySelector('.rp-chips')) return;
    var box = document.createElement('span');
    box.className = 'rp-chips';
    beat.chips.forEach(function (label) {
      var chip = document.createElement('span');
      chip.className = 'rp-chip';
      chip.textContent = label;
      box.appendChild(chip);
    });
    row.appendChild(box);
  }

  /* readPad is the top of the notes drawer's fade: nothing live should sit
     below it, or it reads through a gradient. Measured from the body's
     bottom, which is the script card's box at 792 either way — the card is
     clipped when the pad opens, not resized, so the body's box never moves.
     The fade is 84 tall and pinned to the cut in both states, so both of
     these are just "the cut, less the ramp":
       collapsed  cut at 765, fade top 681  ->  111 from the card's box
       open       cut at 615, fade top 531  ->  261                        */
  function readPadOpen() { return 261; }
  function readPad() {
    return rp.classList.contains('notes-open') ? readPadOpen() : 111;
  }

  /* A section is exactly one screenful: what you can see of the body at rest,
     which is its height less the padding that holds the first beat clear of
     the section title. Measuring the whole box instead counted that padding
     twice — every section, however short, then overflowed by 79px and showed
     a scrollbar for a screen of nothing.

     The 112px tail lives inside this height, not on top of it (the box is
     border-box), so a section that fits does not scroll at all. */
  function sizeSections() {
    var padTop = parseFloat(getComputedStyle(elBody).paddingTop) || 0;
    var h = Math.max(240, elBody.clientHeight - padTop);
    rp.style.setProperty('--rp-view', h + 'px');
    fitNotesRoom();
  }

  /* The most the open pad can ever ask for: enough that a section's last line
     clears it by the same 20px it clears the collapsed strip by. */
  var NOTES_ROOM_MAX = 150;   /* 261 - 111 */

  /* But it only ever asks for what it actually covers. The room is measured
     against the section on screen: how far its last line would sit below the
     top of the open pad's fade once the section has been scrolled as far as
     it goes on its own. A section that already ends above that line needs
     nothing, and gets nothing — no extra scroll, and so no scrollbar on a
     question list you can read whole. */
  function fitNotesRoom() {
    var sec = sections[sectionIx];
    if (!sec) return;
    var body = sec.firstElementChild;
    if (!body) return;

    var padTop = parseFloat(getComputedStyle(elBody).paddingTop) || 0;
    var view = elBody.clientHeight;
    /* The section's real content, not its height: the tail is padding, and
       a short section is padded out to a screenful by its min-height. */
    var content = body.getBoundingClientRect().bottom - sec.getBoundingClientRect().top;
    /* Where the content bottom comes to rest with the pad shut. */
    var reach = padTop + sec.offsetHeight - view;   /* the scroll it has already */
    var rests = padTop + content - Math.max(0, reach);
    var clear = view - readPadOpen();

    var room = Math.max(0, Math.min(NOTES_ROOM_MAX, Math.round(rests - clear)));
    rp.style.setProperty('--rp-notes-room', room + 'px');
  }

  /* --- Scrolling and section changes ----------------------------------------
     One section is on screen at a time. Inside a section that does not fit,
     the wheel is just the wheel — the browser scrolls it, clamped by the fact
     that there is nothing else in the scroller. At either end of a section a
     gesture is worth one section, and that move is a cross-fade: the one you
     are leaving drifts up as it goes, the one arriving drifts up into place.

     The gesture detection is v5.2's (V5.2-CHANGES.md §14): a gesture ends when
     the hand does, not when the events do, so a 90ms gap and the shape of the
     deltas both count. */

  /* A section's trailing air, how long a gesture stays one gesture, and how
     long the panel takes to bring a live beat into view — all read from
     --rp-tail, --rp-gesture-gap and --rp-snap-ms at the moment they are
     wanted, so ?dials=1 can change them mid-session. */

  var landing = 0;
  function stopLanding() { window.clearTimeout(landing); landing = 0; }
  function locked() { return !!landing; }

  /* An eased scroll inside the current section, for keeping a live beat in
     view. Driven on a timer: requestAnimationFrame does not run in a
     background tab, and a landing that never finished would stay flagged. */
  function landOn(top, now) {
    var far = elBody.scrollHeight - elBody.clientHeight;
    var to = Math.max(0, Math.min(top, far));
    if (Math.abs(elBody.scrollTop - to) < 1) { stopLanding(); return; }
    /* The panel taking itself to the end of a section answers the swipe
       hint: what it was pointing at is on screen, and a line asking for a
       gesture you have already arrived at is just something left on.

       "The end" is the hint coming fully into view, not scrollTop hitting its
       maximum — a landing stops at the last beat, which is a section's worth
       of trailing air short of the bottom, so the maximum is never reached by
       the panel's own scrolling. */
    if (far > 0 && hintInViewAt(to)) dropSwipeHint(true);
    stopLanding();
    if (now === true) { elBody.scrollTop = to; return; }
    var from = elBody.scrollTop;
    /* Both halves of the move are read once, at the start: a dial dragged
       mid-landing should change the next one, not warp this one. */
    var span = Math.max(1, tokMs('--rp-snap-ms', 460));
    var snap = Math.max(1, tokNum('--rp-snap', 3));
    var started = performance.now();
    function step() {
      var t = Math.min(1, (performance.now() - started) / span);
      /* An ease-out: it leaves at speed and coasts in. The exponent is the
         snappiness — 1 is a linear drift, 5 is gone before you saw it go. */
      var e = 1 - Math.pow(1 - t, snap);
      elBody.scrollTop = from + (to - from) * e;
      if (t < 1) landing = window.setTimeout(step, 16);
      else stopLanding();
    }
    landing = window.setTimeout(step, 0);
  }

  /* Mount a section, cross-fading out whatever was there. */
  /* Whatever is mounted is what leaves — read off the DOM, not off sectionIx,
     which a caller may already have moved. */
  /* Matches --rp-spring-ms: the leaving section is only unmounted once its
     spring has settled. */
  /* Read from the stylesheet rather than duplicated here, so the dials can
     change the spring's length and the unmount still follows it. */
  function sectionFadeMs() {
    var raw = getComputedStyle(rp).getPropertyValue('--rp-spring-ms').trim();
    var n = parseFloat(raw) || 876;
    return /\ds\s*$/.test(raw) && !/ms\s*$/.test(raw) ? n * 1000 : n;
  }

  /* Gone for good on the first section change, however it was made — the
     swipe, the countdown, the cue or the jump all count as "the user did
     that".

     keepSpace fades it without taking it out of the flow. It is the last
     thing in the section, so removing it while that section is still on
     screen and scrolled to the bottom would shorten the scroller and pull
     everything above it down by the hint's own height. */
  /* Where the hint will sit once a landing at `to` has finished: its bottom
     in the scroller's own coordinates, against the bottom of the view. */
  function hintInViewAt(to) {
    var hint = document.getElementById('rp-swipehint');
    if (!hint || hint.classList.contains('is-going')) return false;
    var h = hint.getBoundingClientRect(), b = elBody.getBoundingClientRect();
    return (h.bottom - b.top) + elBody.scrollTop <= to + elBody.clientHeight;
  }

  function dropSwipeHint(keepSpace) {
    var hint = document.getElementById('rp-swipehint');
    if (!hint) return;
    hint.classList.add('is-going');
    if (keepSpace) return;
    window.setTimeout(function () { if (hint.parentNode) hint.remove(); }, 260);
  }

  function showSection(ix, animate) {
    var el = sections[ix];
    var back = ix < sectionIx;
    sectionIx = ix;

    /* Where the reader actually was. The section that is leaving goes
       position:absolute at the top of the document while the scroller resets
       to zero, so unless it is held back by exactly the distance that was
       scrolled away it jumps down by that much on the first frame of its own
       fade — 128px at the end of a long section, under an 8px drift. That
       jump was the jitter. It is not a timing problem and no easing curve
       could have hidden it. */
    var wasAt = elBody.scrollTop;
    /* Where the stretch had got to. The pull lives on the document, which the
       arriving section is also inside, so it cannot simply stay — but snapping
       it back to zero and *then* starting the cross-fade is two movements
       where the hand made one. Instead the leaving section takes the stretch
       with it, in its own `top`, and the document's pull goes to zero in the
       same frame. Nothing on screen moves at the handover; the section just
       carries on from where it was pulled to. */
    var wasPulled = pullNow();
    releaseBand(true);

    sections.forEach(function (other) {
      if (other === el || !other.classList.contains('is-on')) return;
      other.classList.remove('is-on', 'is-entering', 'is-back');
      if (!animate) return;
      other.classList.add('is-leaving');
      other.style.top = (-wasAt + wasPulled) + 'px';
      if (back) other.classList.add('is-back');
      window.setTimeout(function () {
        other.classList.remove('is-leaving', 'is-back');
        other.style.top = '';
      }, sectionFadeMs());
    });
    el.classList.remove('is-leaving', 'is-entering', 'is-back');
    el.style.top = '';
    el.classList.add('is-on');
    if (animate) {
      void el.offsetWidth;
      if (back) el.classList.add('is-back');
      el.classList.add('is-entering');
    }

    dropSwipeHint();
    stopLanding();
    elBody.scrollTop = 0;
    elBody.classList.remove('is-scrolled');
    setHeading(ix, back);
    fitNotesRoom();
  }

  /* Keep the live beat in view. */
  function reveal(si, i) {
    if (locked()) return;
    var row = sections[si].querySelector('.rp-beat[data-beat="' + i + '"]');
    if (!row) return;
    var box = elBody.getBoundingClientRect();
    var it = row.getBoundingClientRect();
    var pad = readPad();
    var lead = tokNum('--rp-reveal-lead', 28);
    if (it.bottom > box.bottom - pad) {
      landOn(elBody.scrollTop + (it.bottom - (box.bottom - pad)) + lead);
    } else if (it.top < box.top) {
      landOn(elBody.scrollTop + (it.top - box.top) - 8);
    }
  }

  /* The top of the document dissolves under the section bar only while it is
     actually crossing it — at rest a section sits at scrollTop 0 and its
     first question must render whole. */
  /* The thumb shows itself while a scroller is moving and fades back out
     three quarters of a second after it stops. */
  function showThumb(el) {
    el.classList.add('is-scrolling');
    window.clearTimeout(el._thumb);
    el._thumb = window.setTimeout(function () { el.classList.remove('is-scrolling'); }, 750);
  }

  elBody.addEventListener('scroll', function () {
    elBody.classList.toggle('is-scrolled', elBody.scrollTop > 2);
    showThumb(elBody);
  }, { passive: true });

  elNoteScroll.addEventListener('scroll', function () { showThumb(elNoteScroll); }, { passive: true });

  var lastWheel = 0, peakDelta = 0, faded = false, startedAtEdge = false, snapped = false;

  /* --- The rubber band ------------------------------------------------------
     At either end of a section the wheel has nowhere to go, so it goes into
     stretching the script instead. Push far enough and it lets go; stop short
     and it springs back, having said "that is the end" without taking you
     anywhere you did not ask to go.

     The pull is asymptotic — band / (band + trigger) — so the first push moves
     it most and it never runs past its own limit however hard you shove. */
  var band = 0, bandDir = 0, bandRelease = 0, bandSince = 0;

  function pullNow() {
    return parseFloat(elBody.style.getPropertyValue('--rp-pull')) || 0;
  }

  function pullBand(dir, amount) {
    var trigger = Math.max(1, tokNum('--rp-band', 60));
    var reach = tokNum('--rp-band-pull', 12);
    var at = reach * (amount / (amount + trigger));
    elBody.classList.remove('is-springing');
    elBody.style.setProperty('--rp-pull', (-dir * at).toFixed(2) + 'px');
  }

  /* now = true when the section is changing under it: the pull has to be gone
     before the cross-fade starts, or it animates from a displaced position. */
  function releaseBand(now) {
    window.clearTimeout(bandRelease);
    bandRelease = 0;
    band = 0;
    bandDir = 0;
    bandSince = 0;
    if (!elBody.style.getPropertyValue('--rp-pull')) return;
    elBody.classList.toggle('is-springing', now !== true);
    elBody.style.setProperty('--rp-pull', '0px');
    if (now === true) elBody.classList.remove('is-springing');
  }

  elBody.addEventListener('wheel', function (event) {
    if (Math.abs(event.deltaY) <= Math.abs(event.deltaX)) return;

    var now = Date.now();
    var size = Math.abs(event.deltaY);
    /* Two ways to know a new gesture has started. A gap in the events is one —
       but a trackpad keeps sending for over a second after the fingers lift,
       and a swipe landing on that tail would be read as part of it. The other
       is the shape of the deltas: a swipe ramps up, peaks, then decays, and
       only the decay is inertia. */
    var fresh = now - lastWheel > tokMs('--rp-gesture-gap', 90);
    lastWheel = now;
    if (fresh) { peakDelta = size; faded = false; }
    else {
      if (size > peakDelta) peakDelta = size;
      if (size < peakDelta * 0.25) faded = true;
      else if (faded && size > peakDelta * 0.5) fresh = true;
    }

    var dir = event.deltaY > 0 ? 1 : -1;
    var far = elBody.scrollHeight - elBody.clientHeight;
    var roomy = far > sectionTail();
    var onEdge = !roomy ||
      (dir > 0 ? elBody.scrollTop >= far - 1 : elBody.scrollTop <= 1);

    if (fresh) { startedAtEdge = onEdge; snapped = false; peakDelta = size; faded = false; }

    /* A gesture that has already changed section is spent: its tail must not
       then scroll the section it has just arrived in. */
    if (snapped) { event.preventDefault(); return; }

    /* Inside a section, the wheel is just the wheel — let the browser have it. */
    if (!onEdge) { stopLanding(); return; }

    event.preventDefault();
    /* Arriving at the end is not the same as asking to leave it: the gesture
       that ran you into the end stops there. The next one moves on. */
    if (!startedAtEdge) return;

    if (fresh || dir !== bandDir) { band = 0; bandDir = dir; bandSince = now; }
    band += size;
    pullBand(dir, band);

    /* Fingers lifted mid-stretch: let it go back. Longer than the gesture gap,
       because inertia is still a hand asking. */
    window.clearTimeout(bandRelease);
    bandRelease = window.setTimeout(function () { releaseBand(); }, 180);

    /* Nowhere to go — the first section's top and the last one's end. It
       still stretches, and that is the whole message. */
    var next = sectionIx + dir;
    if (next < 0 || next >= SCRIPT.length) return;

    /* Two conditions, because one device would always beat the other. A
       trackpad sends a dozen small deltas in the time a mouse sends one notch
       of 100, so distance alone lets a single notch through untouched and
       time alone lets a flick through. It goes when you have pushed both far
       enough and long enough — which is what a rubber band is. */
    if (band < Math.max(1, tokNum('--rp-band', 60))) return;
    if (now - bandSince < tokMs('--rp-band-hold', 140)) return;
    snapped = true;
    goToSection(next);
  }, { passive: false });

  /* --- Progression — every step is caused by an explicit input -------------- */
  function goLive(si, i) {
    var beats = beatsOf(si);
    while (i < beats.length && covered[si + ':' + i]) i += 1;
    if (i >= beats.length) return finishSection();
    disarm();
    if (si !== sectionIx) showSection(si, true);
    beatIx = i;
    spent[si] = Math.max(spent[si] || 0, i);
    probed = false;
    hideFollowUp();
    paint();
    reveal(si, i);
    transcribe('You', beats[i].text);
    say(SCRIPT[si].name + '. ' +
        (SCRIPT[si].kind === 'questions'
          ? 'Question ' + questionNo(si, i) + ' of ' + TOTAL_QUESTIONS + '. '
          : (i + 1) + ' of ' + beats.length + '. ') +
        beats[i].text);
  }

  /* --- "Almost completed" — Figma 688:34761 -------------------------------
     An offer that appears once, after a set question, and takes itself away
     after the stroke under it has run. One number, so moving it is a number.

     The frame's copy names one section in both lines, which cannot both be
     true of the same section — so the names are filled from where the script
     actually is: the section the question belongs to, and the one after it. */
  var CUE_AFTER_Q = 6;
  var cueShown = false;
  var cueTimer = 0;
  /* The eight seconds are a clock the reader can stop. Hovering the offer is
     someone deciding whether to take it, and an offer that expires while you
     are looking at it is the panel deciding for you — so the timer holds, and
     the stroke under the pill holds with it, in CSS, on the same hover. */
  var cueLeft = 8000;
  var cueAt = 0;
  function startCueClock() {
    window.clearTimeout(cueTimer);
    cueAt = Date.now();
    cueTimer = window.setTimeout(hideJump, cueLeft);
  }
  function holdCueClock() {
    if (!cueTimer) return;
    window.clearTimeout(cueTimer);
    cueTimer = 0;
    cueLeft = Math.max(300, cueLeft - (Date.now() - cueAt));
  }

  /* Taking the offer moves the script, and goToSection puts the cue away as
     part of that — which would take the pill with it in the same frame the
     stroke started dimming. So while it is taken the cue ignores everyone
     but its own timer, which is the one that knows how long the dim needs. */
  function hideJump(force) {
    if (!force && elJump.classList.contains('is-taken')) return;
    window.clearTimeout(cueTimer);
    cueTimer = 0;
    elJump.hidden = true;
    elJump.classList.remove('is-taken');
  }

  function showJump(si) {
    var next = SCRIPT[si + 1];
    if (!next) return;
    /* Both lines name the section being offered, as 688:34761 draws it. It is
       "almost completed" because its ground has already been covered by what
       has been said here — which is the same trick as `covers`, one section
       up. Naming the section you are standing in would make the button an
       offer to jump to somewhere you have not got to yet. */
    document.getElementById('jumpcue-label').textContent = next.name + ' almost completed';
    /* The button names the section rather than the whole title — the label
       above already carries the name, and the pill has to stay narrow enough
       to sit clear of the panel floating to its left. It says "Complete
       section 4 now" rather than "Jump to": the offer is to finish the
       section, and jumping is only how you get there. */
    document.getElementById('jumpcue-btn-label').textContent =
      'Complete ' + next.name.split(' - ')[0].toLowerCase() + ' now';
    elJump.hidden = false;
    /* Restart the sweep, and let it be the clock: when it reaches the far
       side of the pill the offer is over. */
    var bar = elJump.querySelector('.jumpcue-bar');
    bar.style.animation = 'none';
    void bar.offsetWidth;
    bar.style.animation = '';
    elJump.classList.remove('is-taken');
    cueLeft = 8000;
    startCueClock();
    say(next.name + ' almost completed. Jump to it if you want to move on.');
  }

  function maybeCue(si, i) {
    if (cueShown || SCRIPT[si].kind !== 'questions') return;
    if (questionNo(si, i) !== CUE_AFTER_Q) return;
    cueShown = true;
    showJump(si);
  }

  function completeBeat(i) {
    var beat = beatsOf(sectionIx)[i];
    if (!beat) return finishSection();
    /* The beat is spent, so the participant has answered it — that answer is
       what the transcript has been catching while you read the next one. */
    transcribe('MK', beat.quote);
    if (beat.covers) {
      beat.covers.forEach(function (c) { covered[sectionIx + ':' + c] = true; });
    }
    maybeCue(sectionIx, i);
    goLive(sectionIx, i + 1);
  }

  /* The one thing on a clock: once the last beat of a section is spent, the
     mark beside the link drains over four seconds and then the script
     scrolls on by itself. Any move — or a pause — cancels it. */
  var armTimer = null;
  function disarm() {
    window.clearTimeout(armTimer);
    armTimer = null;
    armed = false;
    rp.classList.remove('is-arming');
  }

  function arm() {
    armed = true;
    /* The drain's length is --rp-arm-ms, authored in the stylesheet. Writing
       it back here would overwrite whatever the dials had set. */
    rp.classList.remove('is-arming');
    void elNext.offsetWidth;          /* restart the drain */
    rp.classList.add('is-arming');
  }

  function finishSection() {
    beatIx = beatsOf(sectionIx).length;
    spent[sectionIx] = beatIx;
    hideFollowUp();
    if (sectionIx >= SCRIPT.length - 1) {
      disarm();
      paint();
      return say(SCRIPT[sectionIx].name + ' finished. That is the last section.');
    }
    arm();
    paint();
    startCountdown();
    say(SCRIPT[sectionIx].name + ' finished. Scrolling to ' +
        SCRIPT[sectionIx + 1].name + ' in three seconds.');
  }

  function startCountdown() {
    window.clearTimeout(armTimer);
    var from = sectionIx;
    armTimer = window.setTimeout(function () {
      armTimer = null;
      if (mode === 'recording' && armed && sectionIx === from) goToSection(from + 1);
    }, armMs());
  }

  function goToSection(ix) {
    if (ix < 0 || ix >= SCRIPT.length) return;
    hideJump();
    disarm();
    hideFollowUp();
    beatIx = -1;
    probed = false;
    showSection(ix, true);
    paint();
    say(SCRIPT[ix].name + ', section ' + (ix + 1) + ' of ' + SCRIPT.length + '.');
  }

  function jumpTo(si, i) {
    if (mode !== 'recording') return;
    covered = {};
    spent = {};
    for (var s = 0; s <= si; s++) {
      var last = s === si ? i : beatsOf(s).length;
      spent[s] = last;
      for (var k = 0; k < last; k++) {
        var beat = beatsOf(s)[k];
        if (beat.covers) beat.covers.forEach(function (c) { covered[s + ':' + c] = true; });
      }
    }
    disarm();
    goLive(si, i);
  }

  /* The one move. */
  /* One press per thing Ria does. On a beat she has follow-ups for, the
     first press puts her on the question and the second is her offering the
     probes — under the beat, and on the call stage where the researcher is
     actually looking. The press after that moves on. */
  function advance() {
    if (mode === 'idle') return start();
    if (mode !== 'recording') return;
    if (armed) return goToSection(sectionIx + 1);
    if (beatIx < 0) return goLive(sectionIx, 0);

    var beat = beatsOf(sectionIx)[beatIx];
    if (beat && beat.chips && !probed) {
      probed = true;
      showChips();
      showFollowUp(beat.chips);
      return say('Ria suggests following up: ' + beat.chips.join(', ') + '.');
    }
    completeBeat(beatIx);
  }

  function back() {
    if (mode !== 'recording') return;
    if (armed) { disarm(); return goLive(sectionIx, beatsOf(sectionIx).length - 1); }
    if (beatIx > 0) return jumpTo(sectionIx, beatIx - 1);
    if (sectionIx > 0) return jumpTo(sectionIx - 1, beatsOf(sectionIx - 1).length - 1);
  }

  /* --- Session ------------------------------------------------------------- */
  function start() {
    if (mode === 'recording') return;
    setMode('recording');
    clockStart = Date.now();
    say('Recording. Ria is taking notes.');
  }
  function pause() {
    if (mode !== 'recording') return;
    window.clearTimeout(armTimer);      /* the mark freezes where it is */
    armTimer = null;
    clockPaid = elapsed();
    clockStart = 0;
    setMode('paused');
    say('Paused.');
  }
  function resume() {
    if (mode !== 'paused') return;
    clockStart = Date.now();
    setMode('recording');
    if (armed) { arm(); startCountdown(); }
    say('Recording resumed.');
  }
  /* --- Ending it ----------------------------------------------------------
     End does not put the panel back to idle; it hands over to the completion
     screen, which is where the session's own numbers live. Idle comes back
     from there, when the researcher is done reading them. */
  /* The figures the completion frame is drawn around — 707:35243, with the
     question count raised to the full sixteen and the probes it took to get
     there named underneath. A demo that reported whatever the last two minutes
     of clicking happened to produce would put a half-finished session on the
     one screen meant to show a finished one. */
  var DONE = {
    insights: 24,
    questions: 16,
    of: 16,
    probes: 8,
    seconds: 30 * 60 + 49,
  };

  /* The counts arrive under their own steam. Ease-out, so they run at the
     count you cannot read and settle into the one you can — a tally coming to
     rest rather than a number appearing. Driven on a timer, not rAF, for the
     same reason landOn is: rAF does not run in a background tab and a roll
     that never finished would leave a zero on screen.

     Backed off from 900ms on a cubic. Two things made it frantic rather than
     lively: a cubic ease-out spends its first third at a speed no digit
     survives, so the opening was a blur rather than a count; and stepping
     every 16ms redrew three numbers 56 times where about half of those
     changed anything. 1150 on a gentler curve, sampled at 32, is the same
     idea said quietly — you can see it counting now, which is the only
     reason to animate a number at all.

     ROLL_EASE is the exponent: 3 is a cubic, 1 is linear. */
  var ROLL_MS = 1150;
  var ROLL_EASE = 2.1;
  var ROLL_STEP = 32;
  var rollTimers = [];
  function stopRolls() {
    rollTimers.forEach(function (t) { window.clearTimeout(t); });
    rollTimers = [];
  }

  function roll(el, to, fmt) {
    var started = performance.now();
    var shown = null;
    (function step() {
      var t = Math.min(1, (performance.now() - started) / ROLL_MS);
      var text = fmt(to * (1 - Math.pow(1 - t, ROLL_EASE)));
      if (text !== shown) { el.textContent = text; shown = text; }
      if (t < 1) rollTimers.push(window.setTimeout(step, ROLL_STEP));
    }());
  }

  function fillDone() {
    var elIns = document.getElementById('rp-done-insights');
    var elQ = document.getElementById('rp-done-q');
    var elTime = document.getElementById('rp-done-time');
    stopRolls();
    document.getElementById('rp-done-qof').textContent = '/' + DONE.of;
    document.getElementById('rp-done-probes').textContent = '+' + DONE.probes + ' probes';

    var whole = function (n) { return String(Math.round(n)); };
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
      elIns.textContent = whole(DONE.insights);
      elQ.textContent = whole(DONE.questions);
      elTime.textContent = clockText(DONE.seconds);
      return;
    }

    elIns.textContent = '0';
    elQ.textContent = '0';
    elTime.textContent = clockText(0);
    /* Started just after the metrics chunk begins its own entrance, so the
       numbers are already moving by the time you can read them. */
    rollTimers.push(window.setTimeout(function () {
      roll(elIns, DONE.insights, whole);
      roll(elQ, DONE.questions, whole);
      roll(elTime, DONE.seconds, clockText);
    }, 420));
  }

  function end() {
    if (mode === 'idle' || mode === 'done') return;
    window.clearTimeout(armTimer);
    armTimer = null;
    disarm();
    hideFollowUp();
    hideJump();
    openTranscript(false);
    openNotes(false);
    fillDone();

    clockStart = 0;
    setMode('done');
    say('Session complete. ' + DONE.questions + ' of ' + DONE.of + ' questions and '
        + DONE.probes + ' probes, ' + DONE.insights + ' insights, '
        + clockText(DONE.seconds) + ' recorded.');
  }

  /* --- Your notes ----------------------------------------------------------
     A small document: paragraphs, bullets and numbered lists, each line
     stamped with the moment it was started. Blocks are built here rather
     than left to contenteditable's defaults, which produce bare text nodes
     and <div>s that nothing can be hung off. */
  function openNotes(open) {
    var next = typeof open === 'boolean' ? open : !rp.classList.contains('notes-open');
    rp.classList.toggle('notes-open', next);
    btnNotes.setAttribute('aria-expanded', String(next));
    elNoteScroll.inert = !next;
    sizeSections();
    if (next) {
      var line = ensureDoc();
      stampBlocks();
      elDoc.focus({ preventScroll: true });
      caretTo(line);
    } else {
      elDoc.blur();
    }
    /* The pad is one of the things the walk rings, and it just changed size.
       The ring is measured, not declared, so it has to be told — twice: once
       now for the height, and again when the drawer's own 420ms slide has
       finished, because until then the block is still where it was. */
    if (typeof reposition === 'function') {
      reposition();
      window.setTimeout(reposition, 460);
    }
  }

  function para() {
    var p = document.createElement('p');
    p.appendChild(document.createElement('br'));
    return p;
  }

  function ensureDoc() {
    if (!elDoc.querySelector('p, li')) {
      elDoc.innerHTML = '';
      elDoc.appendChild(para());
    }
    return elDoc.querySelector('p, li');
  }

  function caretTo(el) {
    if (!el) return;
    var r = document.createRange();
    r.selectNodeContents(el);
    r.collapse(true);
    var sel = window.getSelection();
    sel.removeAllRanges();
    sel.addRange(r);
  }

  /* the <p> or <li> the caret is sitting in */
  function lineOf() {
    var sel = window.getSelection();
    if (!sel.rangeCount) return null;
    var n = sel.anchorNode;
    while (n && n !== elDoc) {
      if (n.nodeType === 1 && (n.nodeName === 'P' || n.nodeName === 'LI')) return n;
      n = n.parentNode;
    }
    return null;
  }

  /* the direct child of the document — a <p>, <ul> or <ol> */
  function blockOf(line) {
    if (!line) return null;
    var n = line;
    while (n && n.parentNode !== elDoc) n = n.parentNode;
    return n;
  }

  function stampBlocks() {
    elDoc.classList.toggle('is-empty', !elDoc.textContent.trim());
    var now = stamp();
    Array.prototype.forEach.call(elDoc.querySelectorAll('p, li, blockquote'), function (b) {
      var written = b.textContent.trim().length > 0;
      if (written && !b.dataset.t) b.dataset.t = now;
      if (!written && b.dataset.t && !b.dataset.keep) delete b.dataset.t;
    });
  }

  /* turn the current paragraph into the first item of a list */
  function toList(tag, line) {
    var block = blockOf(line);
    if (!block || block.nodeName !== 'P') return null;
    var list = document.createElement(tag);
    var li = document.createElement('li');
    li.appendChild(document.createElement('br'));
    list.appendChild(li);
    block.replaceWith(list);
    caretTo(li);
    return li;
  }

  /* Is the caret at the very start of this line, with nothing selected? */
  function atLineStart(line) {
    var sel = window.getSelection();
    if (!sel.rangeCount || !sel.isCollapsed) return false;
    var r = document.createRange();
    r.selectNodeContents(line);
    try { r.setEnd(sel.anchorNode, sel.anchorOffset); } catch (err) { return false; }
    return r.toString().length === 0;
  }

  /* Backspace at the head of a list item: take the item out of the list,
     keeping whatever is written in it. Left to the browser this merges the
     item into the line above instead, which is why "1. " then Backspace
     jumped to the previous line and took the list with it. */
  function outdent(li) {
    var list = li.parentNode;
    var p = document.createElement('p');
    while (li.firstChild) p.appendChild(li.firstChild);
    if (li.dataset.t) p.dataset.t = li.dataset.t;
    if (!p.firstChild) p.appendChild(document.createElement('br'));

    /* Items after it stay a list of their own, below the new paragraph. */
    var rest = null;
    if (li.nextElementSibling) {
      rest = document.createElement(list.nodeName);
      while (li.nextElementSibling) rest.appendChild(li.nextElementSibling);
    }
    li.remove();
    if (!list.querySelector('li')) list.replaceWith(p);
    else list.after(p);
    if (rest) p.after(rest);
    caretTo(p);
    return p;
  }

  /* and back out of one */
  function leaveList(li) {
    var list = li.parentNode;
    var p = para();
    li.remove();
    if (!list.querySelector('li')) list.replaceWith(p);
    else list.after(p);
    caretTo(p);
    return p;
  }

  elDoc.addEventListener('beforeinput', function (e) {
    var line = lineOf();

    if (e.inputType === 'insertParagraph') {
      e.preventDefault();
      if (!line) { caretTo(ensureDoc()); return; }
      if (line.nodeName === 'LI') {
        if (!line.textContent.trim()) leaveList(line);
        else {
          var li = document.createElement('li');
          li.appendChild(document.createElement('br'));
          line.after(li);
          caretTo(li);
        }
      } else {
        var p = para();
        blockOf(line).after(p);
        caretTo(p);
      }
      stampBlocks();
      return;
    }

    /* Backspace at the head of a line. In a list item it leaves the list; in
       the document's first paragraph there is nothing behind it to merge
       into, so it does nothing at all rather than eating the block. */
    if (line && (e.inputType === 'deleteContentBackward' ||
                 e.inputType === 'deleteWordBackward' ||
                 e.inputType === 'deleteHardLineBackward') && atLineStart(line)) {
      if (line.nodeName === 'LI') {
        e.preventDefault();
        outdent(line);
        stampBlocks();
        return;
      }
      if (blockOf(line) === elDoc.firstElementChild) { e.preventDefault(); return; }
    }

    /* "- " and "1. " at the head of a paragraph open a list */
    if (e.inputType === 'insertText' && e.data === ' ' && line && line.nodeName === 'P') {
      var text = line.textContent;
      if (text === '-' || text === '*' || /^\d+\.$/.test(text)) {
        e.preventDefault();
        line.textContent = '';
        toList(/^\d/.test(text) ? 'ol' : 'ul', line);
      }
    }
  });

  /* The caret has to stay on screen as the pad fills — the editor grows past
     the drawer's height and the browser will not scroll a contenteditable's
     own scroller for you. Measure the caret's own rect, not the block's: a
     wrapped line puts them in different places. */
  function keepCaretInView() {
    var sel = window.getSelection();
    if (!sel.rangeCount) return;
    var range = sel.getRangeAt(0).cloneRange();
    range.collapse(true);
    var r = range.getClientRects()[0];
    if (!r || !r.height) {
      var line = lineOf();
      if (!line) return;
      r = line.getBoundingClientRect();
    }
    var box = elNoteScroll.getBoundingClientRect();
    if (r.bottom > box.bottom - 6) {
      elNoteScroll.scrollTop += r.bottom - (box.bottom - 6);
    } else if (r.top < box.top + 6) {
      elNoteScroll.scrollTop -= (box.top + 6) - r.top;
    }
  }

  elDoc.addEventListener('input', function () {
    ensureDoc();
    stampBlocks();
    keepCaretInView();
  });
  elDoc.addEventListener('keyup', keepCaretInView);
  elDoc.addEventListener('click', keepCaretInView);

  /* Two spaces takes a quote in the pad as well as outside it. The window
     handler cannot do this one — it stands aside for anything editable, and
     rightly, or every shortcut would fight the typing.

     The first space is allowed to land, because at that point it is just a
     space. The second is swallowed and the first taken back out, so what the
     gesture leaves behind is the quote and not two stray spaces in the
     middle of a sentence. */
  elDoc.addEventListener('keydown', function (e) {
    if (e.key === 'Escape') { e.preventDefault(); openNotes(false); return; }

    if (e.key === ' ' && !e.repeat && !e.metaKey && !e.ctrlKey && !e.altKey) {
      var now = Date.now();
      if (now - lastSpace < DOUBLE_MS) {
        lastSpace = 0;
        e.preventDefault();
        eatSpaceBehindCaret();
        takeQuote(true);
        return;
      }
      lastSpace = now;
      return;
    }
    lastSpace = 0;

    var mod = e.metaKey || e.ctrlKey;
    if (!mod || !e.shiftKey) return;
    var tag = (e.key === '8' || e.code === 'Digit8') ? 'ul'
            : (e.key === '7' || e.code === 'Digit7') ? 'ol' : null;
    if (!tag) return;
    e.preventDefault();
    var line = lineOf();
    if (!line) return;
    if (line.nodeName === 'LI') leaveList(line);
    else toList(tag, line);
    stampBlocks();
  });

  /* Take back the space the first tap left. Selection surgery rather than
     execCommand, which is deprecated and would also put an edit the
     researcher never made on the undo stack. */
  function eatSpaceBehindCaret() {
    var sel = window.getSelection();
    if (!sel || !sel.rangeCount || !sel.isCollapsed) return;
    var r = sel.getRangeAt(0);
    var node = r.startContainer;
    if (node.nodeType !== 3 || r.startOffset < 1) return;
    if (node.nodeValue.charAt(r.startOffset - 1) !== ' ') return;
    var at = r.startOffset - 1;
    var cut = document.createRange();
    cut.setStart(node, at);
    cut.setEnd(node, r.startOffset);
    cut.deleteContents();
    var back = document.createRange();
    back.setStart(node, Math.min(at, node.nodeValue.length));
    back.collapse(true);
    sel.removeAllRanges();
    sel.addRange(back);
  }

  /* The last thing worth quoting: whatever Ria is on, or the last beat
     that had a quote behind it. */
  function quoteToHand() {
    for (var si = sectionIx; si >= 0; si--) {
      var beats = beatsOf(si);
      var from = si === sectionIx ? Math.min(beatIx, beats.length - 1) : beats.length - 1;
      for (var i = from; i >= 0; i--) if (beats[i].quote) return beats[i].quote;
    }
    return null;
  }

  /* Drop a block at the end of the document and put the caret in it. Quiet
     leaves the drawer and the caret alone — a quote taken by keyboard should
     not pull the pad open over the script you were reading when you took it. */
  function appendBlock(el, quiet) {
    var last = elDoc.lastElementChild;
    if (last && last.nodeName === 'P' && !last.textContent.trim()) last.remove();
    elDoc.appendChild(el);
    var tail = para();
    elDoc.appendChild(tail);
    stampBlocks();
    if (quiet) {
      /* Quiet still means "do not pull the pad open over the script". But if
         the caret was already in the pad — the researcher was mid-note when
         they double-tapped — leaving it where it was strands them above a
         block that just appeared below. It goes to the line after the quote,
         which is where the next thing they type belongs. */
      if (elDoc.contains(document.activeElement) || document.activeElement === elDoc) {
        caretTo(tail);
        elNoteScroll.scrollTop = elNoteScroll.scrollHeight;
      }
      return el;
    }
    if (!rp.classList.contains('notes-open')) openNotes(true);
    elDoc.focus({ preventScroll: true });
    caretTo(tail);
    elNoteScroll.scrollTop = elNoteScroll.scrollHeight;
    return el;
  }

  /* Said once, above the bar, then gone. Only for the quiet route: pressing
     the button is its own confirmation, and the pad opens to show you the
     quote landing in it. It carries its own words because it has two things
     to say now — that a quote landed, and that there was none to land. */
  var flashTimer = 0;
  function flashQuote(word) {
    elQuoteFlash.textContent = word;
    window.clearTimeout(flashTimer);
    rp.classList.add('quote-flash');
    flashTimer = window.setTimeout(function () {
      rp.classList.remove('quote-flash');
    }, 1400);
  }

  function takeQuote(quiet) {
    /* Before the session starts there is nothing to quote from, and saying so
       is more use than either of the other two answers. It is a different
       thing from "she has not heard anything worth quoting yet" — that is a
       session running which has not got to a quotable beat; this is no
       session at all, and the fix is a button away rather than a question
       away. Both routes get it: pressing Take Quote here used to drop an
       empty blockquote in the pad, which is a stub you then have to delete
       before you have even started. */
    if (mode === 'idle') {
      flashQuote('Recording not started yet');
      return say('Recording has not started yet.');
    }

    var text = quoteToHand();

    /* Two spaces before Ria has heard anything is a gesture aimed at nothing.
       The old answer was an empty blockquote and a caret in it, which is a
       reasonable thing for the *button* to do — you pressed it, so you meant
       to write something. By keyboard it is not: the pad may well be shut, so
       the reply was a stub appearing in a document you cannot see, at the one
       moment in a session when your attention is least free. It says so and
       leaves the document alone. */
    if (quiet && !text) {
      flashQuote('Nothing yet');
      return say('Nothing to quote yet.');
    }

    var bq = document.createElement('blockquote');
    bq.textContent = text || '';
    if (!text) bq.appendChild(document.createElement('br'));
    appendBlock(bq, quiet);
    if (quiet) {
      flashQuote('Quote taken');
      return say('Quote taken at ' + stamp() + '. It is in your notes.');
    }
    if (!text) caretTo(bq);
    say(text ? 'Quote saved at ' + stamp() + '.' : 'Empty quote added. Type it in.');
  }


  /* Paste as plain text, one paragraph per line. */
  elDoc.addEventListener('paste', function (e) {
    e.preventDefault();
    var text = ((e.clipboardData || window.clipboardData).getData('text/plain') || '').trim();
    if (!text) return;
    var line = lineOf() || ensureDoc();
    var lines = text.split(/\r?\n/).filter(Boolean);
    line.textContent = lines.shift();
    var after = blockOf(line);
    lines.forEach(function (t) {
      var p = document.createElement('p');
      p.textContent = t;
      after.after(p);
      after = p;
      line = p;
    });
    caretTo(line);
    stampBlocks();
  });

  /* --- Wiring --------------------------------------------------------------- */
  btnStart.addEventListener('click', start);
  btnPause.addEventListener('click', pause);
  btnResume.addEventListener('click', resume);
  btnEnd.addEventListener('click', end);
  /* View insights is deliberately inert. Screen 3 is not built (see
     CLAUDE.md), and what used to be here — a click that quietly reset the
     prototype — was worse than nothing: the researcher's own summary
     vanished under the participant, mid-sentence, on a button that promised
     to show them more of it. The way on from this screen is Next, which is
     the participant's. A fresh session is a reload, which is what happens
     between participants anyway. */
  elJump.addEventListener('pointerenter', holdCueClock);
  elJump.addEventListener('pointerleave', function () {
    if (!elJump.hidden && !elJump.classList.contains('is-taken')) startCueClock();
  });

  document.getElementById('jumpcue-btn').addEventListener('click', function () {
    /* Taken, so the stroke stops being a countdown — what is left of it is a
       measure of an offer that is no longer running. It dims out as the
       script moves rather than vanishing with the pill. */
    holdCueClock();
    elJump.classList.add('is-taken');
    window.setTimeout(function () { hideJump(true); }, 340);
    goToSection(sectionIx + 1);
  });
  btnNotes.addEventListener('click', function () { openNotes(); });
  document.getElementById('rp-quote').addEventListener('click', function () { takeQuote(); });
  btnCue.addEventListener('click', advance);
  document.getElementById('rp-next-label')
    .addEventListener('click', function () { goToSection(sectionIx + 1); });

  /* Clicking into the script puts the notes away — you cannot be writing in
     one and reading the other. Scrolling does not: reading on with the pad
     open is a thing you do while thinking about what to write. */
  elBody.addEventListener('pointerdown', function () { openNotes(false); });

  /* Anywhere on the bar opens it, not just the words. */
  rp.querySelector('.rp-notes-head').addEventListener('pointerdown', function (e) {
    if (e.target.closest('button')) return;
    openNotes(true);
  });

  /* And the fade above it puts it away. It is the drawer's own shoulder, so
     clicking it is the same gesture as clicking off — the stylesheet keeps it
     out of the way entirely while the drawer is shut. */
  rp.querySelector('.rp-notes-fade').addEventListener('pointerdown', function () {
    openNotes(false);
  });
  btnCueBack.addEventListener('click', back);

  /* Two taps of the space bar inside this and it is one gesture. Long enough
     to be comfortable, short enough that two sentences apart never counts. */
  var DOUBLE_MS = 400;
  var lastSpace = 0;

  /* Shortcuts. No arrow keys: they belong to the page, and macOS binds
     Ctrl+arrow to Mission Control anyway. Enter moves Ria on; the cue
     buttons carry forward and back. */
  window.addEventListener('keydown', function (e) {
    if (e.defaultPrevented || e.altKey) return;

    /* Transport first, and it works while you are writing too — stopping the
       session is something you may well want mid-note. Cmd+P is the browser's
       print, so it has to be taken; !shiftKey keeps it clear of the editor's
       own Cmd+Shift+7 / 8.

       Except while the first-run card is up. Its whole offer is "try these",
       and you cannot try a thing you can only do once: starting the session
       is not a keystroke you can take back and press again to see what it
       did. So the two recording keys are listed, said to be inert, and are —
       until Got it. The note-taking keys are live the whole time, which is
       what makes the card worth reading in front of the panel rather than
       over it. The preventDefault stays either way: swallowed, not passed on,
       or Cmd+P would open the browser's print dialog on a demo. */
    if ((e.metaKey || e.ctrlKey) && !e.shiftKey) {
      /* One key for the transport: it stops what is running and starts what is
         stopped, so you never have to remember which of the two you are in.
         Cmd+Enter stays as an explicit resume for anyone reaching for it. */
      if (e.key === 'p' || e.key === 'P') {
        e.preventDefault();
        /* Live during the walk. It is pausing the rehearsal rather than a
           session — previewExit puts the mode and the clock back either way —
           and a step that invites you to press a key has to answer when you
           do. Enter is still held: that one starts something real. */
        if (mode === 'recording') pause(); else resume();
        return;
      }
      if (e.key === 'Enter') { e.preventDefault(); if (tipsUp()) return; resume(); return; }
    }

    var t = e.target;
    if (t && (t.tagName === 'INPUT' || t.tagName === 'TEXTAREA' || t.isContentEditable)) return;
    if (e.metaKey || e.ctrlKey) return;

    switch (e.key) {
      case 'Enter':
        e.preventDefault();
        if (tipsUp()) break;
        advance();
        break;
      case ' ':
        /* Space is the quote gesture now that Cmd+P and Cmd+Enter carry the
           transport — a single tap that also paused would fire on the way to
           every double. Held down, it is one press, not forty. */
        e.preventDefault();
        if (e.repeat) break;
        /* Idle is no longer a dead end here — takeQuote answers it, which is
           what makes Space Space something you can actually try while the
           first-run card is still telling you about it. */
        var now = Date.now();
        if (now - lastSpace < DOUBLE_MS) { lastSpace = 0; takeQuote(true); }
        else lastSpace = now;
        break;
      case 'n':
      case 'N':
        e.preventDefault(); openNotes(); break;
      case 'Escape':
        /* The first-run card is no longer on this list. Escape is one of the
           things it is teaching — pressing it there should close the notepad
           you just opened with N, not put the card away mid-lesson. Got it is
           the way out, and the only one.

           Topmost of what is left first: the transcript over the script, then
           the drawer under it. */
        if (!elScript.hidden) { e.preventDefault(); openTranscript(false); break; }
        if (rp.classList.contains('notes-open')) { e.preventDefault(); openNotes(false); }
        break;
      default:
    }
  });

  /* --- Live transcript ------------------------------------------------------
     Ria transcribes whether or not you are watching; the panel is only the
     window onto it. So the record is kept from the moment recording starts,
     and opening the box shows you what is already there rather than starting
     from nothing.

     What goes in it is what actually happened in the session: the question
     Ria put you on, and the answer the script has for it. Nothing invented —
     the same `quote` the Take Quote button pulls from. */
  var transcript = [];

  function transcribe(who, text) {
    if (!text) return;
    var last = transcript[transcript.length - 1];
    if (last && last.who === who && last.text === text) return;
    transcript.push({ who: who, text: text });
    if (transcript.length > 40) transcript.shift();
    if (!elScript.hidden) paintTranscript();
  }

  function paintTranscript() {
    elScriptBody.innerHTML = '';
    if (!transcript.length) {
      var empty = document.createElement('p');
      empty.className = 'rp-script-empty';
      empty.textContent = mode === 'idle'
        ? 'Nothing yet — start recording.'
        : 'Listening.';
      elScriptBody.appendChild(empty);
      return;
    }
    transcript.forEach(function (line) {
      var p = document.createElement('p');
      if (line.who !== 'You') p.className = 'is-them';
      /* Side and colour say who is speaking, so the name is not written out
         any more. It is still on the element for anyone listening rather
         than looking, where there is no left and no right. */
      p.setAttribute('aria-label', line.who);
      p.textContent = line.text;
      elScriptBody.appendChild(p);
    });
    /* Newest at the bottom, and the box follows it. */
    elScriptBody.scrollTop = elScriptBody.scrollHeight;
  }

  /* Opening is one frame's work; closing has to wait for the animation that
     answers it. `is-going` runs rp-script-out and the element is hidden when
     it finishes, so the box leaves the way it arrived instead of being cut.
     Reopening mid-exit clears the timer and the class, which is what lets a
     double press retarget rather than hide the box a moment later. */
  var scriptExit = 0;
  function openTranscript(open) {
    var showing = !elScript.hidden && !elScript.classList.contains('is-going');
    var next = typeof open === 'boolean' ? open : !showing;
    if (next === showing) return;

    window.clearTimeout(scriptExit);
    elScript.classList.remove('is-going');
    btnScript.setAttribute('aria-pressed', String(next));
    rp.classList.toggle('transcript-open', next);

    if (next) {
      elScript.hidden = false;
      paintTranscript();
    } else {
      elScript.classList.add('is-going');
      scriptExit = window.setTimeout(function () {
        elScript.classList.remove('is-going');
        elScript.hidden = true;
      }, 220);
    }
    say(next ? 'Live transcript shown.' : 'Live transcript hidden.');
  }

  btnScript.addEventListener('click', function () { openTranscript(); });

  /* Anywhere else puts it away. It is a glance, not a place you work in — and
     it sits over the script, so the way out has to be the first thing you
     try. The toggle is excluded or it would close here and reopen there. */
  document.addEventListener('pointerdown', function (e) {
    if (elScript.hidden) return;
    if (e.target.closest('#rp-script, #rp-transcript')) return;
    openTranscript(false);
  });

  /* --- First run ------------------------------------------------------------
     Seven steps beside the panel. Each one points at something, says one
     thing about it, and where a key belongs to that thing, shows the key.

     The panel is put into a rehearsal while the walk is running: beats go
     spent and live, chips arrive, the header flips to recording, the pad
     opens. None of it is a session — `previewExit` puts every one of those
     back, including the clock, so the researcher still starts their own
     interview from a standing start after Got it.

     Which is also why the recording keys stay inert throughout. They are
     shown doing their job on the panel and named on the card; what they are
     not is live, because starting a session is the one move you cannot take
     back and press again to see what it did. */
  var TIPS_KEY = 'ria-v62-tips-seen';

  /* Read by the keyboard handler above, which is defined earlier in the file
     — function declarations hoist, so this is in scope by the time a key can
     be pressed. */
  function tipsUp() { return !elTips.hidden && !elTips.classList.contains('is-going'); }

  var elStepNo = document.getElementById('rp-tips-step');
  var elStepTitle = document.getElementById('rp-tips-title');
  var elStepBody = document.getElementById('rp-tips-body');
  var elStepKeys = document.getElementById('rp-tips-keys');
  var elStepTry = document.getElementById('rp-tips-try');
  var elStepBlock = document.getElementById('rp-tips-block');
  var elDragHint = document.getElementById('rp-draghint');
  var elTipsCard = document.getElementById('rp-tips-card');
  var elTipsRing = document.getElementById('rp-tips-ring');
  var elTipsNotch = elTipsCard.querySelector('.rp-tips-notch');
  var btnBack = document.getElementById('rp-tips-back');
  var btnNext = document.getElementById('rp-tips-go');
  var btnSkip = document.getElementById('rp-tips-skip');

  /* `at` is where the card sits, panel-relative: it moves between the three
     bands of the panel rather than to a fresh offset every step, so the walk
     reads as a card changing subject and not as a card wandering. */
  var STEPS = [
    {
      title: 'Welcome to your focused script',
      body: 'Your whole guide laid out section by section. Ria shows one bit at a time so you can focus on the conversation.',
      target: '#rp',
      enter: function () { previewAt(0, -1); }
    },
    {
      title: 'Ria tracks your questions',
      body: 'Asked questions dim, while unaddressed questions stay lit. If an answer covers a later topic, Ria dims it as well.',
      target: '.rp-section.is-on .rp-beats',
      enter: function () { previewAt(1, 1); }
    },
    {
      title: 'Suggestions as you go',
      body: 'When something is worth digging into, Ria offers a probe. These are only suggestions, you can ignore them, you are in control',
      /* The chips have an entrance of their own — 11px of rise and a little
         scale over about 350ms — so a card placed the moment they appear
         spends that time chasing them. It holds where it was and makes one
         move, to where they end up. */
      target: '#followup', awaits: true, settle: 420,
      /* The chips come up with the step rather than half a second after it.
         They still animate in on their own — what they no longer do is call
         the card over once it has already settled somewhere else. */
      enter: function () { previewAt(1, 1); previewProbe(); }
    },
    {
      title: 'Ria takes notes for you',
      /* Was "Hit enter to start recording." — an instruction for a key that
         does nothing until Got it. The cap below says which key it is; the
         body says what she does, which is the part they need. */
      body: 'From the moment you record, Ria writes down every answer while you listen.',
      keys: [{ label: 'Start recording', caps: ['&crarr;'] }],
      target: '.rp-headline',
      enter: function () { previewAt(1, 1); previewMode('recording'); }
    },
    {
      title: 'Pause for sensitive moments',
      /* "hit shortcut to stop recording" had a hole in it where the key
         should have been. The key is a cap now, so the sentence closes. */
      body: 'If the chat turns sensitive or off the record, stop recording until you are ready.',
      try: true,
      keys: [{ label: 'Pause or resume', caps: ['CTRL', '/', '⌘', 'P'] }],
      target: '.rp-toggle',
      /* Left recording rather than paused: the invitation above the key is to
         press it, and a step that has already pressed it for you has nothing
         to show when you do. */
      enter: function () { openNotes(false); previewAt(1, 1); previewMode('recording'); }
    },
    {
      title: 'Save your thoughts',
      /* Was 131 characters and named N and Space twice over — the caps below
         already say that. This says what the pad is *for*. */
      body: 'Use the notepad for anything Ria will not catch. Take Quote saves their exact words.',
      try: true,
      keys: [
        { label: 'Open the notepad', caps: ['N'] },
        { label: 'Close it again', caps: ['ESC'] },
        { label: 'Quote them', caps: ['Space', 'Space'] }
      ],
      target: function () {
        return rp.classList.contains('notes-open') ? '.rp-notes-card' : '.rp-notes-head';
      },
      /* The pad is not opened for them. N is the thing being taught and it
         has nothing left to do on a pad that is already up. */
      enter: function () { previewAt(1, 1); previewMode('recording'); }
    },
    {
      title: 'Ready when you are',
      body: 'Nothing records until you say so. Press enter to begin your session.',
      keys: [{ label: 'Start recording', caps: ['&crarr;'] }],
      target: null, alignTop: true,
      enter: function () { previewExit(); }
    }
  ];

  var stepIx = 0;

  /* --- The rehearsal ------------------------------------------------------
     Snapshotted on the way in, restored on the way out. The clock is the one
     that matters: run it through six steps and the real session would open at
     00:40 having recorded nothing. */
  var preview = null;
  function previewEnter() {
    if (preview) return;
    preview = {
      mode: mode, start: clockStart, paid: clockPaid,
      section: sectionIx, beat: beatIx, spent: spent, covered: covered
    };
    spent = {};
    covered = {};
  }

  /* Stand the panel at a given beat of a given section, with everything
     before it marked spent and anything those beats covered marked covered —
     which is the whole of what step 2 is describing, and it has to be true
     rather than drawn.

     Section 2 is where the walk does its work: it is the first with numbered
     questions, its beat 1 carries the probes step 3 needs, and its beat 4 is
     the one Q1 answers on the way past. All three of the things the cards
     claim are in one section. */
  function previewAt(si, i) {
    previewEnter();
    if (si !== sectionIx) showSection(si, false);
    beatIx = i;
    spent[si] = Math.max(0, i);
    for (var k = 0; k < i; k++) {
      var b = beatsOf(si)[k];
      if (b && b.covers) b.covers.forEach(function (c) { covered[si + ':' + c] = true; });
    }
    hideFollowUp();
    paint();
  }
  /* The real code path with the script's own chips, so what they are shown
     in the walk is exactly what turns up in the session. Beat 2 of the Warm
     up carries two — "which uni?" and "course length?". */
  function previewProbe() {
    previewEnter();
    var beat = beatsOf(sectionIx)[beatIx];
    if (!beat || !beat.chips) return;
    probed = true;
    showChips();
    showFollowUp(beat.chips);
    reveal(sectionIx, beatIx);
  }
  function previewMode(next) {
    previewEnter();
    if (next === 'recording') { clockStart = Date.now(); setMode('recording'); }
    else { clockPaid = elapsed(); clockStart = 0; setMode('paused'); }
  }
  function previewExit() {
    if (!preview) return;
    var was = preview;
    preview = null;
    hideFollowUp();
    openNotes(false);
    if (sectionIx !== was.section) showSection(was.section, true);
    beatIx = was.beat;
    spent = was.spent;
    covered = was.covered;
    clockStart = was.start;
    clockPaid = was.paid;
    setMode(was.mode);
    paint();
    paintClock();
  }

  function caps(list) {
    return list.map(function (k) {
      return k === '/' ? '<span class="rp-tips-or">/</span>' : '<kbd>' + k + '</kbd>';
    }).join('');
  }

  /* The card goes beside what it is naming, the notch against the middle of
     it, and the ring round it. Preferred side is right — the panel lives on
     the left and the call is open ground — falling back to left, then below,
     when there is not 268 of room. Everything is measured against #viewport,
     which is what the card is positioned inside. */
  var CARD_GAP = 18;
  var RING_PAD = 4;
  var coachTarget = null;
  /* What placeCard last wrote. Writing the same numbers again is free, but
     writing *different* numbers after the card has already come to rest is
     the second little move that reads as a bounce — so a re-place that has
     nothing to correct does nothing at all. */
  var placed = { left: null, top: null, side: null };
  /* The height the card is on its way to. Centring on the height it happens
     to have *while* that is animating is what made it wobble: the first
     placement used the final height and the next two caught it mid-resize,
     correcting by 9px and back. */
  var pendingH = 0;
  /* Anything that moves what the card is pointing at calls this rather than
     the card waiting on a timer to notice. The chips arrive half a second
     after the step does, and a timed re-place either fires before them or
     races whatever the next step started. */
  function reposition() { if (tipsUp()) placeCard(coachTarget); }
  function placeCard(target) {
    /* A target can be a selector or a function returning one — the notes step
       rings the bar on its own while the pad is shut and the bar and the pad
       together once it is open, and which of those is true changes under the
       card rather than between steps. */
    var sel = typeof target === 'function' ? target() : target;
    var t = sel && rp.ownerDocument.querySelector(sel);
    var pr0 = rp.getBoundingClientRect();
    var box = t && t.getBoundingClientRect();
    if (box && !box.width) box = null;         /* a hidden target points at nothing */
    var f = frame.getBoundingClientRect();
    var cw = elTipsCard.offsetWidth;
    var ch = pendingH || elTipsCard.offsetHeight;

    elTips.classList.remove('side-right', 'side-left', 'side-below', 'side-none');
    if (!box) {
      elTipsRing.hidden = true;
      /* The chips are half a second behind the step that names them. Sending
         the card to the middle of the screen and then out to them again is
         two moves where the walk only means one, so a step that is waiting
         for its target holds the card wherever it was and lets the chips
         call it over when they arrive. */
      if (STEPS[stepIx] && STEPS[stepIx].awaits) return;
      elTips.classList.add('side-none');
      /* The sign-off has nothing to point at, so it stands where the script
         does: beside the panel with its top on the script card's. That reads
         as the walk handing the panel back, rather than as a last card
         floating in the middle of the call. */
      var scriptCard = rp.querySelector('.rp-card');
      if (STEPS[stepIx] && STEPS[stepIx].alignTop && scriptCard) {
        var sc = scriptCard.getBoundingClientRect();
        elTipsCard.style.left = Math.round(pr0.right - f.left + RING_PAD + CARD_GAP) + 'px';
        elTipsCard.style.top = Math.round(sc.top - f.top) + 'px';
        return;
      }
      elTipsCard.style.left = Math.round((f.width - cw) / 2) + 'px';
      elTipsCard.style.top = Math.round((f.height - ch) / 2) + 'px';
      return;
    }

    var x = box.left - f.left, y = box.top - f.top;
    elTipsRing.hidden = false;
    elTipsRing.style.left = Math.round(x - RING_PAD) + 'px';
    elTipsRing.style.top = Math.round(y - RING_PAD) + 'px';
    elTipsRing.style.width = Math.round(box.width + RING_PAD * 2) + 'px';
    elTipsRing.style.height = Math.round(box.height + RING_PAD * 2) + 'px';
    /* Concentric: a ring 16 outside a 24px corner is a 40px corner, or the
       two curves fight. Straight-edged targets get the padding as radius. */
    var r0 = parseFloat(getComputedStyle(t).borderTopLeftRadius) || 0;
    elTipsRing.style.borderRadius = Math.round(r0 + RING_PAD) + 'px';

    /* A target inside the panel is anchored to the panel, not to itself: at
       268 the card would otherwise stand on the script it is talking about,
       which is the one thing the walk cannot afford to hide. The notch still
       meets the target's line, just from the far side of the panel — and the
       ring is what does the precise pointing anyway. */
    var pr = rp.getBoundingClientRect();
    var inPanel = box.left >= pr.left - 2 && box.right <= pr.right + 2;
    /* The card clears the ring, not the target — at 16 of padding the two
       are not the same edge any more. */
    var anchorRight = (inPanel ? pr.right - f.left : x + box.width) + RING_PAD;
    var anchorLeft = (inPanel ? pr.left - f.left : x) - RING_PAD;

    var left, top, side;
    if (anchorRight + CARD_GAP + cw <= f.width - 12) {
      side = 'side-right';
      left = anchorRight + CARD_GAP;
    } else if (anchorLeft - CARD_GAP - cw >= 12) {
      side = 'side-left';
      left = anchorLeft - CARD_GAP - cw;
    } else {
      side = 'side-below';
      left = x + box.width / 2 - cw / 2;
      top = y + box.height + CARD_GAP;
    }
    if (side !== 'side-below') top = y + box.height / 2 - ch / 2;

    left = Math.max(12, Math.min(left, f.width - cw - 12));
    /* Held between the script's own ceiling and floor rather than the
       window's. The walk is about the panel, and a card that has drifted
       above or below it is describing something off its own edge. */
    var deck = rp.querySelector('.rp-card');
    var lo = 12, hi = f.height - ch - 12;
    if (deck) {
      var dr = deck.getBoundingClientRect();
      lo = Math.max(lo, dr.top - f.top);
      hi = Math.min(hi, dr.bottom - f.top - ch);
    }
    top = hi >= lo ? Math.max(lo, Math.min(top, hi)) : lo;
    left = Math.round(left);
    top = Math.round(top);
    if (placed.left === left && placed.top === top && placed.side === side) {
      elTips.classList.add(side);
      return;
    }
    placed.left = left; placed.top = top; placed.side = side;
    elTips.classList.add(side);
    elTipsCard.style.left = left + 'px';
    elTipsCard.style.top = top + 'px';

    /* The notch slides along the card's edge to meet the target's centre,
       kept 14 clear of the corners so it never straddles the radius. */
    if (side === 'side-below') {
      elTipsNotch.style.top = '';
      elTipsNotch.style.left = Math.max(14, Math.min(x + box.width / 2 - left - 6, cw - 26)) + 'px';
    } else {
      elTipsNotch.style.left = '';
      elTipsNotch.style.top = Math.max(14, Math.min(y + box.height / 2 - top - 6, ch - 26)) + 'px';
    }
  }

  function paintStep() {
    var step = STEPS[stepIx];
    elStepNo.textContent = (stepIx + 1) + ' of ' + STEPS.length;
    elStepTitle.innerHTML = step.title;
    elStepBody.innerHTML = step.body;
    elStepKeys.innerHTML = (step.keys || []).map(function (row) {
      return '<div><dt>' + row.label + '</dt><dd>' + caps(row.caps) + '</dd></div>';
    }).join('');
    elStepKeys.hidden = !step.keys;
    elStepTry.hidden = !step.try;
    elStepBlock.hidden = !step.keys;
    elStepBlock.classList.toggle('is-boxed', !!step.try);
    btnBack.disabled = stepIx === 0;
    var last = stepIx === STEPS.length - 1;
    btnNext.textContent = last ? 'Got it' : 'Next';
    elTips.classList.toggle('is-last', last);
    coachTarget = step.target;
    if (step.enter) step.enter();
    if (step.settle) {
      window.setTimeout(function () {
        if (tipsUp() && STEPS[stepIx] === step) placeCard(coachTarget);
      }, step.settle);
      return;
    }
    /* After enter(), because a step that opens the pad or brings the chips up
       has just moved the thing the card is pointing at. Two frames: one for
       the layout, one for the transitions those changes started. Anything
       slower than that calls reposition() itself. */
    placeCard(coachTarget);
    requestAnimationFrame(function () {
      requestAnimationFrame(function () { if (tipsUp() && coachTarget === step.target) placeCard(coachTarget); });
    });
    /* One backstop, as the height transition lands: placement clamps against
       the card's height, and a card measured mid-resize can sit past the
       bottom of the window for a frame. */
    window.setTimeout(function () { if (tipsUp() && STEPS[stepIx] === step) placeCard(coachTarget); }, 240);
  }

  /* A step change is three things at once and none of them is a cut: what
     the card says fades out over 150, the box travels and re-heights while
     nothing on it is legible, and the new step fades in where it lands. The
     height has to be animated by hand — the card is auto-height, and auto
     does not transition. */
  var swapTimer = 0, heightTimer = 0;
  function goStep(n) {
    var next = Math.max(0, Math.min(STEPS.length - 1, n));
    window.clearTimeout(swapTimer);
    window.clearTimeout(heightTimer);

    var from = elTipsCard.offsetHeight;
    elTips.classList.add('is-swapping');
    swapTimer = window.setTimeout(function () {
      stepIx = next;
      elTipsCard.style.height = 'auto';
      paintStep();
      var to = elTipsCard.offsetHeight;
      pendingH = to;
      elTipsCard.style.height = from + 'px';
      void elTipsCard.offsetHeight;                 /* commit the start value */
      elTipsCard.style.height = to + 'px';
      elTips.classList.remove('is-swapping');
      heightTimer = window.setTimeout(function () {
        elTipsCard.style.height = '';
        pendingH = 0;
      }, 640);
      btnNext.focus({ preventScroll: true });
    }, 180);
  }

  /* The first paint has nothing to fade from. */
  function firstStep() {
    stepIx = 0;
    pendingH = 0;
    placed.left = placed.top = placed.side = null;
    elTips.classList.remove('is-swapping');
    elTipsCard.style.height = '';
    paintStep();
    btnNext.focus({ preventScroll: true });
  }

  /* --- The drag hint -------------------------------------------------------
     Seven cards and none of them said the panel moves, because none of them
     could: it is the one thing you cannot point at without the pointing
     getting in the way. So it is said afterwards, in the air above the panel,
     and it leaves on the first pull of the header — the gesture it describes
     is its own dismissal.

     Only after Got it. Skip is a researcher saying they do not want to be
     taught, and one more hint after that is not listening. */
  var dragHintTimer = 0;
  function showDragHint() {
    var f = frame.getBoundingClientRect();
    var pr = rp.getBoundingClientRect();
    window.clearTimeout(dragHintTimer);
    elDragHint.classList.remove('is-going');
    elDragHint.hidden = false;
    elDragHint.style.left = Math.round(pr.left - f.left + pr.width / 2) + 'px';
    elDragHint.style.top = Math.round(pr.top - f.top - 26) + 'px';
  }
  function hideDragHint() {
    if (elDragHint.hidden || elDragHint.classList.contains('is-going')) return;
    elDragHint.classList.add('is-going');
    dragHintTimer = window.setTimeout(function () {
      elDragHint.hidden = true;
      elDragHint.classList.remove('is-going');
    }, 220);
  }

  function closeTips(done) {
    if (elTips.hidden) return;
    if (done) showDragHint();
    previewExit();
    elTips.classList.add('is-going');
    window.setTimeout(function () {
      elTips.hidden = true;
      elTips.classList.remove('is-going');
    }, 180);
    try { window.localStorage.setItem(TIPS_KEY, '1'); } catch (err) { /* private window */ }
  }

  function openTips() {
    elTips.hidden = false;
    elTips.classList.remove('is-going');
    firstStep();
  }

  btnNext.addEventListener('click', function () {
    if (stepIx === STEPS.length - 1) return closeTips(true);
    goStep(stepIx + 1);
  });
  btnBack.addEventListener('click', function () { goStep(stepIx - 1); });
  /* Not `closeTips` bare: the listener would hand it the click event, which
     is truthy, and Skip would raise the drag hint that only Got it earns. */
  btnSkip.addEventListener('click', function () { closeTips(false); });
  /* Clicking off the card does not count as "got it": the card stands beside
     the panel and the panel is what you are being invited to press keys at,
     so a click on it would put the instructions away at the moment you
     started following them. */

  /* Said once, then remembered. ?tips=1 is the way back to it. */
  (function () {
    var q = new URLSearchParams(location.search);
    if (q.has('tips')) return openTips();
    var seen = false;
    try { seen = window.localStorage.getItem(TIPS_KEY) === '1'; } catch (err) { seen = false; }
    if (!seen) openTips();
  }());

  /* --- Drag, and the magnetic edges ----------------------------------------
     Drag by the header and the panel shrinks to a thumbnail under the
     cursor, the way Dia shows a tab mid-drag. Two targets appear at the
     edges; pull into one and the panel snaps flush to that side, under the
     Teams top bar. */
  (function draggable() {
    var head = rp.querySelector('.rp-header');
    var ox = 0, oy = 0, side = null, dragging = false;
    /* The panel grows back over 220ms, and it has to grow around the same
       point it shrank around — so the grab-point origin is held until the
       transition has landed rather than cleared with the class. Clearing it
       at once put the origin back to the corner mid-grow and the panel
       swung across the screen on its way to full size. */
    var originTimer = 0;

    function W() { return frame.clientWidth; }
    function H() { return frame.clientHeight; }

    /* Armed by where the cursor is, hit-tested against the target's own
       box — not by where the panel has drifted to. The panel is wider than
       the target and would otherwise arm it just by overlapping. */
    function armFrom(x, y) {
      var next = null;
      Array.prototype.forEach.call(zones.querySelectorAll('.dock-zone'), function (z) {
        var r = z.getBoundingClientRect();
        if (x >= r.left && x <= r.right && y >= r.top && y <= r.bottom) next = z.dataset.side;
      });
      if (next === side) return;
      side = next;
      Array.prototype.forEach.call(zones.querySelectorAll('.dock-zone'), function (z) {
        z.classList.toggle('is-armed', z.dataset.side === side);
      });
    }

    function dock(to) {
      rp.classList.remove('is-docked-left', 'is-docked-right');
      if (!to) return;
      rp.classList.add('is-docked-' + to);
      /* transform-origin is the top-left, so the panel's visual right edge is
         left + PANEL_W * fit — using the layout width leaves a gap of
         PANEL_W * (1 - fit) on a window short enough to have scaled it. */
      var fit = parseFloat(rp.style.getPropertyValue('--rp-fit')) || 1;
      rp.style.left = (to === 'left' ? 0 : W() - PANEL_W * fit) + 'px';
      rp.style.top = DOCK_TOP + 'px';
      say('Panel docked ' + to + ', under the Teams bar.');
    }

    function stop(commit) {
      if (!dragging) return;
      dragging = false;
      rp.classList.remove('is-dragging');
      originTimer = window.setTimeout(function () {
        rp.style.transformOrigin = '';
      }, 260);
      zones.classList.remove('is-on');
      Array.prototype.forEach.call(zones.querySelectorAll('.dock-zone'), function (z) {
        z.classList.remove('is-armed');
      });
      if (commit && side) dock(side);
      else clampIntoView();
      side = null;
    }

    head.addEventListener('pointerdown', function (e) {
      if (e.button !== 0 || e.target.closest('button')) return;
      hideDragHint();
      /* Grabbed again before the last grow finished: the pending reset would
         land mid-drag and move the origin out from under this one. */
      window.clearTimeout(originTimer);
      ox = e.clientX - rp.offsetLeft;
      oy = e.clientY - rp.offsetTop;
      /* contract around the grab point rather than the panel's corner */
      rp.style.transformOrigin = ox + 'px ' + oy + 'px';
      dragging = true;
      rp.classList.add('is-dragging');
      rp.classList.remove('is-docked-left', 'is-docked-right');
      zones.classList.add('is-on');
      head.setPointerCapture(e.pointerId);
    });

    head.addEventListener('pointermove', function (e) {
      if (!dragging) return;
      if (!e.buttons) return stop(true);
      rp.style.left = Math.max(-80, Math.min(W() - PANEL_W + 80, e.clientX - ox)) + 'px';
      rp.style.top = Math.max(34, Math.min(H() - 120, e.clientY - oy)) + 'px';
      armFrom(e.clientX, e.clientY);
    });

    head.addEventListener('pointerup', function () { stop(true); });
    head.addEventListener('pointercancel', function () { stop(false); });
    head.addEventListener('lostpointercapture', function () { stop(true); });
  }());

  /* --- Fitting the desktop --------------------------------------------------
     The panel keeps its 397 x 800, but a short window cannot hold it, so it
     scales down as one unit rather than reflowing — the length is fixed, the
     layout inside it never changes. */
  function fitPanel() {
    var room = frame.clientHeight - DOCK_TOP - 12;
    var s = Math.min(1, room / PANEL_H);
    rp.style.setProperty('--rp-fit', s.toFixed(4));
    clampIntoView();
  }

  function clampIntoView() {
    var s = parseFloat(rp.style.getPropertyValue('--rp-fit')) || 1;
    var w = PANEL_W * s, h = PANEL_H * s;
    var maxLeft = Math.max(0, frame.clientWidth - w);
    var maxTop = Math.max(34, frame.clientHeight - h - 12);
    rp.style.left = Math.min(Math.max(0, rp.offsetLeft), maxLeft) + 'px';
    rp.style.top = Math.min(Math.max(34, rp.offsetTop), maxTop) + 'px';
  }

  /* The dials need to see a change to judge one — dragging a slider and
     having the panel sit still tells you nothing. This re-runs the current
     section's entrance; the dials ask, the panel decides what replay means. */
  rp.addEventListener('ria:replay', function () {
    var here = sections[sectionIx];
    if (!here) return;
    here.classList.remove('is-entering', 'is-back');
    void here.offsetWidth;
    here.classList.add('is-entering');
    var bar = elName.parentElement;
    bar.classList.remove('is-swapping', 'is-back');
    void bar.offsetWidth;
    bar.classList.add('is-swapping');
  });

  /* --- Boot ----------------------------------------------------------------- */
  rp.classList.add('is-booting');
  build();
  sections[0].classList.add('is-on');
  /* With scrollbar-gutter: stable the reservation is constant, so one
     measurement holds. On a platform with overlay scrollbars it is 0 and the
     paddings stay at their Figma values. */
  rp.style.setProperty('--rp-gutter', (elBody.offsetWidth - elBody.clientWidth) + 'px');
  elNoteScroll.inert = true;
  window.addEventListener('resize', function () { fitPanel(); sizeSections(); });
  fitPanel();
  setMode('idle');
  paint();
  setHeading(0);

  var params = new URLSearchParams(location.search);
  if (params.get('dev') === '1') document.body.classList.add('dev');
  if (params.get('rec') === '1') start();
  /* Two frames: one for the styles above to land, one to let go. The
     timeout is the backstop for a tab that is not painting yet. Deep links
     are applied here, once the sections have their real heights. */
  function booted() {
    if (!rp.classList.contains('is-booting')) return;
    rp.classList.remove('is-booting');
    var sec = parseInt(params.get('sec'), 10);
    if (sec > 1 && sec <= SCRIPT.length) {
      showSection(sec - 1, false);
    }
    if (params.get('notes') === '1') openNotes(true);
  }
  requestAnimationFrame(function () { requestAnimationFrame(booted); });
  window.setTimeout(booted, 400);
}());
