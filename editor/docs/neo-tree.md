# neo-tree

The explorer, as neo-tree has it: closed at startup, opened on the active file, and driven by neo-tree's keys. It
is VSCodium's own explorer throughout; this feature adds the commands the keys need and keeps the sidebar out of
the way. The keys themselves are in [keybindings/20-neo-tree.jsonc](../keybindings/20-neo-tree.jsonc).

## Startup

VSCodium restores the sidebar from the last session and has no setting to start without it. The extension closes it
as it starts, which is too late to stop it being drawn, so `window/neo-tree-startup.js` hides it until that close,
or for three seconds should the extension not load.

## Commands

| Command             | Argument              | Does                                                                |
| ------------------- | --------------------- | ------------------------------------------------------------------- |
| `neotree.openAtTop` |                       | Open the explorer on its first entry.                               |
| `neotree.openSplit` | `"down"` or `"right"` | Open the file in a new editor group; on a folder, open or close it. |
| `neotree.copyPath`  |                       | Copy the focused entry's path, and say so.                          |
| `neotree.details`   |                       | Show the focused entry's path, size and dates.                      |

Everything else in the key table is a command VSCodium already has, such as `list.collapse` or
`filesExplorer.paste`.

## The focused entry

The API has no access to the explorer's selection. `copyFilePath` does, so `-`, `|` and `K` run it and read the
path from the clipboard, which is put back afterwards.

`neotree.openAtTop` reveals the root folder before `list.focusFirst`. Showing the explorer re-applies its saved tree
state in the background, focus included, and revealing the root waits for that and then clears the focus. Retrying
`focusFirst` on a timer instead yanks the cursor back after it has started moving.
