// Footer: the Ergot mark as a thick solid, rocking slowly in one ink, every dot wholly ink or wholly paper (as Joshua Tree's
// footer does its Nimbus). Runs only while on screen, about 30 frames a second; one still picture under reduced motion.
(function () {
  var band = document.querySelector('.word-band'), canvas = band && band.querySelector('canvas');
  var gl = canvas && canvas.getContext('webgl', { antialias: false, alpha: true });
  if (!gl) return;
  var GRAIN = new Path2D('M0 0C4.65 0 6.2 -4.62 6.2 -8.82C6.2 -14.28 2.79 -18.48 0 -21C-2.79 -18.48 -6.2 -14.28 -6.2 -8.82C-6.2 -4.62 -4.65 0 0 0Z');
  var SPUR = new Path2D('M0 0C6.5 1 12.5 -2.6 17.4 -10.4C22 -17.8 25 -26.5 26 -37C19 -31 13.4 -24.6 9 -18C6 -13.4 3 -9 -.6 -5.2C-3 -2.6 -2.4 -.4 0 0Z');
  var mark = document.createElement('canvas'); mark.width = mark.height = 512;
  var c = mark.getContext('2d'); c.translate(256, 256); c.scale(8, 8); c.translate(-30, -31);
  [[28.4, 56.2, -42], [31.6, 56.2, 42], [30, 23.4, 0], [28.4, 38.8, -42]].forEach(function (g) { c.save(); c.translate(g[0], g[1]); c.rotate(g[2] * Math.PI / 180); c.fill(GRAIN); c.restore(); });
  c.save(); c.translate(31.2, 39.2); c.fill(SPUR); c.restore(); c.fillRect(28.5, 54, 3, 8);

  var FRAG = [
    'precision highp float;',
    'uniform vec2 res; uniform float time; uniform vec3 ink; uniform sampler2D img;',
    'float b2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }',
    'float b8(vec2 a) { return b2(0.25 * a) * 0.0625 + b2(0.5 * a) * 0.25 + b2(a); }',
    'float at(vec2 t) { return (t.x < 0.0 || t.x > 1.0 || t.y < 0.0 || t.y > 1.0) ? 0.0 : texture2D(img, t).a; }',
    'void main() {',
    '  vec2 id = floor(gl_FragCoord.xy), q = (id + 0.5 - res * 0.5) / (res.y * 0.86);',
    '  q.y -= sin(time * 0.8) * 0.012;',
    '  float a = sin(time * 0.6) * 0.85, co = cos(a), si = sin(a), th = b8(id) + 0.008, depth = -1.0;',
    // walk the slab front to back; the first slice the dot lands in is what it sees
    '  for (int i = 0; i < 32; i++) {',
    '    float z = 0.09 - float(i) * 0.18 / 31.0;',
    '    if (depth < 0.0 && at(vec2((q.x - z * si) / co, q.y) + 0.5) > 0.5) depth = float(i);',
    '  }',
    '  float on = 0.0;',
    '  if (depth == 0.0) on = step(mod(id.y + floor(time * 5.0), 3.0), 1.5) + step(th, 0.25);',          // the face: rolling lines
    '  else if (depth > 0.0) on = step(th, 0.28 + 0.3 * depth / 31.0);',                                 // the side: dithered
    '  else {',
    '    float d = length(q * vec2(1.25, 1.0));',
    '    float wave = pow(0.5 + 0.5 * cos((d * 2.3 - time * 0.36) * 6.2832), 5.0) * exp(-(d - 0.5) * 1.6) * 0.45 * smoothstep(0.45, 0.62, d);',
    '    vec2 uv = id / res; on = step(th, wave * smoothstep(0.0, 0.3, uv.x) * smoothstep(1.0, 0.7, uv.x) * smoothstep(0.0, 0.2, uv.y) * smoothstep(1.0, 0.8, uv.y));',
    '  }',
    '  gl_FragColor = vec4(ink, 1.0) * min(on, 1.0);',
    '}'].join('\n');
  var prog = gl.createProgram();
  [[gl.VERTEX_SHADER, 'attribute vec2 p; void main() { gl_Position = vec4(p, 0.0, 1.0); }'], [gl.FRAGMENT_SHADER, FRAG]].forEach(function (t) {
    var sh = gl.createShader(t[0]); gl.shaderSource(sh, t[1]); gl.compileShader(sh); gl.attachShader(prog, sh);
  });
  gl.linkProgram(prog);
  if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) return;
  gl.useProgram(prog);
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
  var loc = gl.getAttribLocation(prog, 'p'); gl.enableVertexAttribArray(loc); gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
  gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
  gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, true);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, mark);
  [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T].forEach(function (k) { gl.texParameteri(gl.TEXTURE_2D, k, gl.CLAMP_TO_EDGE); });
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
  var res = gl.getUniformLocation(prog, 'res'), time = gl.getUniformLocation(prog, 'time'), ink = gl.getUniformLocation(prog, 'ink');
  var still = matchMedia('(prefers-reduced-motion: reduce)').matches, on = false, raf = 0, last = 0;
  function draw(t) {
    var w = Math.ceil(band.clientWidth / 3), h = Math.ceil(band.clientHeight / 3);  // in dots
    if (!w || !h) return;
    if (canvas.width !== w || canvas.height !== h) { canvas.width = w; canvas.height = h; }
    gl.viewport(0, 0, w, h); gl.uniform2f(res, w, h); gl.uniform1f(time, t);
    gl.uniform3fv(ink, (getComputedStyle(band).color.match(/[\d.]+/g) || [0, 0, 0]).slice(0, 3).map(function (n) { return n / 255; }));
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  }
  function loop(now) { raf = 0; if (!on) return; if (now - last > 30) { last = now; draw(still ? 1 : now / 1000); } if (!still) raf = requestAnimationFrame(loop); }
  new IntersectionObserver(function (e) { on = e[0].isIntersecting; if (on && !raf) raf = requestAnimationFrame(loop); }).observe(canvas);
  addEventListener('resize', function () { draw(still ? 1 : last / 1000); });
})();
