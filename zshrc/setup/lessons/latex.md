# LaTeX

Notes are written in nvim with vimtex (`nvim/lua/plugins/code/vimtex.lua`), viewed in zathura and
built by latexmk, whose config `LaTeX/.latexmkrc` is linked to `~/.latexmkrc` by
`scripts/main.sh`.

## Why
- Forward search (nvim → zathura) needs `xdotool`; it is in `scripts/packages.txt`.
