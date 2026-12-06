# workbench

The window itself, closer to Neovim's: bare, with the cmdline floating in the middle. It is CSS and one script, with
no extension code and so no `enable` setting; it is on when they are loaded.

## The stylesheets

`css/10-workbench.css` removes what Neovim does not have: the title bar's centre and right, editor actions, the
overview ruler, borders on the sidebar and composite parts. It also gives the editor cursor its gradient, slims the
scrollbars, and centres the quick input vertically.

`css/40-views.css` takes the tab bar away from editor groups and makes list rows transparent.

`css/20-cmdline.css` styles vscode-neovim's cmdline. VSCodium has no separate widget for it: it is a quick input,
and the only one with an Accept button. `:has(.codicon-check)` is how the stylesheet tells it apart from the command
palette, and it gets a bordered box with its title sitting on the border.

## Settings and keys

`settings/editor.jsonc` turns off what `css/` cannot reach: the minimap, breadcrumbs, restored windows and editors.
Startup is Neovim's, showing only what was asked for, and `files.hotExit` is off, so quitting with unsaved changes
asks about them as `:q` does.

`keybindings/10-workbench.jsonc` has the keys that apply everywhere: `<C-d>` and friends going to Neovim, `<C-h/j/k/l>`
moving between panes and `<A-h/j/k/l>` resizing them as tmux.nvim does, `]d`/`[d`, and `<leader>` chords for places
Neovim is not running, such as an empty window or the panel.

## Part sizes

VSCodium keeps the sidebar's width and the panel's height across restarts, set before any extension runs, with no
setting or command to change them. `window/workbench-layout.js` puts them back each time they open, at 300px and a
third of the window, by dragging the sash as the mouse would. A resize therefore lasts until the part closes. It
runs from a `ResizeObserver`, after layout and before paint, so the old size is never drawn.
