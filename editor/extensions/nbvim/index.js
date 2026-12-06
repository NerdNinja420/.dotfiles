// Focus levels in a notebook, walked with <Esc>/<Enter>:
//   editor (neovim) -> cell container (j/k step code, output, next code, ...) -> scroll mode (j/k scroll)
// VS Code never lets the cell list drop its focused cell, so scroll mode is a flag here rather
// than a real focus state; the stale cell keeps its highlight until <Enter> picks a visible one.
import * as vscode from "vscode";

import * as iw from "../iw/index.js";

const SCROLL_STEPS = 6; // list.scrollDown/Up calls per j/k in scroll mode, 10px each
let scrollMode = false;

// Where j/k are: a cell, and its code or its output. j/k never move focus into an output: outputs
// live in a webview that confirms focus by message, late, and VS Code then moves focus back to
// whichever output the message names, after j/k have moved on. So focus stays on the cell list
// and the output part exists only here, shown by a hidden status bar item (id
// nerdninja420.neovim-codium.position) whose aria-label is "<cell> <code|output>", plus " scroll" in scroll
// mode; window/nbvim-bars.js puts the side bar there, colored by focus level. Cell and part travel together: the selection and the status bar reach the window
// separately, so VS Code's focused row combined with a part would be wrong for a frame on every
// move between cells.
let pos = { uri: "", index: 0, part: "code" };
let positionMark;
// What the extension API cannot do (scroll by pixels, read whether a cell is folded) window/nbvim-act.js does
// in the window, asked through another hidden status bar item (id nerdninja420.neovim-codium.request)
// whose aria-label is "<seq> <verb> <args...>"; seq makes a repeated request a new label.
let requestMark;
let requestSeq = 0;
// Selections go() made, whose change events are still on their way; on quick keypresses they
// arrive after pos has moved on, and must not reset it.
let pending = [];
// When go() last moved focus. notebookOutputFocused trails focus by a webview message, so right
// after a move it may still describe the output go() just left.
let lastMove = 0;
const SETTLE_MS = 300;

const run = (id, ...args) => vscode.commands.executeCommand(id, ...args);

async function scrollBy(id) {
  for (let i = 0; i < SCROLL_STEPS; i++) await run(id);
}

function showPos() {
  if (!pos.uri) return positionMark.hide();
  positionMark.accessibilityInformation = { label: `${pos.index} ${pos.part}${scrollMode ? " scroll" : ""}` };
  positionMark.show();
}

function setPos(uri, index, part) {
  pos = { uri, index, part };
  showPos();
}

function setScrollMode(on) {
  scrollMode = on;
  showPos();
}

function request(...words) {
  requestMark.accessibilityInformation = { label: [++requestSeq, ...words].join(" ") };
  requestMark.show();
}

// A position the user moved away from (click, <Enter> into the editor, another notebook) restarts
// at the code of the selected cell. focus is 'output' when the keybinding passes
// notebookOutputFocused: the mouse put focus in an output (a graph, say), and that is where j/k
// and za continue from.
function current(ed, focus) {
  const uri = ed.notebook.uri.toString();
  if (focus === "output" && Date.now() - lastMove > SETTLE_MS) setPos(uri, ed.selection.start, "output");
  else if (pos.uri !== uri) setPos(uri, ed.selection.start, "code");
  return pos;
}

const hasOutputs = (ed, i) => i >= 0 && i < ed.notebook.cellCount && ed.notebook.cellAt(i).outputs.length > 0;
// Under the Interactive Window kernel a notebook shows no outputs (css/50-notebook.css), so j/k skip them.
const stopsAtOutput = (ed, i) => hasOutputs(ed, i) && !iw.runsHere(ed.notebook);
const isVisible = (ed, i) => ed.visibleRanges.some((r) => i >= r.start && i < r.end);

