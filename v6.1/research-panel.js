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
      name: 'Intro',
      kind: 'prose',
      beats: [
        { text: 'Thank you for allowing me to observe your session today. As a reminder, I am here purely as a silent observer. I will not speak, interact with your participant, or intervene at any point during the session.' },
        { text: 'I will be taking brief observational notes for my own research purposes only. Once your session has finished and your participant has left, I would welcome 5 to 10 minutes of your time for a short debrief if you are willing, where I may ask you a few questions about your experience running the session.' },
        { text: 'You are free to decline the debrief at any point. Do you have any questions before we begin?' }
      ]
    },
    {
      name: 'Warmup',
      kind: 'questions',
      beats: [
        /* She answers "where are you from" on the way through this one,
           which is why beat 4 goes dim without ever going live. */
        { text: 'Could you please tell me about yourself?', covers: [3], quote: 'I\u2019m a product designer, mostly. I\u2019m doing a masters at the moment but honestly that\u2019s the smaller half of my week \u2014 work comes first and the course fits around it.' },
        { text: 'What course are you studying?', chips: ['course length?', 'placement?'], quote: 'HCI, the MSc. I\u2019m not really learning to design \u2014 I\u2019ve been doing that for years. I\u2019m learning to prove I can.' },
        { text: 'Do you have any work experience?', chips: ['how long?'], quote: 'Six, near enough. All agency though. I\u2019ve never sat inside a product team, which I think is the gap on my CV.' },
        { text: 'Where are you from?', quote: 'I\u2019m not from London originally. I came down for the job and then just\u2026 stayed, really.' }
      ]
    },
    {
      name: 'Daily life',
      kind: 'questions',
      beats: [
        { text: 'What does a typical day or week look like for you?', chips: ['studio days?'], quote: 'Studio Monday to Wednesday, campus Thursday, and the coursework is whatever is left of the weekend.' },
        { text: 'How do you usually balance studying, assignments, and your personal life?', quote: 'I don\u2019t balance it, I defer it. The assignment gets the hours nothing else wanted.' },
        { text: 'What do you enjoy most about being a student at Kingston?' },
        { text: 'What has been the most challenging part?', chips: ['deadlines?', 'group work?'], quote: 'Group work, easily. Everyone else can meet on a Tuesday afternoon and I cannot.' },
        { text: 'Was there anything you wanted to capture or do during the session that you could not get to?' }
      ]
    },
    {
      name: 'Challenges',
      kind: 'questions',
      beats: [
        { text: 'What is the hardest part of the week?' },
        { text: 'When did you last redo work you had already done?', chips: ['what triggered it?'], quote: 'A whole flow, twice. The brief changed after sign-off and nobody thought to tell me.' },
        { text: 'What slows a project down most often?' },
        { text: 'What have you stopped trying to fix?' }
      ]
    },
    {
      name: 'Wrap-up',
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
  var ARM_MS = 4000;        /* the next-section countdown */

  /* --- Elements ----------------------------------------------------------- */
  var rp       = document.getElementById('rp');
  var elBody   = document.getElementById('rp-body');
  var elName   = document.getElementById('rp-secname');
  var elCount  = document.getElementById('rp-seccount');
  var elSay    = document.getElementById('rp-announce');
  var elFoot   = rp.querySelector('.rp-foot');
  var elDoc    = document.getElementById('rp-note-doc');
  var elNoteScroll = document.getElementById('rp-notes-body');
  var btnStart = document.getElementById('rp-start');
  var btnPause = document.getElementById('rp-pause');
  var btnResume = document.getElementById('rp-resume');
  var btnEnd   = document.getElementById('rp-end');
  var btnNotes = document.getElementById('rp-notes-toggle');
  var btnCue   = document.getElementById('cue');
  var btnCueBack = document.getElementById('cue-back');
  var frame    = document.getElementById('viewport');
  var zones    = document.getElementById('dock-zones');
  var elFollow = document.getElementById('followup');
  var elFollowChips = document.getElementById('followup-chips');

  /* --- State -------------------------------------------------------------- */
  var mode       = 'idle';   /* idle | recording | paused */
  var sectionIx  = 0;
  var beatIx     = -1;       /* -1 = nothing live in this section yet */
  var armed      = false;
  var probed     = false;    /* Ria has offered her follow-ups on this beat */
  var covered    = {};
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
  function stamp() {
    var s = Math.floor(elapsed());
    return String(Math.floor(s / 60)).padStart(2, '0') + ':' + String(s % 60).padStart(2, '0');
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
    /* the footer slides out of sight when recording starts — take it out of
       the tab order too, or Tab lands on a button nobody can see */
    elFoot.inert = next !== 'idle';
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

      if (si < SCRIPT.length - 1) {
        var next = document.createElement('div');
        next.className = 'rp-next';
        next.innerHTML =
          '<span class="rp-pie" aria-hidden="true"></span>' +
          '<span class="rp-next-inner">' +
            '<button class="rp-next-label" type="button">Scrolling to next section</button>' +
          '</span>';
        next.querySelector('.rp-next-label').addEventListener('click', function () {
          goToSection(si + 1);
        });
        wrap.appendChild(next);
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
        var done, live = false;
        if (si < sectionIx) done = true;                 /* already been through */
        else if (si > sectionIx) done = false;           /* still ahead */
        else { done = beatIx > i; live = beatIx === i; }
        row.classList.toggle('is-done', done);
        row.classList.toggle('is-live', live);
        row.classList.toggle('is-covered', !!covered[si + ':' + i] && !live);
        var chips = row.querySelector('.rp-chips');
        if (chips && !live) chips.remove();
      });
      var next = sec.querySelector('.rp-next');
      if (next) {
        var on = armed && si === sectionIx;
        next.classList.toggle('is-armed', on);
        if (on) {
          var pie = next.querySelector('.rp-pie');
          pie.style.animation = 'none';
          void pie.offsetWidth;
          pie.style.animation = '';
        }
      }
    });
  }

  /* `back` displaces the title downward instead of up, so it always moves
     the way the body under it is moving. */
  function setHeading(ix, back) {
    if (elName.textContent === SCRIPT[ix].name) return;
    var bar = elName.parentElement;
    elName.textContent = SCRIPT[ix].name;
    elCount.textContent = 'Sec ' + (ix + 1) + ' of ' + SCRIPT.length;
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

  /* readPad is the top of the notes drawer's 61.5px fade: nothing live should
     sit below it, or it reads through a gradient.
       open      drawer top 496.5  ->  body y 382.75
       idle      +137.4            ->  body y 520.15
       recording +199              ->  body y 581.75                        */
  function readPad() {
    return rp.classList.contains('notes-open') ? 303
         : mode === 'idle' ? 166 : 104;
  }

  /* A section fills the panel. Its own 43px padding-bottom is what the
     collapsed notes strip stands over. */
  function sizeSections() {
    var h = Math.max(240, elBody.clientHeight);
    rp.style.setProperty('--rp-view', h + 'px');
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

  /* A section's trailing air. Overflowing by less than this hides nothing you
     need to read, so it does not count as a section you scroll through. */
  var SECTION_TAIL = 43;
  /* Wheel events closer together than this belong to one gesture. Low enough
     that deliberate notches on a mouse count separately, high enough that a
     trackpad's inertia still counts as the gesture it came from. */
  var GESTURE_GAP = 90;
  var SNAP_MS = 460;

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
    stopLanding();
    if (now === true) { elBody.scrollTop = to; return; }
    var from = elBody.scrollTop;
    var started = performance.now();
    function step() {
      var t = Math.min(1, (performance.now() - started) / SNAP_MS);
      var e = 1 - Math.pow(1 - t, 3);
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
  var SECTION_FADE_MS = 408;

  function showSection(ix, animate) {
    var el = sections[ix];
    var back = ix < sectionIx;
    sectionIx = ix;

    sections.forEach(function (other) {
      if (other === el || !other.classList.contains('is-on')) return;
      other.classList.remove('is-on', 'is-entering', 'is-back');
      if (!animate) return;
      other.classList.add('is-leaving');
      if (back) other.classList.add('is-back');
      window.setTimeout(function () {
        other.classList.remove('is-leaving', 'is-back');
      }, SECTION_FADE_MS);
    });
    el.classList.remove('is-leaving', 'is-entering', 'is-back');
    el.classList.add('is-on');
    if (animate) {
      void el.offsetWidth;
      if (back) el.classList.add('is-back');
      el.classList.add('is-entering');
    }

    stopLanding();
    elBody.scrollTop = 0;
    elBody.classList.remove('is-scrolled');
    setHeading(ix, back);
  }

  /* Keep the live beat in view. */
  function reveal(si, i) {
    if (locked()) return;
    var row = sections[si].querySelector('.rp-beat[data-beat="' + i + '"]');
    if (!row) return;
    var box = elBody.getBoundingClientRect();
    var it = row.getBoundingClientRect();
    var pad = readPad();
    if (it.bottom > box.bottom - pad) {
      landOn(elBody.scrollTop + (it.bottom - (box.bottom - pad)) + 28);
    } else if (it.top < box.top) {
      landOn(elBody.scrollTop + (it.top - box.top) - 8);
    }
  }

  /* The top of the document dissolves under the section bar only while it is
     actually crossing it — at rest a section sits at scrollTop 0 and its
     first question must render whole. */
  elBody.addEventListener('scroll', function () {
    elBody.classList.toggle('is-scrolled', elBody.scrollTop > 2);
  }, { passive: true });

  var lastWheel = 0, peakDelta = 0, faded = false, startedAtEdge = false, snapped = false;

  elBody.addEventListener('wheel', function (event) {
    if (Math.abs(event.deltaY) <= Math.abs(event.deltaX)) return;

    var now = Date.now();
    var size = Math.abs(event.deltaY);
    /* Two ways to know a new gesture has started. A gap in the events is one —
       but a trackpad keeps sending for over a second after the fingers lift,
       and a swipe landing on that tail would be read as part of it. The other
       is the shape of the deltas: a swipe ramps up, peaks, then decays, and
       only the decay is inertia. */
    var fresh = now - lastWheel > GESTURE_GAP;
    lastWheel = now;
    if (fresh) { peakDelta = size; faded = false; }
    else {
      if (size > peakDelta) peakDelta = size;
      if (size < peakDelta * 0.25) faded = true;
      else if (faded && size > peakDelta * 0.5) fresh = true;
    }

    var dir = event.deltaY > 0 ? 1 : -1;
    var far = elBody.scrollHeight - elBody.clientHeight;
    var roomy = far > SECTION_TAIL;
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

    var next = sectionIx + dir;
    if (next < 0 || next >= SCRIPT.length) return;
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
    probed = false;
    hideFollowUp();
    paint();
    reveal(si, i);
    say(SCRIPT[si].name + '. ' +
        (SCRIPT[si].kind === 'questions'
          ? 'Question ' + questionNo(si, i) + ' of ' + TOTAL_QUESTIONS + '. '
          : (i + 1) + ' of ' + beats.length + '. ') +
        beats[i].text);
  }

  function completeBeat(i) {
    var beat = beatsOf(sectionIx)[i];
    if (!beat) return finishSection();
    if (beat.covers) {
      beat.covers.forEach(function (c) { covered[sectionIx + ':' + c] = true; });
    }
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
  }

  function finishSection() {
    beatIx = beatsOf(sectionIx).length;
    hideFollowUp();
    if (sectionIx >= SCRIPT.length - 1) {
      disarm();
      paint();
      return say(SCRIPT[sectionIx].name + ' finished. That is the last section.');
    }
    armed = true;
    paint();
    startCountdown();
    var next = sections[sectionIx].querySelector('.rp-next');
    if (next) {
      var box = elBody.getBoundingClientRect();
      var it = next.getBoundingClientRect();
      if (it.bottom > box.bottom - readPad()) {
        landOn(elBody.scrollTop + (it.bottom - (box.bottom - readPad())) + 20);
      }
    }
    say(SCRIPT[sectionIx].name + ' finished. Scrolling to ' +
        SCRIPT[sectionIx + 1].name + ' in four seconds.');
  }

  function startCountdown() {
    window.clearTimeout(armTimer);
    var from = sectionIx;
    armTimer = window.setTimeout(function () {
      armTimer = null;
      if (mode === 'recording' && armed && sectionIx === from) goToSection(from + 1);
    }, ARM_MS);
  }

  function goToSection(ix) {
    if (ix < 0 || ix >= SCRIPT.length) return;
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
    for (var s = 0; s <= si; s++) {
      var last = s === si ? i : beatsOf(s).length;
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
    if (armed) { paint(); startCountdown(); }
    say('Recording resumed.');
  }
  function end() {
    clockStart = 0;
    clockPaid = 0;
    covered = {};
    disarm();
    hideFollowUp();
    beatIx = -1;
    probed = false;
    showSection(0, true);
    setMode('idle');
    openNotes(false);
    paint();
    say('Session ended.');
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

  elDoc.addEventListener('input', function () {
    ensureDoc();
    stampBlocks();
  });

  elDoc.addEventListener('keydown', function (e) {
    if (e.key === 'Escape') { e.preventDefault(); openNotes(false); return; }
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

  /* Drop a block at the end of the document and put the caret in it. */
  function appendBlock(el) {
    var last = elDoc.lastElementChild;
    if (last && last.nodeName === 'P' && !last.textContent.trim()) last.remove();
    elDoc.appendChild(el);
    var tail = para();
    elDoc.appendChild(tail);
    stampBlocks();
    if (!rp.classList.contains('notes-open')) openNotes(true);
    elDoc.focus({ preventScroll: true });
    caretTo(tail);
    elNoteScroll.scrollTop = elNoteScroll.scrollHeight;
    return el;
  }

  function takeQuote() {
    var text = quoteToHand();
    var bq = document.createElement('blockquote');
    bq.textContent = text || '';
    if (!text) bq.appendChild(document.createElement('br'));
    appendBlock(bq);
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
  btnNotes.addEventListener('click', function () { openNotes(); });
  document.getElementById('rp-quote').addEventListener('click', takeQuote);
  btnCue.addEventListener('click', advance);

  /* Reaching for the script puts the notes away — you cannot be writing in
     one and reading the other, and the drawer stands over the script. A wheel
     anywhere in the panel counts, except one that is scrolling the notes
     themselves. */
  elBody.addEventListener('pointerdown', function () { openNotes(false); });
  rp.addEventListener('wheel', function (e) {
    if (!rp.classList.contains('notes-open')) return;
    if (elNoteScroll.contains(e.target) &&
        elNoteScroll.scrollHeight > elNoteScroll.clientHeight + 1) return;
    openNotes(false);
  }, { passive: true });
  btnCueBack.addEventListener('click', back);

  /* Shortcuts. No arrow keys: they belong to the page, and macOS binds
     Ctrl+arrow to Mission Control anyway. Enter moves Ria on; the cue
     buttons carry forward and back. */
  window.addEventListener('keydown', function (e) {
    if (e.defaultPrevented || e.altKey) return;
    var t = e.target;
    if (t && (t.tagName === 'INPUT' || t.tagName === 'TEXTAREA' || t.isContentEditable)) return;
    if (e.metaKey) return;

    switch (e.key) {
      case 'Enter':
        e.preventDefault(); advance(); break;
      case ' ':
        e.preventDefault();
        if (mode === 'recording') pause();
        else if (mode === 'paused') resume();
        else start();
        break;
      case 'n':
      case 'N':
        e.preventDefault(); openNotes(); break;
      case 'Escape':
        if (rp.classList.contains('notes-open')) { e.preventDefault(); openNotes(false); }
        break;
      default:
    }
  });

  /* --- Drag, and the magnetic edges ----------------------------------------
     Drag by the header and the panel shrinks to a thumbnail under the
     cursor, the way Dia shows a tab mid-drag. Two targets appear at the
     edges; pull into one and the panel snaps flush to that side, under the
     Teams top bar. */
  (function draggable() {
    var head = rp.querySelector('.rp-header');
    var ox = 0, oy = 0, side = null, dragging = false;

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
      rp.style.transformOrigin = '';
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
