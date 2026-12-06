import * as vscode from "vscode";

const run = (id, ...args) => vscode.commands.executeCommand(id, ...args);

// The path of the explorer's focused entry. The API has no access to the explorer's selection, but
// copyFilePath copies it; the clipboard is put back after. Several entries selected copy one path
// each, a line apiece; the first is taken.
async function focused() {
  const clipboard = await vscode.env.clipboard.readText();
  await vscode.env.clipboard.writeText("");
  await run("copyFilePath");
  const path = await vscode.env.clipboard.readText();
  await vscode.env.clipboard.writeText(clipboard);
  return path ? vscode.Uri.file(path.split("\n")[0]) : undefined;
}

const isDir = async (uri) => (await vscode.workspace.fs.stat(uri)).type & vscode.FileType.Directory;

export function activate(ctx) {
  const reg = (id, fn) => ctx.subscriptions.push(vscode.commands.registerCommand(id, fn));

  // VSCodium restores the sidebar from the last session and has no setting to start without it.
  run("workbench.action.closeSidebar");

  // Showing the explorer restores the tree's old focus in the background; revealing the root
  // waits for that and clears it, so focusFirst sticks.
  reg("neotree.openAtTop", async () => {
    const root = vscode.workspace.workspaceFolders?.[0]?.uri;
    if (root) await run("revealInExplorer", root);
    else await run("workbench.view.explorer");
    await run("list.focusFirst");
  });

  // neo-tree's open_split (-) and open_vsplit (|): the file opens in a new editor group below or
  // right of the active one; a folder opens or closes, as with l
  reg("neotree.openSplit", async (direction = "down") => {
    const uri = await focused();
    if (!uri || (await isDir(uri))) return run("list.toggleExpand");
    if (vscode.window.tabGroups.activeTabGroup.tabs.length > 0)
      await run(direction === "right" ? "workbench.action.newGroupRight" : "workbench.action.newGroupBelow");
    await run("vscode.open", uri, vscode.ViewColumn.Active);
  });

  // Y: the path to the clipboard
  reg("neotree.copyPath", async () => {
    await run("copyFilePath");
    const path = await vscode.env.clipboard.readText();
    vscode.window.showInformationMessage(`Copied Path to Clipboard: "${path}"`);
  });

  // K, neo-tree's show_file_details
  reg("neotree.details", async () => {
    const uri = await focused();
    if (!uri) return;
    const stat = await vscode.workspace.fs.stat(uri);
    const size = stat.type & vscode.FileType.Directory ? "" : `, ${stat.size.toLocaleString()} bytes`;
    const date = (ms) => new Date(ms).toLocaleString();
    vscode.window.showInformationMessage(
      `${uri.fsPath}${size}, created ${date(stat.ctime)}, modified ${date(stat.mtime)}`,
    );
  });
}