// An output's top goes to the top of the screen unless it is on screen already; window/nbvim-act.js scrolls
// there, measuring in the window. The cell's row must be in the DOM for that, so a cell off screen
// is revealed first.
function revealOutput(ed, index) {
  if (!isVisible(ed, index))
    ed.revealRange(new vscode.NotebookRange(index, index + 1), vscode.NotebookEditorRevealType.AtTop);
  request("show", index, "output");
}

// Whether a part is folded is known only in the window, so window/nbvim-act.js clicks its side bar, which
// toggles it. j/k stay where they are.
async function fold(ed, index, part) {
  if (ed.selection.start !== index) await go(ed, index, pos.part);
  request("fold", index, part);
}

// zA: every cell's code, and the outputs of the cells that have any. A folded output keeps a 28px row
// even when it is empty, as every output is under the Interactive Window kernel, so empty ones are unfolded
// instead.
async function foldEverything(ed) {
  await run("notebook.cell.collapseAllCellInputs");
  const sets = { "notebook.cell.collapseCellOutput": [], "notebook.cell.expandCellOutput": [] };
  for (let i = 0; i < ed.notebook.cellCount; i++)
    sets[hasOutputs(ed, i) ? "notebook.cell.collapseCellOutput" : "notebook.cell.expandCellOutput"].push(
      new vscode.NotebookRange(i, i + 1),
    );
  for (const [command, ranges] of Object.entries(sets)) await onCells(ed, command, ranges);
}

// The output commands act on the selected cells, so the selection goes over the ranges and comes back, and
// with it j/k.
async function onCells(ed, command, ranges) {
  if (!ranges.length) return;
  const [selections, { uri, index, part }] = [ed.selections, pos];
  ed.selections = ranges;
  await run(command);
  ed.selections = selections;
  setPos(uri, index, part);
}

// A folded output is still a stop, so za can unfold it.
async function go(ed, index, part) {
  if (index < 0 || index >= ed.notebook.cellCount) return;
  setPos(ed.notebook.uri.toString(), index, part);
  const range = new vscode.NotebookRange(index, index + 1);
  if (ed.selection.start !== index) pending.push(index);
  ed.selection = range;
  // takes focus back to the cell list from an output the mouse clicked into
  await run("notebook.cell.quitEdit");
  lastMove = Date.now();
  if (part === "output") return revealOutput(ed, index);
  ed.revealRange(range, vscode.NotebookEditorRevealType.InCenterIfOutsideViewport);
}

