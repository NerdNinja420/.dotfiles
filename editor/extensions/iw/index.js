// A notebook kernel, "Interactive Window", that runs a notebook's cells in the Jupyter Interactive Window
// beside it, as "Run Cell" does from a "# %%" file, so the notebook keeps no outputs: git sees only code.
// Each notebook gets its own window, opened on its first run on the notebook's own kernel. See docs/iw.md.
import * as fs from "node:fs";
import * as os from "node:os";
import * as path from "node:path";

import * as vscode from "vscode";

const CONTROLLER = "interactive-window";
const JUPYTER = "ms-toolsai.jupyter";
const isWindow = (doc) => doc.notebookType === "interactive";
const run = (id, ...args) => vscode.commands.executeCommand(id, ...args);

// notebook uri -> its Interactive Window's notebook document
const windows = new Map();
// the notebooks this kernel runs
const selected = new WeakSet();

export const runsHere = (notebook) => selected.has(notebook);

function kernelSpec(name) {
  const data =
    process.env.JUPYTER_DATA_DIR ??
    path.join(process.env.XDG_DATA_HOME ?? path.join(os.homedir(), ".local/share"), "jupyter");
  const extra = (process.env.JUPYTER_PATH ?? "").split(path.delimiter).filter(Boolean);
  for (const dir of [data, ...extra, "/usr/local/share/jupyter", "/usr/share/jupyter"]) {
    try {
      return JSON.parse(fs.readFileSync(path.join(dir, "kernels", name, "kernel.json"), "utf8"));
    } catch {}
  }
}

// The id Jupyter gives the kernel of the notebook's kernelspec, as vscode-jupyter's getKernelId builds it:
// ".<name>.<executable>./.<argv>", with a ".../bin/python" written ".../python". Jupyter has no API to ask
// for it; a wrong one only leaves the window on the kernel Jupyter would have picked. Python kernelspecs
// are left to Jupyter: it ties them to Python environments, under ids built otherwise.
function kernelId(notebook) {
  const name = notebook.metadata?.metadata?.kernelspec?.name;
  const spec = name && kernelSpec(name);
  if (!spec?.argv?.length || (spec.language ?? "").toLowerCase() === "python") return;
  const exe = spec.argv[0];
  const executable =
    exe.endsWith("/bin/python") && exe.split("/").length > 4 ? exe.replace("/bin/python", "/python") : exe;
  return `.${name}.${executable}./.${spec.argv.join("#").toLowerCase()}`;
}

async function openWindow(kernel) {
  const before = new Set(vscode.workspace.notebookDocuments.filter(isWindow));
  const opened = new Promise((resolve) => {
    const sub = vscode.workspace.onDidOpenNotebookDocument((doc) => {
      if (isWindow(doc) && !before.has(doc)) done(doc);
    });
    const timer = setTimeout(() => done(undefined), 60000);
    const done = (doc) => {
      sub.dispose();
      clearTimeout(timer);
      resolve(doc);
    };
  });
  // Otherwise Jupyter starts the window on the kernel last picked in any window of the workspace.
  await run("jupyter.createnewinteractive", kernel && { id: kernel });
  const doc = (await opened) ?? vscode.workspace.notebookDocuments.find((d) => isWindow(d) && !before.has(d));
  if (!doc) throw new Error("the Interactive Window did not open");
  return doc;
}

// Jupyter starts a window on that kernel only if the kernel is known yet, so this picks it in the window too
// once it is, for a while after VSCodium starts.
async function pickKernel(win, kernel) {
  for (let tries = 0; tries < 10; tries++) {
    const editor = vscode.window.visibleNotebookEditors.find((e) => e.notebook === win);
    if (
      editor &&
      (await run("notebook.selectKernel", {
        notebookEditor: editor,
        id: `${kernel} (Interactive)`,
        extension: JUPYTER,
      }))
    )
      return;
    await new Promise((resolve) => setTimeout(resolve, 1000));
  }
}

// Brings the window to the front of its group, or opens it beside the notebook, keeping focus where it is.
async function reveal(win) {
  if (vscode.window.visibleNotebookEditors.some((e) => e.notebook === win)) return;
  const shown = vscode.window.visibleNotebookEditors.find((e) => isWindow(e.notebook));
  const column = shown?.viewColumn ?? vscode.ViewColumn.Beside;
  await run("interactive.open", { viewColumn: column, preserveFocus: true }, win.uri);
}

const GROUPS = ["First", "Second", "Third", "Fourth", "Fifth", "Sixth", "Seventh", "Eighth"];

async function windowFor(notebook) {
  const key = notebook.uri.toString();
  const known = windows.get(key);
  if (known && !known.isClosed) return known;
  // A new window takes the focus (Jupyter keeps it only for a window that belongs to a file): give it
  // back to the notebook's group, which puts it back in the cell or on the cell list, wherever it was.
  const editor = vscode.window.activeNotebookEditor;
  const column = editor?.notebook === notebook ? editor.viewColumn : undefined;
  const kernel = kernelId(notebook);
  const doc = await openWindow(kernel);
  windows.set(key, doc);
  if (kernel) await pickKernel(doc, kernel);
  if (column && GROUPS[column - 1]) await run(`workbench.action.focus${GROUPS[column - 1]}EditorGroup`);
  return doc;
}

// The notebook whose window, or which, the active editor shows.
function activeNotebook() {
  const shown = vscode.window.activeNotebookEditor?.notebook;
  if (!shown || !isWindow(shown)) return shown;
  for (const [key, win] of windows) {
    if (win === shown) return vscode.workspace.notebookDocuments.find((d) => d.uri.toString() === key);
  }
}

