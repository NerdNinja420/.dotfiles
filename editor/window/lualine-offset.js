// Injected by custom-ui-style.external.imports: CSS cannot read where the editor card ends,
// which the stylesheet needs to fit the status bar into it.
(() => {
  const root = document.documentElement;
  const set = (name, px) => root.style.setProperty(name, `${px}px`);

  // VSCodium gives each collapsed pane a fixed slot taller than its header. The .pane is moved,
  // not the .split-view-view the layout writes to, so the observer does not see its own writes.
  const stackPanes = (drop) => {
    for (const view of document.querySelectorAll(".part.sidebar .monaco-pane-view")) {
      const slots = [
        ...view.querySelectorAll(
          ":scope > .monaco-split-view2 > .monaco-scrollable-element > .split-view-container > .split-view-view",
        ),
      ];
      const panes = slots.map((slot) => slot.querySelector(":scope > .pane")).filter(Boolean);
      for (const pane of panes) pane.style.transform = "";
      const box = view.getBoundingClientRect();
      if (!box.height) continue;
      let i = panes.length;
      while (i > 1 && !panes[i - 1].classList.contains("expanded")) i--;
      let bottom = box.bottom + drop;
      for (const pane of panes.slice(i).reverse()) {
        const header = pane.querySelector(":scope > .pane-header").getBoundingClientRect();
        bottom -= header.height;
        pane.style.transform = `translateY(${bottom - header.top}px)`;
      }
    }
  };

  // The bar belongs to the editor, like a vim statusline to its window. data-lualine-card tells
  // the stylesheet where it went:
  //   editor  hangs under the editor card, in the status bar's own row
  //   inset   the panel is open below the editor and fills that row, so the bar sits inside the
  //           editor card's bottom edge
  //   panel   the maximized panel hides the editor; the bar hangs under the panel
  const placement = (editor) => {
    const panel = document.querySelector(".part.panel.bottom");
    if (!panel?.offsetParent || !panel.getBoundingClientRect().height)
      return { card: editor, mode: "editor" };
    if (!editor.getBoundingClientRect().height) return { card: panel, mode: "panel" };
    return { card: editor, mode: "inset" };
  };

  const apply = (editor, bar) => {
    const { card: part, mode } = placement(editor);
    root.dataset.lualineCard = mode;
    const card = part.getBoundingClientRect();
    // offsetTop is the bar's layout position, unaffected by the lift's own transform.
    const barTop = bar.offsetParent.getBoundingClientRect().top + bar.offsetTop;
    // inside the card, the bar keeps clear of its 1px border
    const border = mode === "inset" ? 1 : 0;
    const bottom = mode === "inset" ? card.bottom - border - bar.offsetHeight : card.bottom;
    set("--lualine-left", card.left + border);
    set("--lualine-right", root.clientWidth - card.right + border);
    set("--lualine-lift", Math.max(0, barTop - bottom));
    set("--lualine-height", bar.offsetHeight);
    stackPanes(bar.offsetHeight);
  };

  const wait = setInterval(() => {
    const editor = document.querySelector(".part.editor");
    const sidebar = document.querySelector(".part.sidebar");
    const bar = document.querySelector(".part.statusbar");
    if (!editor || !sidebar || !bar?.offsetParent) return;
    clearInterval(wait);
    let queued = false;
    const update = () => {
      if (queued) return;
      queued = true;
      requestAnimationFrame(() => {
        queued = false;
        apply(editor, bar);
      });
    };
    // Opening, closing or resizing the panel resizes the editor, so the editor's observer covers it.
    const resize = new ResizeObserver(update);
    for (const el of [editor, sidebar, bar]) resize.observe(el);
    const watch = () => {
      for (const slot of sidebar.querySelectorAll(".monaco-pane-view .split-view-view")) {
        layout.observe(slot, { attributes: true, attributeFilter: ["style"] });
        const pane = slot.querySelector(":scope > .pane");
        if (pane)
          layout.observe(pane, {
            attributes: true,
            attributeFilter: ["class"],
          });
      }
    };
    const layout = new MutationObserver(update);
    // Tree rows come and go while scrolling; only panes and views matter here.
    const structural = (node) =>
      node.nodeType === 1 && node.matches(".split-view-view, .pane, .monaco-pane-view, .composite");
    new MutationObserver((records) => {
      if (records.some((r) => [...r.addedNodes, ...r.removedNodes].some(structural))) {
        watch();
        update();
      }
    }).observe(sidebar, { childList: true, subtree: true });
    watch();
    update();
  }, 100);
})();
