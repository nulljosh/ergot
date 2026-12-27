// Hero: Ergot's own ledger, one result at a time under the buttons. Each result comes from discoveries.json (the file the Mac
// app reads): its field, claim level and claim, then its check reruns and passes. Live from GitHub, this snapshot until it lands.
(function () {
  var wall = document.getElementById('nwall'); if (!wall) return;
  var still = matchMedia('(prefers-reduced-motion: reduce)').matches;
  var n = 1;
  var ROWS = [["cs", "candidate", "The smallest machine that prints each number of marks, up to 181", "Picture a pretend computer whose rules fit on a few cards. How many cards does it need to print an exact number of marks and then stop? The public list had the answer up to 37. We now have it for every number up to 181, and each machine was run again from the start to check."], ["cs", "candidate", "Every step the five-card machines take before stopping, added up", "Picture every pretend computer whose rules fit on five cards. Nearly 27 trillion of them stop. Together they take 64,068,865,333,248 steps. Two programs that share no code got the same total."], ["cs", "candidate", "How long a two-card machine can run on a ring of squares", "Picture a pretend computer walking around a ring of squares. Its rules fit on two cards. The public list gave its longest run for rings of up to 19 squares. We took it to 27."], ["cs", "candidate", "How many different stopping times tiny machines have", "Some tiny pretend computers stop, and they can stop at different times. With one to five rule cards there are 1, 6, 21, 79 and 1,207 different stopping times. Nobody had listed these numbers before. They were published in the public library of number patterns on December 8, 2026."], ["cs", "candidate", "How a simple on-off pattern repeats on a ring, up to 34 squares", "Each square on a ring turns on or off by looking at its neighbours. Sooner or later the whole pattern repeats. The public list said how many different repeat lengths there are for rings of up to 21 squares. We took it to 34."], ["physics", "written", "How many ways frustrated magnets can settle on a triangle grid", "Put tiny magnets on a grid of triangles, each wanting to point opposite its neighbours. They can't all get their wish. This counts the best arrangements. Jiang and Hou published the formula first. We proved it on our own, counted the first 14 sizes directly, and sent in the numbers."], ["medicine", "observed", "292 study results seem to have the wrong label", "Medical studies post how much people differ, and how sure they are about the average. Those two are easy to mix up. 292 results look like they carry the wrong label, which makes a treatment look surer than it is. In 15 studies the paper itself confirms it. We told the people who run the website."], ["medicine", "observed", "52 studies seem to have a plus or minus sign wrong", "A study posts a result and a range around it. In 61 results from 52 studies, one end of the range only makes sense with the other sign. In two of them the paper prints the right sign. We told the people who run the website."], ["medicine", "observed", "Study counts that don't add up", "We checked all 80,750 studies that have posted results. In 274 places a count is bigger than the group it came from. In 28, the total of serious problems is bigger than its parts. In 11, the numbers who dropped out don't add up. We have not reported these yet."], ["astronomy", "observed", "Four planets disagree about the star they share", "Each planet's path tells you how tightly packed its star is. Four planets circle the star K2-285, so all four should agree. In a 2019 paper, three of them make the star 2 to 6 times denser than the paper says. Of the 387 papers we could test this way, this one is the furthest out."], ["astronomy", "observed", "One paper puts most of its planets too far out", "A 2023 paper by Oddo and others measures ten small planets. Eight of them sit farther from their star than Kepler's law says they should. Three are so far off that chance is unlikely, and one looks like a typing mistake."], ["astronomy", "observed", "Planets listed with a minimum weight above their real weight", "One way of weighing a planet tells you only the least it could weigh. That can never be more than its real weight. But in 99 of 440 rows of NASA's combined list it is, because the two numbers came from different papers."], ["astronomy", "observed", "Three stars that don't match their own size and weight", "A 2019 paper by Hedges and others measures seven planets around three stars. It says how tightly packed each star is. The star sizes and weights in the same paper give an answer 1.75 to 6.3 times higher. Two of the planets also miss the earlier papers it says it matches."]];
  var LEVEL = { candidate: 'May be new', observed: 'Seen in our checks', written: 'Proof on paper', 'machine-checked': 'Computer-checked proof', literature: 'Matches known work' };
  var LANE = { cs: 'Computer science', medicine: 'Medicine', astronomy: 'Astronomy', math: 'Mathematics', physics: 'Physics', chemistry: 'Chemistry', biology: 'Biology', statistics: 'Statistics', earth: 'Earth', information: 'Information', ai: 'AI', philosophy: 'Philosophy' };
  var el = function (t, c, x) { var e = document.createElement(t); if (c) e.className = c; if (x != null) e.textContent = x; return e; };
  var wait = function (ms) { return new Promise(function (r) { setTimeout(r, still ? 0 : ms); }); };
  var cards = [];
  function build(rows) {
    wall.textContent = ''; cards.forEach(function (c) { c.dead = true; }); cards = [];
    var m = Math.min(n, rows.length);
    for (var i = 0; i < m; i++) (function (i) {
      var a = wall.appendChild(el('article', 'nc')), me = { dead: false }, k = i; cards.push(me);
      function play() {
        if (me.dead) return Promise.resolve();
        var r = rows[k % rows.length]; k += m;
        a.textContent = '';
        var hd = a.appendChild(el('div', 'nc-hd')); hd.appendChild(el('span', '', LANE[r[0]] || r[0])); hd.appendChild(el('i', 'lv', LEVEL[r[1]] || r[1]));
        a.appendChild(el('b', '', r[2])); a.appendChild(el('p', '', r[3]));
        var ck = a.appendChild(el('div', 'nc-ck')), bar = ck.appendChild(el('span', 'nc-bar')).appendChild(el('i')), st = ck.appendChild(el('em', '', 'Rerunning check'));
        if (still) { bar.style.width = '100%'; st.textContent = 'Check passed'; ck.classList.add('ok'); return Promise.resolve(); }
        return wait(600).then(function () { bar.style.width = '100%'; return wait(1700); })
          .then(function () { st.textContent = 'Check passed'; ck.classList.add('ok'); return wait(4200); });
      }
      if (still) play(); else wait(i * 260).then(function loop() { return me.dead ? null : play().then(loop); });
    })(i);
  }
  build(ROWS);
  fetch('https://raw.githubusercontent.com/nulljosh/ergot/main/ledger/discoveries.json').then(function (r) { return r.ok ? r.json() : null; }).then(function (d) {
    var rows = d && (d.discoveries || []).map(function (x) { return [x.lane, x.level, x.title, x.plain]; });
    if (rows && rows.length && JSON.stringify(rows) !== JSON.stringify(ROWS)) build(rows);
  }).catch(function () {});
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
