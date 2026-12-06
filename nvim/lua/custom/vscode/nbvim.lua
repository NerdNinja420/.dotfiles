local function in_cell () return vim.api.nvim_buf_get_name(0):find '^vscode%-notebook%-cell:' end

-- <Esc> clears the search highlight; with none left, a cell goes up to the cell list.
vim.keymap.set('n', '<Esc>', function ()
  if vim.o.hlsearch and vim.v.hlsearch == 1 then return vim.cmd 'nohlsearch' end
  if in_cell() then require('vscode').action('nbvim.escape', { args = { 'editor' } }) end
end, { silent = true, desc = 'Clear search highlight, then leave the cell' })

-- za folds a cell's code, as on the cell list; its editor is then hidden, so this goes up to the cell list too.
vim.keymap.set('n', 'za', function ()
  if in_cell() then return require('vscode').action('nbvim.fold', { args = { 'editor' } }) end
  vim.cmd 'normal! za'
end, { desc = 'Fold this cell, or the fold under the cursor' })

-- zA folds every cell, as on the cell list, which it goes up to as za does.
vim.keymap.set('n', 'zA', function ()
  if in_cell() then return require('vscode').action('nbvim.foldAll', { args = { 'editor' } }) end
  vim.cmd 'normal! zA'
end, { desc = 'Fold every cell, or the folds under the cursor' })

-- zt reveals the line in the cell's own editor, which never scrolls inside a notebook.
vim.keymap.set({ 'n', 'v' }, '\\', function ()
  local line, scrolloff = vim.fn.line '.' - 1, vim.o.scrolloff
  if in_cell() then return require('vscode').action('nbvim.top', { args = { line, scrolloff } }) end
  require('vscode').action('revealLine', { args = { lineNumber = math.max(line - scrolloff, 0), at = 'top' } })
end, { desc = 'Top this line' })

-- From the cell list Neovim gets no keys, so keybindings/30-nbvim.jsonc has the same chords there, all but `s`, which
-- splits at the cursor and the cell list has none.
local function jupyter (lhs, command, desc)
  vim.keymap.set('n', '<leader>j' .. lhs, function ()
    if in_cell() then require('vscode').action(command) end
  end, { desc = desc })
end

jupyter('a', 'notebook.execute', 'Run all')
jupyter('k', 'notebook.cell.executeCellsAbove', 'Run cells above')
jupyter('j', 'notebook.cell.executeCellAndBelow', 'Run cell and below')
jupyter('i', 'notebook.cancelExecution', 'Interrupt')
jupyter('R', 'jupyter.restartkernel', 'Restart kernel')
jupyter('A', 'jupyter.restartkernelandrunallcells', 'Restart and run all')
jupyter('K', '_notebook.selectKernel', 'Pick kernel')
jupyter('g', 'notebook.revealRunningCell', 'Go to running cell')
jupyter('o', 'notebook.cell.insertCodeCellBelow', 'Code cell below')
jupyter('O', 'notebook.cell.insertCodeCellAbove', 'Code cell above')
jupyter('M', 'notebook.cell.insertMarkdownCellBelow', 'Markdown cell below')
jupyter('m', 'notebook.cell.changeToMarkdown', 'Turn into markdown')
jupyter('y', 'notebook.cell.changeToCode', 'Turn into code')
jupyter('d', 'notebook.cell.delete', 'Delete cell')
jupyter('c', 'notebook.cell.copyDown', 'Duplicate cell')
jupyter('s', 'notebook.cell.split', 'Split cell at cursor')
jupyter('J', 'notebook.cell.joinBelow', 'Join with cell below')
jupyter(']', 'notebook.cell.moveDown', 'Move cell down')
jupyter('[', 'notebook.cell.moveUp', 'Move cell up')
jupyter('x', 'notebook.cell.clearOutputs', 'Clear output')
jupyter('X', 'notebook.clearAllCellsOutputs', 'Clear all outputs')
jupyter('S', 'notebook.cell.toggleOutputScrolling', 'Toggle output scrolling')
jupyter('v', 'jupyter.openVariableView', 'Variables')
jupyter('e', 'jupyter.notebookeditor.export', 'Export')
