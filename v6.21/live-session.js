// ---------------------------------------------------------------- live session
// Two people, two computers, one screen. Both open the same link with the same
// room code on the end — index.html?room=p27 — and whatever one of them does,
// the other sees.
//
// It does not send pictures of the screen. Both browsers run the prototype on
// their own, and this file keeps them in step by passing along the things a
// person can actually do here:
//
//   a click        which thing was clicked
//   typing         what a field, or the notepad, now says
//   a shortcut     Enter, Space, Space Space, N, Escape, Cmd+P, Cmd+Enter
//   scrolling      how far down the script has been scrolled
//   dragging       where the panel was put, and which side it docked to
//
// and one more thing that is not an interaction: if either page is reloaded,
// both go back to the start together, so nobody is ever looking at a screen the
// other one cannot see.
//
// Without ?room= on the address this file does nothing at all, and the prototype
// behaves exactly as it always has.
//
// It is live-participant-testing's file with four changes, all of them because
// v6.21 is a different build underneath: the thing that gets dragged is the
// panel rather than the toolbar, the notepad is a contenteditable rather than a
// text box, the shortcuts are v6.21's, and the room code has to survive the walk
// from the panel to the questionnaire.

(function () {
  const room = new URLSearchParams(window.location.search).get('room');
  if (!room) return;

  // ------------------------------------------------------- the same starting line
  // The panel remembers one thing between visits: whether you have already been
  // walked round it. Two people who have used it different amounts would start
  // the session in different states — one with the seven-step card up, one
  // without — and every click after that would land somewhere else. In a shared
  // session the remembering is switched off, so both sides get the walk.
  const REMEMBERED = ['ria-v62-tips-seen'];
  try {
    // Both kinds of browser storage share one set of methods, so the replacements
    // have to be handed back the store they were called on. Binding them to the
    // long-term store instead — an easy slip — quietly sends everything meant for
    // this tab's own short-term store into the wrong drawer.
    const store = window.localStorage;
    const realGet = Storage.prototype.getItem;
    const realSet = Storage.prototype.setItem;
    Storage.prototype.getItem = function (key) {
      if (this === store && REMEMBERED.includes(key)) return null;
      return realGet.call(this, key);
    };
    Storage.prototype.setItem = function (key, value) {
      if (this === store && REMEMBERED.includes(key)) return;
      return realSet.call(this, key, value);
    };
  } catch (error) { /* private browsing has no storage to shim */ }

  // ------------------------------------------------------------------ the postman
  // Across the internet it goes through a Firebase Realtime Database, which is a
  // free Google service that does nothing but hold a little data and tell anyone
  // listening the moment it changes — no server of our own to run. With no
  // database address configured it falls back to a channel that only reaches
  // other tabs of the same browser on the same machine, which is enough to try
  // the thing out but no use for a real participant.
  const ME = Math.random().toString(36).slice(2, 10);
  const DB = (window.LIVE_DATABASE_URL || '').replace(/\/+$/, '');

  function connect(onMessage) {
    if (DB) {
      const path = `${DB}/rooms/${encodeURIComponent(room)}/events`;
      let ready = false;
      const stream = new EventSource(`${path}.json`);

      // The first thing the stream hands over is everything already in the room —
      // the messages sent before we arrived. Those have been acted on by whoever
      // was here and must not be acted on again, so the first delivery is thrown
      // away and only what arrives after it counts.
      stream.addEventListener('put', (event) => {
        const payload = JSON.parse(event.data || '{}');
        if (!ready) { ready = true; return; }
        if (payload.path === '/') return;
        if (payload.data) onMessage(payload.data);
      });
      stream.addEventListener('patch', (event) => {
        const payload = JSON.parse(event.data || '{}');
        if (!ready) return;
        if (payload.data) Object.values(payload.data).forEach(onMessage);
      });

      return (message) => {
        fetch(`${path}.json`, {
          method: 'POST',
          body: JSON.stringify(message),
        }).catch(() => { /* a dropped message is better than a thrown one */ });
      };
    }

    const channel = new BroadcastChannel(`live-${room}`);
    channel.onmessage = (event) => onMessage(event.data);
    return (message) => channel.postMessage(message);
  }

  // --------------------------------------------------------------- naming a thing
  // A message says which element was clicked, and the other page has to find the
  // same one. An id is the plain way to say it. Failing that, the element is
  // described by where it sits — third child of the second child of that id —
  // which holds because both pages are running the same prototype in the same
  // state, so their pages are built the same way. That covers the questionnaire,
  // whose rows are written by survey.js rather than sitting in the HTML: written
  // from the same list, in the same order, on both machines.
  function addressOf(el) {
    if (!el || el.nodeType !== 1) return null;
    if (el.id) return `#${CSS.escape(el.id)}`;
    const steps = [];
    let node = el;
    while (node && node.nodeType === 1 && node !== document.body) {
      if (node.id) { steps.unshift(`#${CSS.escape(node.id)}`); break; }
      const parent = node.parentNode;
      if (!parent) break;
      steps.unshift(`${node.tagName.toLowerCase()}:nth-child(${[].indexOf.call(parent.children, node) + 1})`);
      node = parent;
    }
    if (!steps.length) return null;
    return (steps[0].startsWith('#') ? '' : 'body>') + steps.join('>');
  }

  const find = (address) => { try { return document.querySelector(address); } catch (error) { return null; } };

  // ----------------------------------------------------------- carrying the room
  // The session does not end on the panel any more: Next goes to survey.html, and
  // a link with no room code on it would drop one person out of the session at
  // the exact moment the other walks into the questionnaire. Every link that
  // stays inside the prototype takes the code with it.
  function carryRoom() {
    document.querySelectorAll('a[href]').forEach((a) => {
      const href = a.getAttribute('href');
      if (!href || /^(https?:|mailto:|#)/.test(href)) return;
      const url = new URL(href, window.location.href);
      if (url.origin !== window.location.origin) return;
      url.searchParams.set('room', room);
      a.setAttribute('href', url.pathname + url.search + url.hash);
    });
  }

  // ------------------------------------------------------------------ the wiring
  function start() {
    carryRoom();

    // The panel is not on every page — the questionnaire has no panel and needs
    // none of the panel's wiring. Everything below is written to cope with its
    // absence rather than to check which page it is on.
    const panel = document.getElementById('rp');
    let quietScrollUntil = 0;
    let quietDragUntil = 0;
    let quietTypeUntil = 0;

    const send = connect(receive);
    const post = (message) => { message.from = ME; send(message); };

    const throttle = (fn, wait) => {
      let last = 0;
      let timer = null;
      return (...args) => {
        const now = Date.now();
        const gap = now - last;
        window.clearTimeout(timer);
        if (gap >= wait) { last = now; fn(...args); }
        else timer = window.setTimeout(() => { last = Date.now(); fn(...args); }, wait - gap);
      };
    };

    // ------------------------------------------------------------------- sending
    // Only things a person really did are passed on. Every event carries a flag
    // saying whether a human caused it or the code did, and the code's own clicks
    // are ignored — otherwise a click that makes the prototype click something
    // else would arrive twice at the other end and go twice as far.
    document.addEventListener('click', (event) => {
      if (!event.isTrusted) return;
      const address = addressOf(event.target);
      if (address) post({ t: 'click', a: address, x: event.clientX, y: event.clientY });
    }, true);

    // Two kinds of typing. A field has a value; the notepad is a contenteditable
    // and has none, so what travels is its marked-up contents — the stamps the
    // panel puts on each block included, or the other side would re-stamp them
    // with its own clock and the two pads would disagree about when a line was
    // written.
    document.addEventListener('input', (event) => {
      if (!event.isTrusted || Date.now() < quietTypeUntil) return;
      const el = event.target;
      // A radio or a checkbox has no typing in it. Its input event is the click
      // that ticked it arriving a second time — and on the receiving side that is
      // a click this file put there itself, so the value would be posted straight
      // back to the person who chose it. The click already says everything a tick
      // has to say.
      if (el.type === 'radio' || el.type === 'checkbox') return;
      const address = addressOf(el);
      if (!address) return;
      if (el.isContentEditable) post({ t: 'write', a: address, h: el.innerHTML });
      else post({ t: 'type', a: address, v: el.value });
    }, true);

    // v6.21's shortcuts, not the mid-fi build's. Two rules keep them from
    // doubling up with the typing above: while the caret is in something
    // editable only the transport keys travel, because everything else in that
    // state is a letter the input mirror has already sent; and Space Space is
    // sent as one message rather than two, because the pair only counts as a
    // quote if the second lands within 400ms of the first, and two messages
    // crossing the internet separately cannot promise that.
    const SHARED_KEYS = [' ', 'n', 'N', 'Enter', 'Escape',
                         'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'];
    const DOUBLE_MS = 400;
    let lastSpace = 0;

    document.addEventListener('keydown', (event) => {
      if (!event.isTrusted) return;
      const held = [event.ctrlKey, event.metaKey, event.shiftKey, event.altKey];
      const transport = (event.ctrlKey || event.metaKey) && !event.shiftKey
                        && (event.key === 'p' || event.key === 'P' || event.key === 'Enter');
      const target = document.activeElement;
      const editing = target && (target.tagName === 'INPUT' || target.tagName === 'TEXTAREA'
                                 || target.isContentEditable);

      // Enter in a one-line field is not typing, it is the end of typing: it is
      // how the questionnaire is finished, and the hint under the P number says
      // so. It travels. Enter in the notepad or the reasoning box does not — in
      // those it makes a new line, which the contents mirror already carries, and
      // replaying it would put a second break at wherever the other side's caret
      // happens to be sitting.
      const submitting = event.key === 'Enter' && target && target.tagName === 'INPUT';

      if (transport) { post({ t: 'key', k: event.key, a: addressOf(target), m: held }); return; }
      if (submitting) { post({ t: 'key', k: 'Enter', a: addressOf(target), m: held }); return; }
      if (editing || !SHARED_KEYS.includes(event.key)) return;

      if (event.key === ' ') {
        if (event.repeat) return;
        const now = Date.now();
        const double = now - lastSpace < DOUBLE_MS;
        lastSpace = double ? 0 : now;
        post({ t: 'key', k: ' ', d: double, a: addressOf(target), m: held });
        return;
      }
      post({ t: 'key', k: event.key, a: addressOf(target), m: held });
    }, true);

    document.addEventListener('scroll', throttle((event) => {
      if (Date.now() < quietScrollUntil) return;
      const address = addressOf(event.target);
      if (address) post({ t: 'scroll', a: address, y: event.target.scrollTop });
    }, 70), true);

    // Dragging the panel has no event of its own to listen for — it just moves.
    // So watch the panel itself, and say where it has got to whenever it changes.
    // Docking travels with it, because which side it is docked to is a class
    // rather than a position and a panel that arrived at the edge without it
    // would sit there with four rounded corners and the wrong shadow.
    //
    // Those two classes and no others. The panel wears its whole state on that
    // element — is-recording, is-done, notes-open — and sending the lot would
    // undo the very thing that caused it: pressing N changes the class, so the
    // class would arrive first and open the notes, and then the keypress would
    // arrive and toggle them shut again. What a person did travels as what they
    // did; only the position, which nothing else can express, travels as itself.
    const DOCK = ['is-docked-left', 'is-docked-right'];
    if (panel) {
      const moved = throttle(() => {
        if (Date.now() < quietDragUntil) return;
        post({
          t: 'move',
          x: panel.style.left,
          y: panel.style.top,
          k: DOCK.filter((c) => panel.classList.contains(c)),
        });
      }, 70);
      new MutationObserver(moved).observe(panel, { attributes: true, attributeFilter: ['style'] });
    }

    // ----------------------------------------------------------------- receiving
    function receive(message) {
      if (!message || message.from === ME) return;

      if (message.t === 'reload') {
        // Marked before reloading so that the fresh page knows it was told to, and
        // does not turn round and tell the other side to reload in its turn.
        try { window.sessionStorage.setItem('live-told-to-reload', '1'); } catch (error) { /* no storage */ }
        window.location.reload();
        return;
      }

      if (message.t === 'click') {
        const el = find(message.a);
        if (el) el.dispatchEvent(new MouseEvent('click', {
          bubbles: true, cancelable: true, view: window, clientX: message.x, clientY: message.y,
        }));
        return;
      }

      if (message.t === 'type') {
        const el = find(message.a);
        if (el && el.value !== message.v) {
          el.value = message.v;
          el.dispatchEvent(new Event('input', { bubbles: true }));
        }
        return;
      }

      if (message.t === 'write') {
        const el = find(message.a);
        if (el && el.innerHTML !== message.h) {
          // The pad's own input handler tidies the blocks and drags the caret back
          // into view. Both are right when you are the one typing and wrong when
          // you are watching: the caret is not yours to move. So the contents go
          // in and the handler is left alone — and the quiet spell stops the write
          // we just made being read back as something this side typed.
          quietTypeUntil = Date.now() + 200;
          el.innerHTML = message.h;
        }
        return;
      }

      if (message.t === 'key') {
        const el = find(message.a) || document.body;
        const held = message.m || [];
        // dispatchEvent hands back false when a listener called preventDefault,
        // which is how this side says it has dealt with the key itself.
        const press = () => el.dispatchEvent(new KeyboardEvent('keydown', {
          key: message.k, bubbles: true, cancelable: true,
          ctrlKey: !!held[0], metaKey: !!held[1], shiftKey: !!held[2], altKey: !!held[3],
        }));
        const wanted = press();
        // The second half of a double space, put where the panel is looking for
        // it: close enough behind the first to count, far enough not to be the
        // same press.
        if (message.d) window.setTimeout(press, 60);
        // A browser submits a form when Enter is pressed in one of its fields,
        // but only for a press a person made — a keydown built in script is not
        // enough, however faithful. So the submit that would have followed is
        // asked for by name, unless something on this side has already taken the
        // key for itself.
        if (message.k === 'Enter' && wanted && el.form && el.tagName === 'INPUT') {
          el.form.requestSubmit();
        }
        return;
      }

      if (message.t === 'scroll') {
        const el = find(message.a);
        if (el) {
          // Moving it here fires a scroll of our own, which would bounce straight
          // back and set off the same move at the other end. The short quiet spell
          // is what stops the two pages pushing each other up and down the page.
          quietScrollUntil = Date.now() + 200;
          el.scrollTop = message.y;
        }
        return;
      }

      if (message.t === 'move' && panel) {
        quietDragUntil = Date.now() + 200;
        panel.style.left = message.x;
        panel.style.top = message.y;
        const docked = message.k || [];
        DOCK.forEach((c) => panel.classList.toggle(c, docked.includes(c)));
      }
    }

    // ------------------------------------------------------------- the reload rule
    // Reloading is the one thing that cannot be mirrored, because a reloaded page
    // has forgotten everything. So instead of trying to catch up, the other side is
    // sent back to the start too, and the pair carry on from there together.
    //
    // Following Next to the questionnaire is not a reload, though it looks like
    // one from here: it is a different page, arriving for the first time. The
    // seen-before mark is kept per page for that reason, so walking from the panel
    // to the survey does not send the other side back to the top of the script.
    let told = false;
    let seenBefore = false;
    const seenKey = `live-seen-before:${window.location.pathname}`;
    try {
      const store = window.sessionStorage;
      told = store.getItem('live-told-to-reload') === '1';
      seenBefore = store.getItem(seenKey) === '1';
      store.removeItem('live-told-to-reload');
      store.setItem(seenKey, '1');
    } catch (error) { /* no storage: reloads simply will not be shared */ }

    if (seenBefore && !told) post({ t: 'reload' });
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start);
  else start();
})();
