/* Dialog focus return. Shared NEON-suite block: keep it identical in every app.
   Shiny opens a dialog from the server, so Bootstrap never learns which control
   opened it, and keyboard focus falls to <body> when the dialog closes. This
   remembers the control that had focus when a dialog opened and gives focus
   back to it on close. If a second dialog replaces the first, the first
   dialog's opener is kept until no dialog is left. */
(function () {
  if (window.neonDialogFocus || !window.jQuery) return;
  window.neonDialogFocus = true;
  var opener = null, openerId = '';
  function usable(el) {
    return !!el && el !== document.body && document.contains(el) && !el.disabled &&
      el.getClientRects().length > 0 && !el.closest('.modal');
  }
  window.jQuery(document).on('show.bs.modal', function () {
    var a = document.activeElement;
    if (usable(a)) { opener = a; openerId = a.id || ''; }
  });
  window.jQuery(document).on('hidden.bs.modal', function () {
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
