/* Dialogs: focus return and scroll release. Shared NEON-suite block: keep it
   identical in every app.
   Focus. Shiny opens a dialog from the server, so Bootstrap never learns which
   control opened it, and keyboard focus falls to <body> when the dialog closes.
   This remembers the control that had focus when a dialog opened and gives
   focus back to it on close. If a second dialog replaces the first, the first
   dialog's opener is kept until no dialog is left.
   Scroll. When a dialog is replaced while it is open, Bootstrap records the
   page's locked state as the state to restore, and the page stops scrolling
   for good once the last dialog closes. So the page's own scroll styles are
   noted before the first dialog opens and put back after the last one closes.
   Only Bootstrap dialogs count: jQuery also runs these handlers for the bare
   "show" and "hidden" events Shiny fires on a conditional panel, so an event
   whose target is not a .modal element is ignored. */
(function () {
  if (window.neonDialogFocus || !window.jQuery) return;
  window.neonDialogFocus = true;
  var opener = null, openerId = '', current = null, before = null;
  var PROPS = ['overflow', 'padding-right', 'margin-right'];
  function usable(el) {
    return !!el && el !== document.body && document.contains(el) && !el.disabled &&
      el.getClientRects().length > 0 && !el.closest('.modal');
  }
  function dialog(e) {
    return !!(e.target && e.target.classList && e.target.classList.contains('modal'));
  }
  function note() {
    var els = [document.body].concat(Array.prototype.slice.call(
      document.querySelectorAll('.fixed-top, .fixed-bottom, .is-fixed, .sticky-top')));
    return els.map(function (el) {
      return { el: el, was: PROPS.map(function (p) { return el.style.getPropertyValue(p); }) };
    });
  }
  function putBack(list) {
    list.forEach(function (r) {
      if (!document.contains(r.el)) return;
      PROPS.forEach(function (p, i) {
        if (r.was[i]) r.el.style.setProperty(p, r.was[i]); else r.el.style.removeProperty(p);
        r.el.removeAttribute('data-bs-' + p);
      });
    });
    document.body.classList.remove('modal-open');
  }
  window.jQuery(document).on('show.bs.modal', function (e) {
    if (!dialog(e)) return;
    var a = document.activeElement;
    if (usable(a)) { opener = a; openerId = a.id || ''; }
    if (!before) before = note();
    current = e.target;
  });
  window.jQuery(document).on('hidden.bs.modal', function (e) {
    if (!dialog(e)) return;
    if (e.target === current) {
      var other = document.querySelector('.modal.show');
      if (other) current = other;
      else { current = null; if (before) putBack(before); before = null; }
    }
    setTimeout(function () {
      if (document.querySelector('.modal.show')) return;
      var target = usable(opener) ? opener : (openerId ? document.getElementById(openerId) : null);
      opener = null; openerId = '';
      var a = document.activeElement;
      if (a && a !== document.body && document.contains(a)) return;
      if (usable(target)) target.focus();
    }, 0);
  });
})();