// Adds the code as a cell at the end of the window, runs it there, and resolves whether it succeeded.
async function runInWindow(win, code, token) {
  const index = win.cellCount;
  const edit = new vscode.WorkspaceEdit();
  edit.set(win.uri, [
    vscode.NotebookEdit.insertCells(index, [
      new vscode.NotebookCellData(vscode.NotebookCellKind.Code, code, "python"),
    ]),
  ]);
  if (!(await vscode.workspace.applyEdit(edit)))
    throw new Error("could not add the cell to the Interactive Window");
  const cell = win.cellAt(index);
  const finished = new Promise((resolve) => {
    const done = (ok) => {
      sub.dispose();
      cancel.dispose();
      resolve(ok);
    };
    const sub = vscode.workspace.onDidChangeNotebookDocument((e) => {
      if (e.notebook !== win) return;
      // Clear All in the window removes the cell
      if (cell.index < 0) return done(false);
      const change = e.cellChanges.find((c) => c.cell === cell);
      const success = change?.executionSummary?.success;
      if (success !== undefined) done(success);
    });
    const cancel = token.onCancellationRequested(() => done(false));
  });
  for (const editor of vscode.window.visibleNotebookEditors) {
    if (editor.notebook === win) editor.revealRange(new vscode.NotebookRange(index, index + 1));
  }
  await run("notebook.cell.execute", { ranges: [{ start: index, end: index + 1 }], document: win.uri });
  return finished;
}

export function activate(ctx) {
  const controller = vscode.notebooks.createNotebookController(
    CONTROLLER,
    "jupyter-notebook",
    "Interactive Window",
  );
  // css/50-notebook.css finds the notebooks on this kernel by this text in their kernel button's aria-label
  controller.description = "runs each cell in an Interactive Window beside the notebook";
  controller.supportedLanguages = ["python"];
  ctx.subscriptions.push(
    controller,
    controller.onDidChangeSelectedNotebooks(({ notebook, selected: on }) =>
      on ? selected.add(notebook) : selected.delete(notebook),
    ),
  );
  // Suggested for Sage notebooks, at the top of the kernel picker; picking it stays the user's choice.
  const suggest = (notebook) => {
    if (notebook.metadata?.metadata?.kernelspec?.name === "sagemath")
      controller.updateNotebookAffinity(notebook, vscode.NotebookControllerAffinity.Preferred);
  };
  vscode.workspace.notebookDocuments.forEach(suggest);
  ctx.subscriptions.push(vscode.workspace.onDidOpenNotebookDocument(suggest));

  // With "always", each notebook gets this kernel when it is first shown; picking another one afterwards
  // holds until the notebook is opened again.
  const adopted = new WeakSet();
  const adopt = async (editor) => {
    const notebook = editor.notebook;
    if (notebook.notebookType !== "jupyter-notebook" || adopted.has(notebook)) return;
    if (!vscode.workspace.getConfiguration("neovim-codium.iw").get("always")) return;
    adopted.add(notebook);
    await run("notebook.selectKernel", {
      notebookEditor: editor,
      id: CONTROLLER,
      extension: ctx.extension.id,
    });
  };
  vscode.window.visibleNotebookEditors.forEach(adopt);
  ctx.subscriptions.push(
    vscode.window.onDidChangeVisibleNotebookEditors((editors) => editors.forEach(adopt)),
  );

  // Runs queue up, as in a kernel: a cell sent while another runs waits for it. After a failure or an
  // interrupt the cells still waiting do not run.
  let queue = Promise.resolve();
  const stopped = new Set();
  controller.executeHandler = (cells, notebook) => {
    const executions = cells.map((cell) => controller.createNotebookCellExecution(cell));
    const key = notebook.uri.toString();
    const batch = async () => {
      stopped.delete(key);
      for (const execution of executions) {
        if (stopped.has(key)) {
          execution.end(undefined);
          continue;
        }
        execution.start(Date.now());
        // a run replaces the cell's outputs, here with none: they go to the window
        if (execution.cell.outputs.length) await execution.clearOutput();
        const code = execution.cell.document.getText();
        let ok = true;
        try {
          if (code.trim()) {
            const win = await windowFor(notebook);
            await reveal(win);
            ok = await runInWindow(win, code, execution.token);
          }
        } catch (e) {
          ok = false;
          vscode.window.showErrorMessage(`Interactive Window: ${e.message}`);
        }
        execution.end(ok, Date.now());
        if (!ok) stopped.add(key);
      }
    };
    queue = queue.then(batch, batch);
    return queue;
  };
  controller.interruptHandler = async (notebook) => {
    stopped.add(notebook.uri.toString());
    const win = windows.get(notebook.uri.toString());
    if (win && !win.isClosed)
      await run("jupyter.interruptkernel", { notebookEditor: { notebookUri: win.uri } });
  };

  ctx.subscriptions.push(
    vscode.commands.registerCommand("iw.use", async () => {
      const editor = vscode.window.activeNotebookEditor;
      if (editor)
        await run("notebook.selectKernel", {
          notebookEditor: editor,
          id: CONTROLLER,
          extension: ctx.extension.id,
        });
    }),
    vscode.commands.registerCommand("iw.show", async () => {
      const notebook = activeNotebook();
      if (notebook) await reveal(await windowFor(notebook));
    }),
    vscode.commands.registerCommand("iw.restart", async () => {
      const notebook = activeNotebook();
      const win = notebook && windows.get(notebook.uri.toString());
      if (win && !win.isClosed) await run("jupyter.restartkernel", win.uri);
    }),
    vscode.commands.registerCommand("iw.interrupt", async () => {
      const notebook = activeNotebook();
      if (notebook) await controller.interruptHandler(notebook);
    }),
  );
}
