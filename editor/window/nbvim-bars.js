// Injected by custom-ui-style.external.imports: puts the class nbvim-code or nbvim-output on the
// notebook cell row that nbvim's j/k are on, for the side bar rules in css/50-notebook.css. nbvim
// (src/nbvim/index.js) names the spot in its hidden status bar item's aria-label, "<cell> <code|output>",
// with " scroll" added in scroll mode.
(() => {
  const MARK = '[id="nerdninja420.neovim-codium.position"]';

  // nbvim never focuses an output, the mouse does: then the output webview holds focus, and that
  // output wins over the mark until focus leaves. VS Code marks it .cell-output-focus once an element
  // inside it takes focus, which a graph that lets the pointer through to its iframe never does; the
  // output under the pointer (.cell-output-hover) when focus came in is the clicked one.
  const rowOf = (el) => el?.closest(".monaco-list-row") ?? null;
  let entered = null;
  const inOutputs = (el) => el?.tagName === "IFRAME" && el.closest(".notebookOverlay");
  window.addEventListener(
    "focusin",
    (e) => {
      const overlay = inOutputs(e.target);
      entered = overlay ? rowOf(overlay.querySelector(".cell-output-hover")) : null;
    },
    true,
  );
  const clickedOutput = () => {
    const active = document.activeElement;
    const overlay = inOutputs(active);
    if (!overlay) return null;
    return (
      rowOf(overlay.querySelector(".cell-inner-container.cell-output-focus")) ??
      (entered?.isConnected ? entered : null) ??
      overlay.querySelector(".monaco-list-row.focused")
    );
  };

  const paint = () => {
    // The side bar is lit while the notebook has focus. CSS :focus-within cannot say so for a
    // clicked output: an iframe holding focus does not count for the elements around it.
    // data-nbvim-level colors it by the focus level: editor (a cell editor), output (a clicked
    // output), cells (j/k stepping) or scroll.
    const active = document.activeElement;
    const label = document.querySelector(MARK)?.getAttribute("aria-label") ?? "";
    let [index, part, mode] = label.split(" ");
    const clicked = clickedOutput();
    if (clicked) [index, part] = [clicked.dataset.index, "output"];
    const level =
      mode === "scroll"
        ? "scroll"
        : active?.closest(".cell-editor-container")
          ? "editor"
          : clicked
            ? "output"
            : "cells";
    for (const overlay of document.querySelectorAll(".notebookOverlay")) {
      overlay.classList.toggle("nbvim-focus", overlay.contains(active));
      if (overlay.dataset.nbvimLevel !== level) overlay.dataset.nbvimLevel = level;
    }
    // data-index is the row's place in the list, which is the cell index unless cells are folded
    // away under a markdown heading
    for (const row of document.querySelectorAll(".notebookOverlay .monaco-list-row")) {
      const here = Boolean(part) && row.dataset.index === index;
      row.classList.toggle("nbvim-code", here && part === "code");
      row.classList.toggle("nbvim-output", here && part === "output");
    }
  };

  let queued = false;
  const update = () => {
    if (queued) return;
    queued = true;
    requestAnimationFrame(() => {
      queued = false;
      paint();
    });
  };

  const wait = setInterval(() => {
    const bar = document.querySelector(".part.statusbar");
    const editor = document.querySelector(".part.editor");
    if (!bar || !editor) return;
    clearInterval(wait);
    // the mark's label changes and comes and goes; rows are recycled while scrolling, and
    // notebooks open and close
    new MutationObserver(update).observe(bar, {
      subtree: true,
      childList: true,
      attributes: true,
      attributeFilter: ["aria-label"],
    });
    new MutationObserver(update).observe(editor, {
      subtree: true,
      childList: true,
      attributes: true,
      attributeFilter: ["data-index", "class"],
    });
    window.addEventListener("focusin", update, true);
    window.addEventListener("focusout", update, true);
    update();
  }, 100);
})();
