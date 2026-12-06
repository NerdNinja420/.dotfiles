// The look lives in css/30-lualine.css, keyed on these items' ids.
import { execFile } from "node:child_process";
import path from "node:path";

import * as vscode from "vscode";

const MODES = {
  n: ["normal", "NORMAL"],
  i: ["insert", "INSERT"],
  v: ["visual", "VISUAL"],
  V: ["visual", "V-LINE"],
  "\x16": ["visual", "V-BLOCK"],
  s: ["visual", "SELECT"],
  S: ["visual", "S-LINE"],
  R: ["replace", "REPLACE"],
  c: ["command", "COMMAND"],
  t: ["command", "TERMINAL"],
};

// Line counts the way gitsigns (and so lualine's diff) reports them, from `git diff -U0` hunks.
function countDiff(out) {
  const d = { added: 0, changed: 0, removed: 0 };
  for (const [, o = "1", n = "1"] of out.matchAll(/^@@ -\d+(?:,(\d+))? \+\d+(?:,(\d+))? @@/gm)) {
    const old = +o;
    const neu = +n;
    const same = Math.min(old, neu);
    d.changed += same;
    d.added += neu - same;
    d.removed += old - same;
  }
  return d;
}

// Asked of git in the file's folder, like nvim: the git extension misses repos above the
// workspace (git.openRepositoryInParentFolders is "never").
const git = (args, cwd) =>
  new Promise((resolve) => execFile("git", args, { cwd }, (err, out) => resolve(err ? "" : out.trim())));

export function activate(ctx) {
  const item = (id, align, priority) => {
    const it = vscode.window.createStatusBarItem(id, align, priority);
    ctx.subscriptions.push(it);
    return it;
  };
  const L = vscode.StatusBarAlignment.Left;
  const R = vscode.StatusBarAlignment.Right;

  // One item per mode colour: CSS can tell items apart by id, not by their text.
  const modeItems = {};
  for (const [kind] of Object.values(MODES)) modeItems[kind] ??= item(`lualine.mode-${kind}`, L, 100);
  const branch = item("lualine.branch", L, 99);
  const file = item("lualine.file", L, 98);
  const lsp = item("lualine.lsp", R, 3);
  const progress = item("lualine.progress", R, 2);
  const location = item("lualine.location", R, 1);

  const onScreen = () => vscode.window.tabGroups.all.some((g) => g.activeTab);
  const reveal = (it) => (onScreen() ? it.show() : it.hide());

  // nvim sends its mode from a ModeChanged autocmd (docs/lualine.md): vscode-neovim keeps the mode
  // to itself.
  let lastMode = "n";
  const setMode = (mode = lastMode) => {
    lastMode = mode;
    const [kind, label] = MODES[mode] ?? MODES[mode[0]] ?? MODES.n;
    for (const [k, it] of Object.entries(modeItems)) {
      if (k === kind) {
        it.text = label;
        reveal(it);
      } else it.hide();
    }
  };
  ctx.subscriptions.push(vscode.commands.registerCommand("lualine.mode", setMode));
  setMode();

  const updateGit = async () => {
    const doc = vscode.window.activeTextEditor?.document;
    const onDisk = doc?.uri.scheme === "file";
    const cwd = onDisk ? path.dirname(doc.fileName) : vscode.workspace.workspaceFolders?.[0]?.uri.fsPath;
    if (!cwd) return branch.hide();
    const head =
      (await git(["symbolic-ref", "--short", "HEAD"], cwd)) ||
      (await git(["rev-parse", "--short", "HEAD"], cwd));
    if (!head) return branch.hide();
    const d = countDiff(onDisk ? await git(["diff", "-U0", "--no-color", "--", doc.fileName], cwd) : "");
    const diff = [d.added && `+${d.added}`, d.changed && `~${d.changed}`, d.removed && `-${d.removed}`]
      .filter(Boolean)
      .join(" ");
    branch.text = ` ${head}${diff ? `  ${diff}` : ""}`;
    reveal(branch);
  };

  // No API lists another extension's language servers, so this shows the active extensions
  // that start for the file's language, which is where those servers run. These start for Python
  // too but run none: the debugger, the interpreter and environment pickers, the notebook kernels.
  const NOT_SERVERS = new Set([
    "ms-python.debugpy",
    "ms-python.python",
    "ms-python.vscode-python-envs",
    "ms-toolsai.jupyter",
  ]);
  const updateLsp = () => {
    const lang = vscode.window.activeTextEditor?.document.languageId;
    const names = vscode.extensions.all
      .filter((e) => e.isActive && e.packageJSON.activationEvents?.includes(`onLanguage:${lang}`))
      .filter((e) => !NOT_SERVERS.has(e.id.toLowerCase()))
      .map((e) => e.packageJSON.name);
    if (!lang || !names.length) return lsp.hide();
    lsp.text = `$(gear) ${names.join(" ")}`;
    reveal(lsp);
  };

  const update = () => {
    const ed = vscode.window.activeTextEditor;
    if (!ed) {
      for (const it of [file, progress, location]) it.hide();
      return;
    }
    const doc = ed.document;
    file.text = path.basename(doc.fileName) + (doc.isDirty ? " [+]" : "");
    const line = ed.selection.active.line + 1;
    const total = doc.lineCount;
    progress.text = line === 1 ? "Top" : line === total ? "Bot" : `${Math.floor((line / total) * 100)}%`;
    location.text = `${line}:${ed.selection.active.character + 1}`;
    for (const it of [file, progress, location]) reveal(it);
  };
  const switched = () => {
    update();
    updateGit();
    // A language extension starts only once its first file is open, after this has run.
    for (const ms of [0, 1000, 3000]) setTimeout(updateLsp, ms);
  };
  const onTabsChanged = () => {
    setMode();
    switched();
  };
  ctx.subscriptions.push(
    vscode.window.onDidChangeActiveTextEditor(switched),
    vscode.window.onDidChangeTextEditorSelection(update),
    vscode.workspace.onDidChangeTextDocument(
      (e) => e.document === vscode.window.activeTextEditor?.document && update(),
    ),
    vscode.workspace.onDidSaveTextDocument(() => {
      update();
      updateGit();
    }),
    // Picks up commits and checkouts made outside VSCodium.
    vscode.window.onDidChangeWindowState((s) => s.focused && updateGit()),
    vscode.extensions.onDidChange(updateLsp),
    vscode.window.tabGroups.onDidChangeTabs(onTabsChanged),
    vscode.window.tabGroups.onDidChangeTabGroups(onTabsChanged),
  );
  switched();
}
