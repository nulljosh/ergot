// The clock at the end of the menu bar.
(function () {
  var t = document.getElementById('bar-clock'); if (!t) return;
  (function tick() {
    var d = new Date(), day = document.createElement('span'); day.className = 'day';
    day.textContent = d.toLocaleDateString('en-US', { weekday: 'short', month: 'short', day: 'numeric' }).replace(',', '') + '\u2002';
    t.replaceChildren(day, d.toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' }));
    setTimeout(tick, 60050 - d % 60000);
  })();
})();

// The terminal pill types the lab's results, one after another. Titles come from discoveries.json (the file the Mac app
// reads), live from GitHub; this snapshot until it lands. Reduced motion keeps the one line in the page.
(function () {
  var line = document.getElementById('prompt-line');
  if (!line || matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  var ROWS = ["The smallest tiny computer for every number of marks up to 181", "Every step taken by tiny computers with five rule cards, added up", "How long can a tiny computer walk around a ring before it stops?", "At how many different times can tiny computers stop?", "How long before a simple on-off pattern repeats?", "How many ways can magnets settle when they can't all agree?", "292 study results seem to have the wrong label", "52 studies seem to have a plus or minus sign wrong", "Study counts that don't add up", "Four planets disagree about the star they share", "One paper puts most of its planets too far from their stars", "99 planets are listed with a \"minimum\" weight above their real weight", "One paper's facts about three stars don't fit together"];
  fetch('https://raw.githubusercontent.com/nulljosh/ergot/main/ledger/discoveries.json').then(function (r) { return r.ok ? r.json() : null; }).then(function (d) {
    var t = d && (d.discoveries || []).map(function (x) { return x.title; }).filter(Boolean);
    if (t && t.length) ROWS = t;
  }).catch(function () {});
  var k = 0, n = 0;
  (function type() {
    var s = ROWS[k % ROWS.length];
    line.textContent = s.slice(0, ++n);
    if (n < s.length) return setTimeout(type, 38);
    k++; n = 0; setTimeout(type, 3600);
  })();
})();

// The app film: plays while it is on screen, with a pause button. Reduced motion never starts it by itself.
(function () {
  var v = document.getElementById('hero-film'), b = document.getElementById('hero-pause'); if (!v || !b) return;
  var held = matchMedia('(prefers-reduced-motion: reduce)').matches;
  function show() { b.classList.toggle('paused', held); b.setAttribute('aria-label', held ? 'Play the film' : 'Pause the film'); }
  function go() { var p = v.play(); if (p) p.catch(function () { held = true; show(); }); }
  b.hidden = false; show();
  b.addEventListener('click', function () { held = !held; show(); if (held) v.pause(); else go(); });
  new IntersectionObserver(function (e) { if (e[0].isIntersecting && !held) go(); else v.pause(); }, { threshold: .2 }).observe(v);
})();

// Hero scroll parallax: one number, --p, from 0 at the top to 1 when the card has scrolled away. hero.css turns it into
// depth. It eases toward the scroll position, stops when it gets there, and stays off under reduced motion.
(function () {
  var card = document.querySelector('.hero-card');
  if (!card || matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  var now = 0, raf = 0, end = 1;
  function measure() { end = card.offsetTop + card.offsetHeight; }
  function goal() { return Math.min(1, Math.max(0, scrollY / end)); }
  function step() {
    var d = goal() - now;
    now = Math.abs(d) < .0005 ? goal() : now + d * .18;
    card.style.setProperty('--p', now.toFixed(4));
    raf = now === goal() ? 0 : requestAnimationFrame(step);
    if (!raf) card.classList.remove('moving');
  }
  function wake() { if (!raf && now !== goal()) { card.classList.add('moving'); raf = requestAnimationFrame(step); } }
  measure(); now = goal(); card.style.setProperty('--p', now.toFixed(4));
  addEventListener('scroll', wake, { passive: true });
  addEventListener('resize', function () { measure(); wake(); });
  addEventListener('load', measure);
})();