export function activate(ctx) {
  const reg = (id, fn) => ctx.subscriptions.push(vscode.commands.registerCommand(id, fn));
  const editor = () => vscode.window.activeNotebookEditor;
  // j/k/za run one at a time: each awaits VS Code several times, and two interleaved would each
  // move focus on their own. za after j acts on where j went, however fast they are typed.
  let queue = Promise.resolve();
  const serial =
    (fn) =>
    (...args) =>
      (queue = queue.then(() => fn(...args)).catch(console.error));

  positionMark = vscode.window.createStatusBarItem("position", vscode.StatusBarAlignment.Left, -1000);
  positionMark.text = "nbvim";
  requestMark = vscode.window.createStatusBarItem("request", vscode.StatusBarAlignment.Left, -1001);
  requestMark.text = "nbvim";
  ctx.subscriptions.push(positionMark, requestMark);

  // With foldOnOpen, a notebook opens folded as zA leaves it. Only the first time it shows: going back to
  // a notebook still open keeps what was unfolded in it.
  const folded = new Set();
  const foldOnOpen = serial(async (ed) => {
    const uri = ed.notebook.uri.toString();
    if (folded.has(uri) || !vscode.workspace.getConfiguration("neovim-codium.nbvim").get("foldOnOpen"))
      return;
    folded.add(uri);
    await foldEverything(ed);
  });
  ctx.subscriptions.push(
    vscode.workspace.onDidCloseNotebookDocument((doc) => folded.delete(doc.uri.toString())),
  );

  const opened = editor();
  if (opened) {
    setPos(opened.notebook.uri.toString(), opened.selection.start, "code");
    foldOnOpen(opened);
  }

  // from: 'editor' (a cell editor has focus), 'output' (an output has) or 'container' (the cell
  // list has focus)
  reg("nbvim.escape", async (from) => {
    if (from === "output") {
      // back to the cell list, on that output
      const ed = editor();
      if (ed) setPos(ed.notebook.uri.toString(), ed.selection.start, "output");
      lastMove = Date.now();
      await run("notebook.cell.quitEdit");
    } else if (from === "editor") {
      setScrollMode(false);
      const ed = editor();
      if (ed) setPos(ed.notebook.uri.toString(), ed.selection.start, "code");
      await run("notebook.cell.quitEdit");
    } else {
      setScrollMode(true);
    }
  });

  // focus as for nbvim.down
  reg(
    "nbvim.enter",
    serial(async (focus) => {
      const ed = editor();
      if (!scrollMode) {
        if (!ed) return run("notebook.cell.edit");
        // <Enter> goes into an output as into code: focus moves into it, as a click would, and
        // <Esc> brings it back. A folded one unfolds first; whether it is folded only the window
        // knows, and unfolding an unfolded one changes nothing.
        const { index, part } = current(ed, focus);
        if (part === "output") {
          if (ed.selection.start !== index) await go(ed, index, "output");
          await run("notebook.cell.expandCellOutput");
          await run("notebook.cell.focusInOutput");
          // focusing scrolls the cell's code into view, which can push the output off screen
          return revealOutput(ed, index);
        }
        setPos(ed.notebook.uri.toString(), ed.selection.start, "code");
        return run("notebook.cell.edit");
      }
      if (!ed) return;
      // The API exposes visible cell indices but no pixel geometry, so "the cell at the
      // middle of the screen" is approximated by the median visible index.
      const visible = ed.visibleRanges[0];
      if (visible) {
        const mid = visible.start + Math.floor((visible.end - visible.start) / 2);
        ed.selection = new vscode.NotebookRange(mid, mid + 1);
      }
      setScrollMode(false);
    }),
  );

  reg(
    "nbvim.down",
    serial(async (focus) => {
      if (scrollMode) return scrollBy("list.scrollDown");
      const ed = editor();
      if (!ed) return;
      const { index, part } = current(ed, focus);
      if (part === "code" && stopsAtOutput(ed, index)) return go(ed, index, "output");
      return go(ed, index + 1, "code");
    }),
  );

  reg(
    "nbvim.up",
    serial(async (focus) => {
      if (scrollMode) return scrollBy("list.scrollUp");
      const ed = editor();
      if (!ed) return;
      const { index, part } = current(ed, focus);
      if (part === "output") return go(ed, index, "code");
      return go(ed, index - 1, stopsAtOutput(ed, index - 1) ? "output" : "code");
    }),
  );

  // za: fold or unfold the code or output j/k are on. From a cell editor ('editor'), its code: the
  // editor would be hidden, so focus goes back to the cell list on it first, as <Esc> does.
  reg(
    "nbvim.fold",
    serial(async (focus) => {
      const ed = editor();
      if (!ed) return;
      if (focus === "editor") {
        setPos(ed.notebook.uri.toString(), ed.selection.start, "code");
        lastMove = Date.now();
        await run("notebook.cell.quitEdit");
      }
      const { index, part } = current(ed, focus);
      await fold(ed, index, part);
    }),
  );

  // zA; from a cell editor ('editor'), whose code it hides, back on the cell list first, as za does
  reg(
    "nbvim.foldAll",
    serial(async (focus) => {
      const ed = editor();
      if (!ed) return;
      if (focus === "editor") {
        setPos(ed.notebook.uri.toString(), ed.selection.start, "code");
        lastMove = Date.now();
        await run("notebook.cell.quitEdit");
      }
      await foldEverything(ed);
    }),
  );

  // \ on the cell list: the code or output j/k are on to the top, window/nbvim-act.js measuring the rows; a
  // cell off screen is revealed first, as its row must be in the DOM for that
  reg(
    "nbvim.topCell",
    serial(async (focus) => {
      const ed = editor();
      if (!ed) return;
      const { index, part } = current(ed, focus);
      if (ed.selection.start !== index) await go(ed, index, part);
      if (!isVisible(ed, index))
        ed.revealRange(new vscode.NotebookRange(index, index + 1), vscode.NotebookEditorRevealType.AtTop);
      request("cell", index, part);
    }),
  );

  // \ in a cell editor (nvim sends it; see docs/nbvim.md): the cell editor never scrolls inside a
  // notebook, so window/nbvim-act.js scrolls the notebook to put the cursor's line (0-based) <scrolloff>
  // lines below the top.
  reg("nbvim.top", (line, scrolloff) => request("top", line + 1, scrolloff));

  // Cell toolbar buttons (package.json menus) pass the cell they sit on, which the mouse can reach
  // without selecting it; the built-in commands act on the selected cell, so select it first.
  const onCell = (id) => async (cell) => {
    const ed = editor();
    if (ed && cell) ed.selection = new vscode.NotebookRange(cell.index, cell.index + 1);
    await run(id);
  };
  reg("nbvim.runCell", (cell) =>
    run("notebook.cell.execute", {
      ranges: [{ start: cell.index, end: cell.index + 1 }],
      document: cell.notebook.uri,
    }),
  );
  reg("nbvim.foldCode", onCell("notebook.cell.collapseCellInput"));
  // expandCellInput, unlike the others, does not fall back to the selection: given no cell range it
  // finds no cells
  reg("nbvim.unfoldCode", async (cell) => {
    const ed = editor();
    if (ed && cell)
      await run("notebook.cell.expandCellInput", { start: cell.index, end: cell.index + 1 }, ed.notebook.uri);
  });
  reg("nbvim.clearOutputs", onCell("notebook.cell.clearOutputs"));

  // Any selection change (click, arrows, our own <Enter>) means a cell is focused again. One that
  // j/k did not make lands on that cell's code. Only the active editor's count: iw adds and runs cells
  // in the Interactive Window beside it, which moves the window's selection. A click into another
  // editor makes it active, which sets the position too.
  ctx.subscriptions.push(
    vscode.window.onDidChangeNotebookEditorSelection((e) => {
      if (e.notebookEditor !== editor()) return;
      setScrollMode(false);
      const uri = e.notebookEditor.notebook.uri.toString();
      // An empty range is no selection, which VS Code reports while the selected cell's row is
      // scrolled out of the DOM (as za's fold can do); j/k stay where they were.
      if (e.selections.every((r) => r.isEmpty)) return;
      const index = e.selections[0]?.start;
      const mine = pending.indexOf(index);
      if (mine !== -1) {
        pending = pending.slice(mine + 1);
        return;
      }
      pending = [];
      if (index !== undefined && (pos.uri !== uri || pos.index !== index)) setPos(uri, index, "code");
    }),
    // Another notebook starts at its selected cell's code; leaving notebooks hides the mark, which
    // window/nbvim-bars.js would otherwise apply to the next notebook opened.
    vscode.window.onDidChangeActiveNotebookEditor((ed) => {
      if (!ed) return setPos("", 0, "code");
      setPos(ed.notebook.uri.toString(), ed.selection.start, "code");
      foldOnOpen(ed);
    }),
    // An output cleared while folded would keep its 28px row, so it is unfolded, as zA would. Only the
    // active editor's: the output commands act on it.
    vscode.workspace.onDidChangeNotebookDocument(
      serial(async (e) => {
        const ed = editor();
        if (ed?.notebook !== e.notebook) return;
        const emptied = e.cellChanges
          .filter((c) => c.outputs?.length === 0 && c.cell.kind === vscode.NotebookCellKind.Code)
          .map((c) => new vscode.NotebookRange(c.cell.index, c.cell.index + 1));
        await onCells(ed, "notebook.cell.expandCellOutput", emptied);
      }),
    ),
  );
}
