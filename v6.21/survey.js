/* ---------------------------------------------------------------------------
   v6.21 — the post-session questionnaire

   Two steps and a thank you. Every question below is written into the page
   from these lists, so the wording a participant reads, the key it lands on
   in the JSON and the direction it is scored in are the same three lines of
   one object. A form whose copy lives in the HTML and whose scoring lives in
   the script will eventually disagree with itself, and the disagreement is
   invisible until the numbers are already wrong.
--------------------------------------------------------------------------- */
(function () {
  'use strict';

  /* The ten, in Brooke's order and Brooke's words. The product's name was in
     them and is out again: ten sentences with "Ria" in each one read as an
     advert for it, and the SUS is a scale whose scores are only comparable
     to published ones if the sentences are the published ones. The eyebrow
     at the top of the page says what "the system" is, once.

     `positive` is the direction: odd items count up from 1, even items count
     down from 5. It is stated per item rather than derived from the index so
     that reordering the list cannot silently invert a score. */
  var SUS = [
    { id: 'sus1',  positive: true,  q: 'I think that I would like to use this system frequently.' },
    { id: 'sus2',  positive: false, q: 'I found the system unnecessarily complex.' },
    { id: 'sus3',  positive: true,  q: 'I thought the system was easy to use.' },
    { id: 'sus4',  positive: false, q: 'I think that I would need the support of a technical person to be able to use this system.' },
    { id: 'sus5',  positive: true,  q: 'I found the various functions in this system were well integrated.' },
    { id: 'sus6',  positive: false, q: 'I thought there was too much inconsistency in this system.' },
    { id: 'sus7',  positive: true,  q: 'I would imagine that most people would learn to use this system very quickly.' },
    { id: 'sus8',  positive: false, q: 'I found the system very cumbersome to use.' },
    { id: 'sus9',  positive: true,  q: 'I felt very confident using the system.' },
    { id: 'sus10', positive: false, q: 'I needed to learn a lot of things before I could get going with this system.' },
  ];

  /* The three, each with the question it is really asking. No baseline beside
     them: a number printed next to the scale is an anchor, and a participant
     shown 4.6 before answering rates against the 4.6 rather than against the
     thing. Comparing rounds is the analysis's job, after the fact, where the
     comparison cannot move the answer it is comparing. */
  var NUF = [
    { id: 'new',      name: 'New',      sub: 'How different is this from what you use today?' },
    { id: 'useful',   name: 'Useful',   sub: 'Does it solve a problem you actually have?' },
    { id: 'feasible', name: 'Feasible', sub: 'Could it work like this in a real session?' },
  ];

  var form     = document.getElementById('sv-form');
  var stepSus  = document.getElementById('sv-step-sus');
  var stepNuf  = document.getElementById('sv-step-nuf');
  var thanks   = document.getElementById('sv-thanks');
  var progress = document.getElementById('sv-progress');
  var elError  = document.getElementById('sv-error');
  var btnNext  = document.getElementById('sv-next');
  var btnBack  = document.getElementById('sv-back');
  var elWhy    = document.getElementById('sv-why');
  var elPid    = document.getElementById('sv-pid');

  var startedAt = new Date();
  var step = 1;
  var payload = null;          /* kept so the thank you can hand it over again */

  /* --- Building a row ------------------------------------------------------
     One shape for both steps: something to read on the left, five radios on
     the right. The fieldset is the group; its legend is the question, said
     once, so a screen reader does not read all ten of them at every box. */
  function scale(name, labelledBy) {
    var wrap = document.createElement('div');
    wrap.className = 'sv-scale';
    wrap.setAttribute('role', 'radiogroup');
    wrap.setAttribute('aria-labelledby', labelledBy);
    for (var v = 1; v <= 5; v++) {
      var input = document.createElement('input');
      input.type = 'radio';
      input.name = name;
      input.value = String(v);
      input.id = name + '-' + v;
      var label = document.createElement('label');
      label.setAttribute('for', input.id);
      label.textContent = String(v);
      wrap.append(input, label);
    }
    return wrap;
  }

  function buildSus() {
    var list = document.getElementById('sv-sus');
    SUS.forEach(function (item, i) {
      var li = document.createElement('li');
      li.className = 'sv-row';
      li.dataset.field = item.id;

      var text = document.createElement('div');
      text.className = 'sv-row-t';
      var p = document.createElement('p');
      p.className = 'sv-q';
      p.id = item.id + '-q';
      var n = document.createElement('span');
      n.className = 'sv-n';
      n.textContent = (i + 1) + '.';
      p.append(n, document.createTextNode(item.q));
      text.append(p);

      li.append(text, scale(item.id, p.id));
      list.append(li);
    });
  }

  function buildNuf() {
    var box = document.getElementById('sv-nuf');
    NUF.forEach(function (item) {
      var row = document.createElement('div');
      row.className = 'sv-row';
      row.dataset.field = item.id;

      var text = document.createElement('div');
      text.className = 'sv-row-t';
      var name = document.createElement('p');
      name.className = 'sv-name';
      name.id = item.id + '-q';
      name.textContent = item.name;
      var sub = document.createElement('p');
      sub.className = 'sv-sub';
      sub.textContent = item.sub;
      text.append(name, sub);

      row.append(text, scale(item.id, name.id));
      box.append(row);
    });
  }

  /* --- Reading it back ----------------------------------------------------- */
  function answer(id) {
    var el = form.querySelector('input[name="' + id + '"]:checked');
    return el ? Number(el.value) : null;
  }

  /* Mark what is missing, put the first one on screen, and say how many.
     Nothing is skippable: a SUS with a hole in it cannot be scored, and a
     NUF number that was never given is not the same as a low one. */
  function check(items) {
    var missing = items.filter(function (it) { return answer(it.id) === null; });
    items.forEach(function (it) {
      var row = form.querySelector('[data-field="' + it.id + '"]');
      row.classList.toggle('is-missing', answer(it.id) === null);
    });
    if (!missing.length) { hideError(); return true; }
    showError(missing.length === 1
      ? 'One answer is still missing.'
      : missing.length + ' answers are still missing.');
    form.querySelector('[data-field="' + missing[0].id + '"]')
        .scrollIntoView({ block: 'center', behavior: 'smooth' });
    return false;
  }

  function showError(msg) { elError.textContent = msg; elError.hidden = false; }
  function hideError() { elError.hidden = true; }

  /* --- The score -----------------------------------------------------------
     Brooke's: each item contributes 0–4 — the answer less 1 going up, 5 less
     the answer going down — and the forty possible points are stretched to
     100. Reported to one decimal because ×2.5 lands on halves. */
  function susScore() {
    var raw = SUS.reduce(function (sum, item) {
      var v = answer(item.id);
      return sum + (item.positive ? v - 1 : 5 - v);
    }, 0);
    return Math.round(raw * 2.5 * 10) / 10;
  }

  function collect(pid) {
    var submittedAt = new Date();
    var sus = {};
    SUS.forEach(function (item) {
      sus[item.id] = { question: item.q, positive: item.positive, answer: answer(item.id) };
    });
    var nuf = {};
    NUF.forEach(function (item) {
      nuf[item.id] = { name: item.name, question: item.sub, answer: answer(item.id) };
    });
    return {
      participant: pid,
      build: 'v6.21',
      startedAt: startedAt.toISOString(),
      submittedAt: submittedAt.toISOString(),
      /* How long they spent on the questionnaire, not on the session. A
         two-minute SUS and a twenty-second one are not the same evidence. */
      durationSeconds: Math.round((submittedAt - startedAt) / 1000),
      sus: { scale: '1 strongly disagree – 5 strongly agree', items: sus, score: susScore() },
      nuf: {
        scale: '1–5',
        items: nuf,
        total: NUF.reduce(function (s, i) { return s + answer(i.id); }, 0),
        why: elWhy.value.trim(),
      },
      userAgent: navigator.userAgent,
    };
  }

  /* Saved before it is downloaded, and under a key that names the
     participant, so a blocked download or a closed tab is a nuisance rather
     than a lost session. `sv-download` hands the same object over again. */
  function keep(data) {
    try {
      window.localStorage.setItem('ria.survey.' + data.participant, JSON.stringify(data));
    } catch (e) { /* private window, full disk — the download is the record */ }
  }

  function download(data) {
    try { return save(data); } catch (e) { return null; }
  }

  function save(data) {
    var name = 'ria-' + data.participant + '-sus-nuf-'
             + data.submittedAt.slice(0, 10) + '.json';
    var blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
    var url = URL.createObjectURL(blob);
    var a = document.createElement('a');
    a.href = url;
    a.download = name;
    document.body.append(a);
    a.click();
    a.remove();
    window.setTimeout(function () { URL.revokeObjectURL(url); }, 1000);
    return name;
  }

  /* --- Moving between the two ---------------------------------------------- */
  function show(n) {
    step = n;
    stepSus.hidden = n !== 1;
    stepNuf.hidden = n !== 2;
    btnBack.hidden = n !== 2;
    btnNext.textContent = n === 1 ? 'Next' : 'Finish';
    progress.textContent = 'Step ' + n + ' of 2';
    hideError();
    window.scrollTo({ top: 0, behavior: 'smooth' });
    if (n === 2) {
      /* The first thing on the second step is a question, not the answer
         box at the bottom of it, so nothing is focused — moving the caret
         into the P number here would scroll past the three ratings it is
         meant to accompany. */
      stepNuf.querySelector('input').focus({ preventScroll: true });
    }
  }

  function finish() {
    if (!check(NUF)) return;
    var num = elPid.value.trim().replace(/^[pP]/, '');
    if (!num) {
      elPid.parentNode.classList.add('is-missing');
      showError('A participant number is needed before this can be filed.');
      elPid.focus();
      return;
    }
    elPid.parentNode.classList.remove('is-missing');
    hideError();

    payload = collect('P' + num);
    keep(payload);

    /* The screen changes first and the file is fetched second, because the two
       can fail apart. A browser that refuses the download — a policy, a sandbox,
       an embedded viewer — used to leave the participant sitting on a filled-in
       form with no sign anything had happened, while the answers were in fact
       already saved. What was asked of them is over either way, so say so, then
       try for the file; the thank you keeps a Download again for when it did
       not come. */
    form.hidden = true;
    document.querySelector('.sv-top').hidden = true;
    thanks.hidden = false;
    thanks.scrollIntoView({ block: 'start' });

    download(payload);
  }

  /* Submit is the one route out of a step, so Enter anywhere in the form —
     the P number included, which is what the hint under it promises — does
     the same thing the button does. */
  form.addEventListener('submit', function (e) {
    e.preventDefault();
    if (step === 1) { if (check(SUS)) show(2); }
    else finish();
  });

  btnBack.addEventListener('click', function () { show(1); });

  /* Answering clears the mark on that row rather than waiting for the next
     press of Next to notice. */
  form.addEventListener('change', function (e) {
    var row = e.target.closest('.sv-row');
    if (row) row.classList.remove('is-missing');
  });
  elPid.addEventListener('input', function () {
    elPid.parentNode.classList.remove('is-missing');
  });

  /* The hint under the field promises Enter finishes it, so the field says so
     itself rather than leaning on the browser's habit of submitting a form when
     Enter is pressed in one of its boxes. That habit is real but conditional —
     it wants a form with a submit button and a keypress the browser itself
     made — and in a shared session the second condition is not met on the side
     that is only watching: a key that arrived over the wire is not a key
     somebody pressed here. */
  elPid.addEventListener('keydown', function (e) {
    if (e.key !== 'Enter') return;
    e.preventDefault();
    form.requestSubmit();
  });

  document.getElementById('sv-download').addEventListener('click', function () {
    if (payload) download(payload);
  });

  buildSus();
  buildNuf();
  show(1);
}());
