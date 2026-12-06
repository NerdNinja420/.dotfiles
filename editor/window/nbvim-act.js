// Injected by custom-ui-style.external.imports: does what nbvim (src/nbvim/index.js) asks for where the
// extension API falls short. nbvim names the request in a hidden status bar item's aria-label
// (id nerdninja420.neovim-codium.request), "<seq> <verb> <args...>":
//   top <line> <scrolloff>  scroll the notebook to put the focused cell editor's <line> (1-based)
//                           <scrolloff> lines below the top, as \ does in a text editor
//   fold <cell> <part>      fold or unfold the focused cell's code or output, by clicking that
//                           part's side bar; only the window knows whether it is folded
//   show <cell> output      scroll the cell's output to the top, unless it is on screen
//   cell <cell> <part>      scroll the cell's code (the cell, border and all) or output to the
//                           top, in one jump, as \ does between cells
(() => {
  const REQUEST = '[id="nerdninja420.neovim-codium.request"]';
  const DURATION = 120; // ms a scroll takes
  let handled = "";

  // Resolves once the next frame is painted. VS Code redraws what a scroll changed (the editor of a
  // cell taller than the screen, say) at the next animation frame: a scroll made inside one would
  // be painted a frame ahead of that redraw.
  const frame = () => new Promise((r) => requestAnimationFrame(() => setTimeout(r)));

  const notebookList = () => {
    for (const o of document.querySelectorAll(".notebookOverlay"))
      if (getComputedStyle(o).visibility === "visible") return o.querySelector(".monaco-list");
    return null;
  };

  const rowsOf = (list) => list.querySelector(".monaco-list-rows");
  const scrollTop = (list) => -parseFloat(rowsOf(list).style.top || "0");
  const atEnd = (list) => {
    const top = scrollTop(list);
    return top <= 0 || top >= parseFloat(rowsOf(list).style.height) - list.clientHeight - 0.5;
  };

  // A cell's row (data-index is its place in the list, the cell index unless cells are folded away
  // under a markdown heading) and the side bar beside its code or output, which spans that part.
  const rowAt = (list, cell) => list.querySelector(`.monaco-list-row[data-index="${cell}"]`);
  const sideBar = (row, part) =>
    row?.querySelectorAll(".cell-focus-indicator-left > .codeOutput-focus-indicator-container")[
      part === "output" ? 1 : 0
    ];
  const offset = (list, el) => el.getBoundingClientRect().top - list.getBoundingClientRect().top;

  // The cell list offers the DOM no way to scroll it, but follows wheel events. VS Code takes a
  // synthetic one's distance from Chromium's legacy wheelDelta rather than deltaY, so the deltaY
  // per pixel is learned from what each event moved.
  // It scrolls what it takes for a mouse wheel smoothly, later, and what it takes for a touchpad at
  // once. An event that also moves sideways (which the cell list cannot) counts as a touchpad, and
  // the first one outweighs a real mouse wheel used just before.
  let deltaPerPx = -2.4;
  const wheel = (target, deltaY) =>
    target.dispatchEvent(new WheelEvent("wheel", { deltaX: 1, deltaY, bubbles: true, cancelable: true }));
  const scrollBy = (list, px) => {
    if (Math.abs(px) < 0.5) return;
    const target = list.querySelector(":scope > .monaco-scrollable-element");
    wheel(target, 0);
    for (let i = 0; i < 4 && Math.abs(px) >= 0.5; i++) {
      const before = scrollTop(list);
      wheel(target, px * deltaPerPx);
      const moved = scrollTop(list) - before;
      if (Math.abs(moved) < 0.01) return;
      // at an end the list stops short, which says nothing about the ratio
      if (!atEnd(list) && Math.abs(moved / px) > 0.2 && Math.abs(moved / px) < 5) deltaPerPx *= px / moved;
      px -= moved;
    }
  };

  // Scrolls until remaining() (the pixels still to go, measured afresh every frame, since rows
  // grow and shrink as they render) is 0, easing out over DURATION. A newer glide stops this one.
  let glideId = 0;
  const glide = async (list, remaining) => {
    const id = ++glideId;
    const start = remaining();
    if (start === null || Math.abs(start) < 0.5) return;
    const t0 = performance.now();
    for (let done = false; !done; ) {
      const t = Math.min(1, (performance.now() - t0) / DURATION);
      done = t === 1;
      const left = remaining();
      if (left === null) return;
      scrollBy(list, left - start * (1 - t) ** 3);
      await frame();
      if (id !== glideId) return;
    }
    const left = remaining();
    if (left !== null) scrollBy(list, left);
  };

  const top = async (line, scrolloff) => {
    const list = notebookList();
    if (!list) return;
    // The cursor reaches the DOM a frame or two after neovim moved it. The line number beside it
    // is the absolute one also with relative numbers, which tells when it has arrived.
    let editor;
    let at = () => null;
    for (let i = 0; i < 30; i++) {
      editor = list.querySelector(".monaco-editor.focused");
      const num = editor?.querySelector(".line-numbers.active-line-number");
      if (num?.textContent.trim() === String(line)) {
        at = () => editor.querySelector(".line-numbers.active-line-number");
        break;
      }
      if (editor && !editor.querySelector(".line-numbers")) {
        at = () => editor.querySelector(".cursors-layer .cursor");
        break;
      }
      await frame();
    }
    if (!at()) return;
    // An editor taller than the screen is cut to the screen and follows the list a frame late, so
    // the cursor is measured once, at rest, and the scroll aims at a fixed spot in the list. That
    // spot moves only with the cell's row, when cells above it change height.
    await settle(list, 1);
    const el = at();
    const row = editor.closest(".monaco-list-row");
    const lines = editor.querySelector(".lines-content");
    if (!el || !row || !lines) return;
    // The cut editor's part of the cell is moved down by its style.top, and its text scrolled up by
    // as much; near the cell's end VS Code scrolls the text further than that, drawing the lines
    // up to a status bar's height above their place. The line's place is where the text would be
    // unmoved: the part's top less its style.top, plus the line's offset in the text.
    const part = editor.closest(".cell-editor-part");
    const rect = el.getBoundingClientRect();
    const origin = part
      ? part.getBoundingClientRect().top - (parseFloat(part.style.top) || 0)
      : lines.getBoundingClientRect().top;
    const y = origin + rect.top - lines.getBoundingClientRect().top - list.getBoundingClientRect().top;
    const rowTop = () => parseFloat(row.style.top) || 0;
    const target = scrollTop(list) + y - scrolloff * rect.height - rowTop();
    // one jump, as <C-d> makes; settle() resolved between frames, so VS Code redraws the editor
    // before the jump is painted
    glideId++;
    scrollBy(list, target + rowTop() - scrollTop(list));
  };

  const fold = async (cell, part) => {
    const list = notebookList();
    if (!list) return;
    // the selection nbvim just made reaches the DOM a frame later
    let row;
    for (let i = 0; i < 10; i++) {
      row = list.querySelector(".monaco-list-row.focused");
      if (row && +row.dataset.index === cell) break;
      await frame();
    }
    const bar = sideBar(row, part);
    if (!bar) return;
    glideId++;
    const rows = rowsOf(list);
    const height = () => parseFloat(rows.style.height);
    const box = bar.getBoundingClientRect();
    const top = box.top - list.getBoundingClientRect().top;
    const bottom = top + box.height;
    const scrolled = scrollTop(list);
    const before = height();
    // the code's top is its cell's, border and all
    const partTop = part === "code" ? parseFloat(row.style.top) : scrolled + top;
    // A part whose top is above the screen would, folded, leave nothing of it in sight, and what
    // follows it would jump up by all it lost. Instead what follows stays where it is, the folded
    // part just above it; when the part runs past the bottom of the screen, it goes to the top.
    // Rows above the screen leave the DOM, so the part is placed by the height the list lost. The
    // scroll is made as the list changes, before the next paint, so nothing moves in between.
    if (top < 0) {
      const watch = new MutationObserver(() => {
        const lost = before - height();
        if (!lost) return;
        watch.disconnect();
        const aim = bottom <= list.clientHeight ? Math.min(scrolled - lost, partTop) : partTop;
        scrollBy(list, aim - scrollTop(list));
      });
      watch.observe(rows, { attributes: true, attributeFilter: ["style"] });
      setTimeout(() => watch.disconnect(), 500);
    }
    // Not bubbling: the side bar's own listener toggles, while the cell list, given a click with no
    // position, would select the first cell.
    bar.dispatchEvent(new MouseEvent("click"));
  };

  // Selecting another cell makes VS Code scroll to it, a few frames later: wait until the list has
  // stopped moving, so that it does not undo a scroll started before.
  const settle = async (list, frames = 2) => {
    let last = scrollTop(list);
    for (let still = 0, i = 0; still < frames && i < 10; i++) {
      await frame();
      const now = scrollTop(list);
      still = now === last ? still + 1 : 0;
      last = now;
    }
  };

  const show = async (cell) => {
    const list = notebookList();
    if (!list) return;
    // a scroll asked for meanwhile (\ right after k, say) wins
    const id = glideId;
    await settle(list);
    if (id !== glideId) return;
    // nbvim may have just revealed the cell: its row is in the DOM a frame or two later
    let bar;
    for (let i = 0; i < 10 && !bar; i++) {
      bar = sideBar(rowAt(list, cell), "output");
      if (!bar) await frame();
    }
    if (!bar) return;
    // on screen: its top, and a third of the screen of it (or all of it, when shorter)
    const top = offset(list, bar);
    const seen = Math.min(bar.getBoundingClientRect().height, list.clientHeight / 3);
    if (top >= 0 && top + seen <= list.clientHeight) return;
    await glide(list, () => {
      const now = sideBar(rowAt(list, cell), "output");
      return now ? offset(list, now) : null;
    });
  };

  const cellTop = async (cell, part) => {
    const list = notebookList();
    if (!list) return;
    // stops a scroll still going (k's to an output, say), then waits out VS Code's own: nbvim may
    // have just selected or revealed the cell, which VS Code scrolls to a frame or two later
    const id = ++glideId;
    await settle(list, 1);
    let row, bar;
    for (let i = 0; i < 10 && !bar; i++) {
      row = rowAt(list, cell);
      bar = sideBar(row, part);
      if (!bar) await frame();
    }
    if (!bar || id !== glideId) return;
    scrollBy(list, part === "code" ? parseFloat(row.style.top) - scrollTop(list) : offset(list, bar));
  };

  const handle = () => {
    const label = document.querySelector(REQUEST)?.getAttribute("aria-label");
    if (!label || label === handled) return;
    handled = label;
    const [, verb, ...args] = label.split(" ");
    if (verb === "top") top(+args[0], +args[1]);
    else if (verb === "fold") fold(+args[0], args[1]);
    else if (verb === "show") show(+args[0]);
    else if (verb === "cell") cellTop(+args[0], args[1]);
  };

  const wait = setInterval(() => {
    const bar = document.querySelector(".part.statusbar");
    if (!bar) return;
    clearInterval(wait);
    handled = document.querySelector(REQUEST)?.getAttribute("aria-label") ?? "";
    new MutationObserver(handle).observe(bar, {
      subtree: true,
      childList: true,
      attributes: true,
      attributeFilter: ["aria-label"],
    });
  }, 100);
})();
