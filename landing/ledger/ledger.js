// Filters the ledger by words, field and evidence. Without this script every row is still on the page.
(function () {
  var form = document.querySelector('.tools'), count = document.querySelector('.count'), rows = [].slice.call(document.querySelectorAll('.row'));
  var text = rows.map(function (r) { return r.textContent.toLowerCase(); });
  function run() {
    var words = form.q.value.toLowerCase().split(/\s+/).filter(Boolean), n = 0;
    rows.forEach(function (r, i) {
      var ok = (!form.lane.value || r.dataset.lane === form.lane.value) && (!form.kind.value || r.dataset.kind === form.kind.value) && words.every(function (w) { return text[i].indexOf(w) > -1; });
      r.hidden = !ok; n += ok;
    });
    count.textContent = n === rows.length ? 'Newest first' : n + (n === 1 ? ' result' : ' results');
  }
  form.addEventListener('input', run); form.addEventListener('submit', function (e) { e.preventDefault(); }); run();
})();

// "Explain it simply": a plain-English version of one result for a reader of any age, asked for only on a press.
(function () {
  var KEY = 'age', saved = 12;
  try { saved = +localStorage.getItem(KEY) || 12; } catch (e) {}
  function el(tag, cls, text) { var n = document.createElement(tag); if (cls) n.className = cls; if (text) n.textContent = text; return n; }
  function add(row) {
    var box = el('div', 'plain'), open = el('button', 'ask', 'Explain it simply'); open.type = 'button';
    box.appendChild(open); row.insertBefore(box, row.querySelector('dl'));
    open.addEventListener('click', function () {
      var label = el('label', 'age'), name = el('span', '', 'For age ' + saved), range = el('input'), out = el('p', 'said'), note = el('p', 'by', 'Written by AI. The claim below is the record.'), turn = 0;
      range.type = 'range'; range.min = 5; range.max = 80; range.value = saved; out.setAttribute('aria-live', 'polite');
      label.appendChild(name); label.appendChild(range); box.textContent = ''; box.appendChild(label); box.appendChild(out); box.appendChild(note); range.focus();
      function load() {
        var mine = ++turn; out.textContent = 'Writing it out'; note.hidden = true;
        fetch('/api/plain?id=' + encodeURIComponent(row.dataset.id) + '&age=' + range.value + '&len=' + row.dataset.len)
          .then(function (r) { return r.json(); })
          .then(function (d) { if (mine === turn) { out.textContent = d.text || d.error || 'That did not load.'; note.hidden = !d.text; } })
          .catch(function () { if (mine === turn) out.textContent = 'That did not load. Move the slider to try again.'; });
      }
      range.addEventListener('input', function () { name.textContent = 'For age ' + range.value; });
      range.addEventListener('change', function () { saved = +range.value; try { localStorage.setItem(KEY, saved); } catch (e) {} load(); });
      load();
    });
  }
  document.querySelectorAll('.row').forEach(function (row) {
    row.addEventListener('toggle', function () { if (row.open && !row.querySelector('.plain')) add(row); });
  });
})();
