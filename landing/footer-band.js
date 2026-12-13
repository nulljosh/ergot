// Footer band: one glyph per lane and the Ergot mark, cut like a line engraving and all in motion. Faint rules run across
// the band; inside a glyph they thicken, and thicken again on the side facing away from the light. Each glyph acts out
// what its lane studies. Runs only while on screen, about 30 frames a second, and holds still under reduced motion.
(function () {
  var band = document.querySelector('.word-band'), canvas = band && band.querySelector('canvas'), ctx = canvas && canvas.getContext('2d');
  if (!ctx) return;
  var P = Math.PI, sin = Math.sin, cos = Math.cos;
  function dot(c, x, y, r) { c.beginPath(); c.arc(x, y, r, 0, 7); c.fill(); }
  function line(c, pts, w) { c.lineWidth = w; c.beginPath(); pts.forEach(function (p) { c.lineTo(p[0], p[1]); }); c.stroke(); }
  function ease(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }
  var GRAIN = new Path2D('M0 0C4.65 0 6.2 -4.62 6.2 -8.82C6.2 -14.28 2.79 -18.48 0 -21C-2.79 -18.48 -6.2 -14.28 -6.2 -8.82C-6.2 -4.62 -4.65 0 0 0Z');
  var SPUR = new Path2D('M0 0C6.5 1 12.5 -2.6 17.4 -10.4C22 -17.8 25 -26.5 26 -37C19 -31 13.4 -24.6 9 -18C6 -13.4 3 -9 -.6 -5.2C-3 -2.6 -2.4 -.4 0 0Z');
  var PATH = [[8, 62], [20, 26], [32, 54], [44, 18], [56, 62], [68, 48], [80, 78], [90, 84]];  // a Collatz orbit falling home

  // Each glyph draws itself on a 100 unit square at time t (seconds).
  var GLYPHS = [
    function (c, t) {  // math: a point runs down the orbit
      line(c, PATH, 7);
      var f = (t * .9) % (PATH.length + 1), i = Math.min(PATH.length - 2, Math.floor(f)), k = Math.min(1, f - i), a = PATH[i], b = PATH[i + 1];
      dot(c, a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, 9);
    },
    function (c, t) {  // cs: a tape slides under its head
      var step = Math.floor(t * .8), k = ease((t * .8 - step) * 2.2), x0 = -(k * 24);
      c.save(); c.beginPath(); c.rect(4, 50, 92, 36); c.clip(); c.lineWidth = 6;
      for (var i = -1; i < 6; i++) { var x = 4 + i * 24 + 24 + x0; c.strokeRect(x, 56, 24, 24); if ((i + step + 60) * 7 % 5 < 2) c.fillRect(x + 7, 63, 10, 10); }
      c.restore(); c.beginPath(); c.moveTo(50, 46); c.lineTo(34, 18); c.lineTo(66, 18); c.fill();
    },
    function (c, t) {  // physics: three spins, two agree, the third keeps flipping
      var V = [[50, 20], [20, 76], [80, 76]]; c.lineWidth = 5; c.beginPath(); V.forEach(function (v) { c.lineTo(v[0], v[1]); }); c.closePath(); c.stroke();
      V.forEach(function (v, i) { var a = i === 1 ? 0 : i === 2 ? P : P * ease((sin(t * 1.3) * 1.6 + 1) / 2); c.save(); c.translate(v[0], v[1]); c.rotate(a);
        c.beginPath(); c.moveTo(0, -18); c.lineTo(11, 2); c.lineTo(4, 2); c.lineTo(4, 16); c.lineTo(-4, 16); c.lineTo(-4, 2); c.lineTo(-11, 2); c.fill(); c.restore(); });
    },
    function (c, t) {  // chemistry: a branched carbon chain, flexing
      var w = function (i) { return sin(t * 1.5 + i * 1.2) * 4; }, A = [[12, 64 + w(0)], [34, 44 + w(1)], [56, 60 + w(2)], [82, 42 + w(3)]];
      line(c, A, 6); line(c, [A[1], [34 + w(4), 16]], 6); line(c, [A[2], [56 + w(5), 88]], 6);
      A.concat([[34 + w(4), 16], [56 + w(5), 88]]).forEach(function (p) { dot(c, p[0], p[1], 8); });
    },
    function (c, t) {  // biology: the helix turns
      for (var s = 0; s < 2; s++) { var pts = []; for (var y = 6; y <= 94; y += 4) pts.push([50 + sin(y / 14 + t * 1.2 + s * P) * 24, y]); line(c, pts, 7); }
      for (y = 12; y <= 90; y += 11) { var x = sin(y / 14 + t * 1.2) * 24; line(c, [[50 - x, y], [50 + x, y]], 3.5); }
    },
    function (c, t) {  // the mark: the spur sways, the ear breathes
      c.save(); c.translate(50, 50); c.scale(1.42, 1.42); c.translate(-33, -32);
      [[28.4, 56.2, -42], [31.6, 56.2, 42], [30, 23.4, 0], [28.4, 38.8, -42]].forEach(function (g, i) { c.save(); c.translate(g[0], g[1]); c.rotate((g[2] + sin(t * 1.1 + i) * 4) * P / 180); c.fill(GRAIN); c.restore(); });
      c.save(); c.translate(31.2, 39.2); c.rotate(sin(t * 1.1) * .10); c.fill(SPUR); c.restore();
      line(c, [[30, 62], [30, 54]], 3); c.restore();
    },
    function (c, t) {  // medicine: a forest plot, its estimates settling on the line
      for (var y = 8; y < 94; y += 12) c.fillRect(48, y, 4, 7);
      [[26, 30], [50, 22], [74, 34]].forEach(function (r, i) { var x = 50 + sin(t * .9 + i * 2.1) * 16; line(c, [[x - r[1], r[0]], [x + r[1], r[0]]], 5); c.save(); c.translate(x, r[0]); c.rotate(P / 4); c.fillRect(-7, -7, 14, 14); c.restore(); });
    },
    function (c, t) {  // statistics: the bell curve, and a draw falling through it
      var f = function (x) { return 82 - 62 * Math.exp(-Math.pow((x - 50) / 17, 2) / 2); }, pts = []; for (var x = 4; x <= 96; x += 4) pts.push([x, f(x)]);
      line(c, pts, 7); line(c, [[4, 90], [96, 90]], 4); x = 50 + sin(t * .8) * 36; dot(c, x, f(x), 9);
    },
    function (c, t) {  // astronomy: a planet, faster when it is near its star
      c.save(); c.translate(50, 50); c.rotate(-.35); c.lineWidth = 5; c.beginPath(); c.ellipse(0, 0, 42, 22, 0, 0, 7); c.stroke(); dot(c, -24, 0, 11);
      var a = t * .9 + .5 * sin(t * .9); dot(c, cos(a + P) * 42, sin(a + P) * 22, 7.5); c.restore();
    },
    function (c, t) {  // earth: the trace runs, a quake passes through
      var pts = []; for (var x = 4; x <= 96; x += 2) { var d = ((x / 92 + t * .22) % 1.6) - .8; pts.push([x, 50 + sin(x * .9 + t * 6) * 38 * Math.exp(-d * d * 22) + sin(x * .5 + t * 3) * 2]); }
      line(c, pts, 6);
    },
    function (c, t) {  // information: the cube of codewords turns
      var a = t * .5, q = []; for (var i = 0; i < 8; i++) { var x = i & 1 ? 1 : -1, y = i & 2 ? 1 : -1, z = i & 4 ? 1 : -1, X = x * cos(a) - z * sin(a), Z = x * sin(a) + z * cos(a); q.push([50 + X * 25, 50 + y * 24 + Z * 10]); }
      for (i = 0; i < 8; i++) [1, 2, 4].forEach(function (b) { if (!(i & b)) line(c, [q[i], q[i | b]], 4.5); }); dot(c, q[0][0], q[0][1], 8); dot(c, q[7][0], q[7][1], 8);
    },
    function (c, t) {  // ai: a small network, a signal crossing it
      var L = [[14, 24], [14, 76]], M = [[50, 14], [50, 50], [50, 86]], R = [[86, 34], [86, 66]], k = (t * .7) % 2;
      L.forEach(function (a) { M.forEach(function (b) { line(c, [a, b], 2.6); }); }); M.forEach(function (a) { R.forEach(function (b) { line(c, [a, b], 2.6); }); });
      L.concat(M, R).forEach(function (p) { var d = Math.abs((p[0] - 14) / 72 * 1.6 - k + .1); dot(c, p[0], p[1], 8 + 5 * Math.exp(-d * d * 14)); });
    }
  ];

  function layer() { var c = document.createElement('canvas'); return { c: c, x: c.getContext('2d') }; }
  var glyphs = layer(), shade = layer(), rules = [layer(), layer(), layer()], work = layer(), W = 0, H = 0, dpr = 1, g, pitch;
  function setup() {
    if (getComputedStyle(canvas).display !== 'block') return false;  // no stylesheet yet: sizing the canvas now would stretch it
    dpr = Math.min(window.devicePixelRatio || 1, 2); W = Math.round(canvas.clientWidth * dpr); H = Math.round(canvas.clientHeight * dpr);
    if (!W || !H) return false;
    canvas.width = W; canvas.height = H; [glyphs, shade, work].concat(rules).forEach(function (l) { l.c.width = W; l.c.height = H; });
    var n = GLYPHS.length, rows = W < H * 2 ? 3 : W < H * 4 ? 2 : 1, per = n / rows;
    g = { per: per, rowH: H / rows, cell: Math.min(H / rows * .74, W / per * .74) };
    pitch = Math.max(3 * dpr, Math.min(5 * dpr, g.cell / 24));
    var ink = getComputedStyle(band).color;
    [dpr * .75, pitch * .34, pitch * .66].forEach(function (t, i) { var x = rules[i].x; x.fillStyle = ink; for (var y = 0; y < H; y += pitch) x.fillRect(0, y + (pitch - t) / 2, W, t); });
    return true;
  }
  function cut(rule, mask) {  // the rules, kept only where the mask is drawn
    var x = work.x; x.globalCompositeOperation = 'copy'; x.drawImage(mask.c, 0, 0); x.globalCompositeOperation = 'source-in'; x.drawImage(rule.c, 0, 0); ctx.drawImage(work.c, 0, 0);
  }
  function draw(t) {
    var c = glyphs.x, gap = W / g.per, s = Math.max(1.5 * dpr, g.cell * .022);
    c.clearRect(0, 0, W, H); c.fillStyle = c.strokeStyle = '#fff'; c.lineCap = c.lineJoin = 'round';
    GLYPHS.forEach(function (paint, i) {
      c.save(); c.translate((i % g.per + .5) * gap - g.cell / 2, Math.floor(i / g.per) * g.rowH + (g.rowH - g.cell) / 2); c.scale(g.cell / 100, g.cell / 100); paint(c, t + i * 1.7); c.restore();
    });
    // the shadow side: glyph pixels whose neighbour up and left is inside the glyph fall away, the far edge stays
    var x = shade.x; x.globalCompositeOperation = 'copy'; x.drawImage(glyphs.c, 0, 0); x.globalCompositeOperation = 'destination-out'; x.drawImage(glyphs.c, -s, -s);
    ctx.clearRect(0, 0, W, H); ctx.globalAlpha = .22; ctx.drawImage(rules[0].c, 0, 0); ctx.globalAlpha = 1;
    cut(rules[1], glyphs); cut(rules[2], shade);
  }
  var still = matchMedia('(prefers-reduced-motion: reduce)').matches, on = false, raf = 0, last = 0;
  function loop(now) { raf = 0; if (!on) return; if (now - last > 30) { last = now; draw(now / 1000); } if (!still) raf = requestAnimationFrame(loop); }
  function wake() { if (on && !raf) raf = requestAnimationFrame(loop); }
  function reset() { if (setup()) { draw(still ? 1 : performance.now() / 1000); wake(); } }
  reset();
  new IntersectionObserver(function (e) { on = e[0].isIntersecting; wake(); }).observe(canvas);
  // Safari can run this before the stylesheet lands: redraw whenever the band's real size changes, and once all is loaded.
  new ResizeObserver(function () { if (Math.round(canvas.clientWidth * dpr) !== W || Math.round(canvas.clientHeight * dpr) !== H) reset(); }).observe(canvas);
  addEventListener('load', reset);
  matchMedia('(prefers-color-scheme: dark)').addEventListener('change', reset);
})();
