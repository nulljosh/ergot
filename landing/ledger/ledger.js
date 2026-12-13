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
