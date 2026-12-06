// Tab in the urlbar accepts the inline completion, as Right and End do. With no
// completion showing, it moves through the results row by row, as Down does, or
// opens Zen's commands mode on an empty bar. UrlbarChildController hardcodes Tab,
// so no pref can do this. Loaded into each browser window by ../autoconfig/zen.cfg.
(() => {
  const bar = gURLBar;
  if (!bar) {
    return;
  }
  const hasCompletion = () => {
    const input = bar.inputField;
    const completion = bar._autofillPlaceholder;
    return completion && input.selectionStart !== input.selectionEnd &&
      input.selectionEnd === completion.value.length;
  };
  // Wrapped rather than listened for: a Tab pressed before the results arrive
  // is held back and replayed straight into this method, past any listener.
  const { controller } = bar;
  const handleKeyNavigation = controller.handleKeyNavigation.bind(controller);
  controller.handleKeyNavigation = (event, executeAction = true) => {
    if (event.key !== "Tab" || event.shiftKey || event.ctrlKey ||
        event.altKey || event.metaKey || !hasCompletion()) {
      return handleKeyNavigation(event, executeAction);
    }
    event.preventDefault();
    if (executeAction) {
      const end = bar.inputField.selectionEnd;
      bar.inputField.setSelectionRange(end, end);
    }
    return undefined;
  };
  // The flag is what makes selectBy stop on each row's three-dots button.
  const { view } = bar;
  const selectBy = view.selectBy.bind(view);
  view.selectBy = (amount, options) =>
    selectBy(amount, { ...options, userPressedTab: false });
})();
