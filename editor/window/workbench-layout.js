// Injected by custom-ui-style.external.imports: the sidebar (the explorer) and the panel (the
// terminal) open at VSCodium's default size every time, rather than at the size they had when they
// were closed, or when VSCodium last closed: 300px wide, and a third of the window high. VSCodium
// offers no way to set a part's size, so this drags the part's sash, as the mouse would.
(() => {
  const PARTS = [
    { selector: ".part.sidebar.left", edge: "right", size: () => 300 },
    {
      selector: ".part.panel.bottom",
      edge: "top",
      size: () => Math.round(document.querySelector(".monaco-workbench").clientHeight / 3),
    },
  ];

  // The part's view in the workbench grid, whose size is the one the grid keeps (the part itself
  // sits inside it with margins), and the sash on its edge.
  const resize = (part, { edge, size }) => {
    // a maximized panel (the editor hidden) has no sash to drag
    if (edge === "top" && document.querySelector(".part.editor")?.offsetHeight === 0) return;
    const view = part.closest(".split-view-view") ?? part;
    const box = view.getBoundingClientRect();
    const vertical = edge === "right";
    const at = vertical ? box.right : box.top;
    const sash = [
      ...document.querySelectorAll(
        `.monaco-workbench > .monaco-grid-view .monaco-sash.${vertical ? "vertical" : "horizontal"}`,
      ),
    ].find((s) => {
      const r = s.getBoundingClientRect();
      const middle = vertical ? r.left + r.width / 2 : r.top + r.height / 2;
      const along = vertical
        ? r.top < box.bottom && r.bottom > box.top
        : r.left < box.right && r.right > box.left;
      return along && Math.abs(middle - at) <= 4;
    });
    if (!sash) return;
    const r = sash.getBoundingClientRect();
    const x = r.left + r.width / 2;
    const y = r.top + r.height / 2;
    // the sidebar grows as its right edge moves right, the panel as its top moves up
    const delta = vertical ? size() - box.width : box.height - size();
    const mouse = (type, d) =>
      new MouseEvent(type, {
        clientX: vertical ? x + d : x,
        clientY: vertical ? y : y + d,
        button: 0,
        buttons: 1,
        bubbles: true,
        cancelable: true,
      });
    sash.dispatchEvent(mouse("mousedown", 0));
    window.dispatchEvent(mouse("mousemove", delta));
    window.dispatchEvent(mouse("mouseup", delta));
  };

  // A hidden part is 0 in size; it is resized each time it comes back. ResizeObserver calls back
  // after layout and before paint, and the sash lays the grid out at once, so the old size is never
  // painted.
  for (const spec of PARTS) {
    const wait = setInterval(() => {
      const part = document.querySelector(spec.selector);
      if (!part) return;
      clearInterval(wait);
      let shown = false;
      new ResizeObserver(() => {
        const now = part.offsetWidth > 0 && part.offsetHeight > 0;
        if (now && !shown) resize(part, spec);
        shown = now;
      }).observe(part);
    }, 250);
  }
})();
