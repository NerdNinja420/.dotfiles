# iw

A notebook kernel, **Interactive Window**, that runs a notebook's cells in the Jupyter Interactive Window beside it
instead of under them, as "Run Cell" does from a `# %%` file. The notebook keeps only code: no outputs and no
execution counts, so git sees only what was written.

With `"neovim-codium.iw.always": true` (on in `settings/notebook.jsonc`) every Jupyter notebook gets it when it
is first shown; picking another kernel holds until the notebook is opened again. Otherwise pick it in the
notebook's kernel picker, where it is suggested for SageMath notebooks, or with the **Run in Interactive Window**
button that a notebook on Jupyter's SageMath kernel has in its toolbar. Running a cell
(`<Enter>`, Run All, `<leader>j…`) then sends its code to the notebook's own window, opened beside it on the first
run. The cell shows as running until the window's cell finishes, and as failed when that does. Cells sent while one
runs wait for it; after a failure or an interrupt, the ones still waiting do not run, as in Jupyter.

The notebook shows no outputs while on this kernel: `css/50-notebook.css` hides each cell's output part, side bar
included, and nbvim's `j`/`k` skip it. The stylesheet finds such a notebook by the kernel's description, which its
kernel button carries as `aria-label`. Outputs a cell still has from another kernel are cleared when it runs, as
a run replaces them; until then they keep the height of a folded output under it, hidden.

## The window's kernel

The window starts on the notebook's own kernel, the one its `metadata.kernelspec` names. Left alone, Jupyter would
start it on the kernel last picked in any Interactive Window of the workspace. Jupyter has no API that names its
kernels, so `kernelId` builds the id the way vscode-jupyter's `getKernelId` does, from the kernelspec's
`kernel.json`. If a Jupyter update changes that, the window falls back to Jupyter's choice, which its kernel
button changes. Python kernelspecs are left to Jupyter, which ties them to Python environments under ids built
otherwise, so a Python notebook's window starts on the kernel last picked in a window of the workspace.

## Commands

With this kernel picked, the notebook's toolbar has the first three instead of Jupyter's:

| Command        | Toolbar                                         | Does                                                  |
| -------------- | ----------------------------------------------- | ----------------------------------------------------- |
| `iw.restart`   | Restart                                         | Restart the window's kernel.                          |
| `iw.interrupt` | Interrupt                                       | Interrupt it, and drop the cells still waiting.       |
| `iw.show`      | Show Window                                     | Bring the notebook's window to the front, or open it. |
| `iw.use`       | Run in Interactive Window (on Jupyter's kernel) | Pick this kernel for the notebook.                    |

They work from the notebook or from its window.

## How it runs a cell

It adds the code as a cell at the end of the window and runs it with `notebook.cell.execute`, as typing it into the
window's input would, and waits for that cell's execution summary. A new window comes from
`jupyter.createnewinteractive`, which takes the focus (Jupyter keeps it only for a window that belongs to a file), so
the notebook's editor group gets it back right after.

## Quitting

A window is a scratchpad, so closing its tab never asks to save it. Quitting would, since `files.hotExit` is off
and VSCodium then asks for every modified document, scratchpads included. `setup.mjs --fixup` patches that check to
leave scratchpads out and to drop their backups, so the windows close unasked and none come back after a restart.
