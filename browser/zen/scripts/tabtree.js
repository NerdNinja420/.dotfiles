// Neo-tree style keyboard control of the tab sidebar, loaded into each browser
// window by ../autoconfig/zen.cfg. Ctrl+e enters and leaves; ACTIONS has the keys.
(() => {
  const CURSOR = "tabtree-cursor";
  const strip = gBrowser.tabContainer;

  windowUtils.loadSheetUsingURIString(
    "data:text/css," + encodeURIComponent(`
      .tabbrowser-tab[${CURSOR}] > .tab-stack > .tab-background,
      .tab-group-label-container[${CURSOR}] {
        outline: 2px solid var(--ctp-lavender, AccentColor) !important;
        outline-offset: -2px;
      }
      .tab-group-label-container[${CURSOR}] {
        border-radius: var(--border-radius-medium);
      }
    `),
    windowUtils.AUTHOR_SHEET
  );

  // Holding focus here is what keeps the mode's keys out of the page: a remote
  // browser that has focus gets them whatever a chrome listener does.
  const sink = gNavToolbox;
  sink.setAttribute("tabindex", "-1");

  let active = false;
  let cursor = null;
  let revealedSidebar = false;
  // A workspace switch focuses the page; that must not end the mode.
  let switching = false;
  const cursorByWorkspace = new Map();

  const isLabel = item => item.classList.contains("tab-group-label");
  const folderOf = item => item.closest("zen-folder");
  const marked = item => (isLabel(item) ? item.parentElement : item);

  const visibleItems = () =>
    strip.ariaFocusableItems
      .map(item => item.labelElement ?? item)
      .filter(item => !item.hasAttribute("zen-empty-tab"));

  const setCursor = item => {
    if (cursor) {
      marked(cursor).removeAttribute(CURSOR);
    }
    cursor = item;
    if (cursor) {
      marked(cursor).setAttribute(CURSOR, "true");
      marked(cursor).scrollIntoView({ block: "nearest" });
    }
  };

  const defaultCursor = items =>
    items.includes(gBrowser.selectedTab) ? gBrowser.selectedTab : items[0];

  const enter = () => {
    const items = visibleItems();
    if (!items.length) {
      return;
    }
    active = true;
    if (gZenCompactModeManager.preference &&
        !gZenCompactModeManager.sidebar.hasAttribute("zen-user-show")) {
      gZenCompactModeManager.toggleSidebar();
      revealedSidebar = true;
    }
    sink.focus();
    setCursor(defaultCursor(items));
  };

  const leave = ({ focusPage = true } = {}) => {
    active = false;
    setCursor(null);
    if (revealedSidebar) {
      gZenCompactModeManager.toggleSidebar();
      revealedSidebar = false;
    }
    if (focusPage) {
      gBrowser.selectedBrowser.focus();
    }
  };

  const moveBy = delta => {
    const items = visibleItems();
    const index = items.indexOf(cursor) + delta;
    setCursor(items[Math.min(Math.max(index, 0), items.length - 1)]);
  };

  const open = () => {
    if (!cursor) {
      return;
    }
    if (isLabel(cursor)) {
      const folder = folderOf(cursor);
      folder.collapsed = !folder.collapsed;
      return;
    }
    const tab = cursor;
    leave({ focusPage: false });
    gBrowser.selectedTab = tab;
    gBrowser.selectedBrowser.focus();
  };

  const switchWorkspace = async delta => {
    if (switching) {
      return;
    }
    switching = true;
    cursorByWorkspace.set(gZenWorkspaces.activeWorkspace, cursor);
    const place = () => {
      if (active) {
        const items = visibleItems();
        const left = cursorByWorkspace.get(gZenWorkspaces.activeWorkspace);
        setCursor(items.includes(left) ? left : defaultCursor(items));
      }
    };
    // The promise resolves only after the slide animation, but the new items are
    // there within a frame. The selected tab can land just after them.
    strip.addEventListener("TabSelect", place, { once: true });
    const finished = gZenWorkspaces.changeWorkspaceShortcut(delta);
    requestAnimationFrame(place);
    try {
      await finished;
    } finally {
      strip.removeEventListener("TabSelect", place);
      switching = false;
    }
    if (active) {
      sink.focus();
    }
  };

  const ACTIONS = {
    j: () => moveBy(1),
    k: () => moveBy(-1),
    h: () => switchWorkspace(-1),
    l: () => switchWorkspace(1),
    Enter: open,
    q: leave,
    Escape: leave,
  };

  const swallow = event => {
    event.preventDefault();
    event.stopPropagation();
  };

  sink.addEventListener("blur", () => {
    if (active && !switching) {
      leave({ focusPage: false });
    }
  });

  window.addEventListener("keydown", event => {
    if (event.code === "KeyE" && event.ctrlKey && !event.altKey &&
        !event.shiftKey && !event.metaKey) {
      swallow(event);
      if (active) {
        leave();
      } else {
        enter();
      }
      return;
    }
    if (!active || event.ctrlKey || event.altKey || event.metaKey) {
      return;
    }
    swallow(event);
    const items = visibleItems();
    if (!items.includes(cursor)) {
      setCursor(defaultCursor(items));
    }
    ACTIONS[event.key]?.();
  }, true);
})();
