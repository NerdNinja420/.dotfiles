-- Keymaps under VSCodium. Same leader tree as custom.keymaps.mapping,
-- custom.keymaps.lsp and the plugin specs; where the native config reaches for
-- telescope/dap/gitsigns/neo-tree, these reach for the equivalent VSCodium
-- command instead.
local vscode = require 'vscode'

local function map (mode, lhs, rhs, desc, opts)
  opts = opts or {}
  opts.desc = desc
  opts.remap = opts.remap or false
  vim.keymap.set(mode, lhs, rhs, opts)
end

-- Run a VSCodium command from a mapping.
local function act (name, args)
  return function () vscode.action(name, args and { args = args } or nil) end
end

-- <Esc> and \ are in custom.vscode.nbvim

-- Navigation
map('n', 'G', 'Gzz', 'Go to end', { silent = true })
map('n', 'K', act 'editor.action.showHover', 'Hover Documentation')
map('n', 'gd', act 'editor.action.revealDefinition', '[G]oto [D]efinition')
map('n', ']c', act 'workbench.action.editor.nextChange', 'Jump to next git [c]hange')
map('n', '[c', act 'workbench.action.editor.previousChange', 'Jump to previous git [c]hange')

-- gc is neovim's own, put back over vscode-neovim's: that one block-comments a charwise motion (gcl
-- commented one character), and running a VSCodium command on a range flashes the cursor at its
-- end. VSCodium's commentLine stays for a language neovim has no 'commentstring' for.
local vscode_comment = vscode.to_op(function (ctx)
  vscode.action('editor.action.commentLine', {
    range = { ctx.range.start.line, ctx.range['end'].line },
    callback = function () vim.api.nvim_feedkeys(vim.keycode '<Esc>', 'n', false) end,
  })
end)
local function comment_op ()
  if vim.bo.commentstring == '' then return vscode_comment() end
  return require('vim._comment').operator()
end
map({ 'n', 'x' }, 'gc', comment_op, 'Toggle comment', { expr = true })
map('n', 'gcc', function () return comment_op() .. '_' end, 'Toggle comment line', { expr = true })
map('o', 'gc', function () require('vim._comment').textobject() end, 'Comment textobject')

-- Whole-file operators
map('n', 'ygg', 'ggyG', 'Yank entire file', { silent = true })
map('n', 'dgg', 'ggdG', 'Delete entire file', { silent = true })
map('n', 'cgg', 'ggcG', 'Change entire file', { silent = true })

-- Terminal (tmux pane natively; here the integrated terminal)
map('n', '-', act 'workbench.action.terminal.new', 'New terminal')
-- Like the native `-`: focus the shell below, opening one if there is none
map('n', '<leader>-', act 'workbench.action.terminal.focus', 'Focus terminal')

-- Palette / editors
map('n', '<leader>:', act 'workbench.action.showCommands', 'Commands')
map('n', '<leader>,', act 'workbench.action.showAllEditors', 'Switch editor')
map('n', '<leader>e', act 'workbench.files.action.showActiveFileInExplorer', '[E]xplorer reveal')
map('n', '<leader>q', act 'workbench.actions.view.toggleProblems', 'Toggle problems panel')
map('n', '<leader>|', act 'workbench.action.splitEditorRight', 'Split right')
map('n', '<leader>_', act 'workbench.action.splitEditorDown', 'Split below')

-- Saving and exiting
map('n', '<leader>;', act 'workbench.action.files.save', '[S]ave buffer')
map('n', '<leader>z', act 'workbench.action.files.saveAll', '[S]ave [A]ll')
map('n', '<leader>w', function ()
  vscode.call 'workbench.action.files.saveAll'
  vscode.action 'workbench.action.closeAllEditors'
end, '[W]rite all & close editors')
map('n', '<leader>W', function ()
  vscode.call 'workbench.action.files.saveAll'
  vscode.action 'workbench.action.closeWindow'
end, '[W]rite all & quit')

-- Format: conform with the native formatter table, VSCodium's formatter as fallback.
-- Notebook cells always go to VSCodium: conform's edit never reaches the cell, and
-- editor.action.formatDocument silently does nothing in one; notebook.formatCell works.
map('n', '<leader>f', function ()
  if vim.api.nvim_buf_get_name(0):find('^vscode%-notebook%-cell:') then
    return vscode.action 'notebook.formatCell'
  end
  local ok, conform = pcall(require, 'conform')
  if ok and conform.format { async = true } then return end
  vscode.action 'editor.action.formatDocument'
end, '[F]ormat buffer')

-- [T]abs
map('n', '<leader>tn', act 'workbench.action.files.newUntitledFile', '[T]ab [N]ew')
map('n', '<leader>tp', act 'workbench.action.nextEditorInGroup', '[T]ab Next')
map('n', '<leader>tP', act 'workbench.action.previousEditorInGroup', '[T]ab [P]revious')
map('n', '<leader>tc', function ()
  vscode.call 'workbench.action.files.save'
  vscode.action 'workbench.action.closeActiveEditor'
end, '[T]ab [C]lose')
map('n', '<leader>tb', act 'git.blame.toggleEditorDecoration', '[T]oggle git show [b]lame line')

-- [B]uffers / editor groups
map('n', '<leader>bb', act 'workbench.action.quickOpenPreviousRecentlyUsedEditorInGroup', 'Last editor')
map('n', '<leader>bo', act 'workbench.action.closeOtherEditors', 'Close other editors')
map('n', '<leader>bA', act 'workbench.action.closeAllEditors', 'Close all editors')
map('n', '<leader>bu', act 'workbench.action.reopenClosedEditor', 'Reopen closed editor')
map('n', '<leader>bh', act 'workbench.action.moveEditorToLeftGroup', 'Move editor left')
map('n', '<leader>bj', act 'workbench.action.moveEditorToBelowGroup', 'Move editor down')
map('n', '<leader>bk', act 'workbench.action.moveEditorToAboveGroup', 'Move editor up')
map('n', '<leader>bl', act 'workbench.action.moveEditorToRightGroup', 'Move editor right')

-- [S]earch (telescope natively)
map('n', '<leader>/', act 'workbench.action.quickOpen', '[ ] Find Files')
map('n', '<leader>s/', act 'workbench.action.quickOpen', '[ ] Find Files')
map('n', '<leader><leader>', act 'actions.find', '[->] Find in buffer')
map('n', '<leader>s<leader>', act 'actions.find', '[/] Find in buffer')
map('n', '<leader>sg', act 'workbench.action.findInFiles', 'by [G]rep')
map(
  'n',
  '<leader>sw',
  function () vscode.action('workbench.action.findInFiles', { args = { query = vim.fn.expand '<cword>' } }) end,
  'current [W]ord'
)
map('n', '<leader>sd', act 'workbench.action.gotoSymbol', '[D]ocument symbols')
map('n', '<leader>sD', act 'workbench.action.gotoSymbol', '[D]ocument symbols (I)')
map('n', '<leader>sk', act 'workbench.action.openGlobalKeybindings', '[K]eymaps')
map('n', '<leader>st', act 'workbench.action.showCommands', 'select picker')
map('n', '<leader>sr', act 'workbench.action.quickOpenPreviousEditor', '[R]esume')
map('n', '<leader>sh', act 'workbench.action.openDocumentationUrl', '[H]elp')
map('n', '<leader>sc', act 'workbench.scm.history.focus', '[C]ommits')
map('n', '<leader>sb', act 'timeline.focus', 'buffer [C]ommits')
map('n', '<leader>se', act 'workbench.view.extensions', '[E]xtensions')
map('n', '<leader>ks', act 'workbench.view.scm', 'git [S]tatus')

-- [L]sp
map('n', '<leader>ln', act 'editor.action.rename', '[R]e[n]ame')
map({ 'n', 'x' }, '<leader>la', act 'editor.action.quickFix', 'Code [A]ction')
map('n', '<leader>lA', act 'editor.action.fixAll', 'Code [A]ctions (whole file)')
map('n', '<leader>lr', act 'editor.action.goToReferences', '[G]oto [R]eferences')
map('n', '<leader>li', act 'editor.action.goToImplementation', '[G]oto [I]mplementation')
map('n', '<leader>ld', act 'editor.action.revealDefinition', '[G]oto [D]efinition')
map('n', '<leader>lD', act 'editor.action.revealDeclaration', '[G]oto [D]eclaration')
map('n', '<leader>lw', act 'workbench.action.showAllSymbols', 'Open [W]orkspace Symbols')
map('n', '<leader>lt', act 'editor.action.goToTypeDefinition', '[G]oto [T]ype Definition')
-- VSCodium has no toggle command, only this setting. "global" because the workspace target
-- needs an open folder, so this rewrites User/settings.json.
map('n', '<leader>lh', function ()
  local on = vscode.get_config 'editor.inlayHints.enabled' ~= 'off'
  vscode.update_config('editor.inlayHints.enabled', on and 'off' or 'on', 'global')
end, 'Toggle Inlay [H]ints')
map('n', '<leader>lo', act 'editor.action.organizeImports', '[O]rganize imports')
map('n', '<leader>lR', act 'editor.action.refactor', '[R]efactor')
map('n', '<leader>lx', act 'workbench.action.restartExtensionHost', 'Restart language servers')
map('n', '<leader>lc', act 'rust-analyzer.runFlycheck', 'Run Fly[C]heck')
map('n', '<leader>lT', act 'errorLens.toggle', '[T]oggle inline diagnostics')

-- [D]ebug (dap natively)
local function debug_running () return vscode.eval 'return vscode.debug.activeDebugSession !== undefined' end
map(
  'n',
  '<leader>dc',
  function () vscode.action(debug_running() and 'workbench.action.debug.continue' or 'workbench.action.debug.start') end,
  '[C]ontinue'
)
map('n', '<leader>dd', act 'workbench.action.debug.run', 'Run without [D]ebugging')
map('n', '<leader>dn', act 'workbench.action.debug.stepOver', 'step [O]ver')
map('n', '<leader>ds', act 'workbench.action.debug.stepInto', '[S]tep into')
map('n', '<leader>do', act 'workbench.action.debug.stepOut', 'step [O]ut')
map('n', '<leader>dr', act 'workbench.action.debug.restart', '[R]estart')
map('n', '<leader>dp', act 'workbench.action.debug.pause', '[P]ause')
map('n', '<leader>db', act 'editor.debug.action.toggleBreakpoint', 'toggle [B]reakpoint')
map('n', '<leader>dB', act 'editor.debug.action.toggleInlineBreakpoint', 'toggle inline [B]reakpoint')
map('n', '<leader>dC', act 'workbench.debug.viewlet.action.removeAllBreakpoints', '[C]lear breakpoints')
map('n', '<leader>du', act 'workbench.view.debug', 'toggle [U]I')
map('n', '<leader>dU', act 'workbench.debug.action.toggleRepl', 'REPL')
map('n', '<leader>dq', act 'workbench.action.debug.stop', 'Terminate')
map('n', '<leader>dQ', function ()
  vscode.call 'workbench.action.debug.stop'
  vscode.action 'workbench.debug.viewlet.action.removeAllBreakpoints'
end, '[Q]uit & Clear')

-- Git [h]unks (gitsigns natively)
map('n', '<leader>hs', act 'git.stageSelectedRanges', 'git [s]tage hunk')
map('n', '<leader>hr', act 'git.revertSelectedRanges', 'git [r]eset hunk')
map('n', '<leader>hu', act 'git.unstageSelectedRanges', 'git [u]ndo stage hunk')
map('n', '<leader>hS', act 'git.stage', 'git [S]tage buffer')
map('n', '<leader>hR', act 'git.clean', 'git [R]eset buffer')
map('n', '<leader>hp', act 'editor.action.dirtydiff.next', 'git [p]review hunk')
map('n', '<leader>hd', act 'git.openChange', 'git [d]iff against index')
map('x', '<leader>hs', act 'git.stageSelectedRanges', 'stage git hunk')
map('x', '<leader>hr', act 'git.revertSelectedRanges', 'reset git hunk')

-- [G]it & diff (neogit / diffview natively)
map('n', '<leader>gg', act 'workbench.view.scm', 'Show git UI')
map('n', '<leader>gd', act 'git.openChange', 'Diff Last Commit')
map('n', '<leader>gD', act 'workbench.scm.history.focus', 'Diff All Commits')
map('n', '<leader>gf', act 'timeline.focus', 'Diff Current File History')
map('n', '<leader>gco', act 'merge-conflict.accept.current', ' : Ours')
map('n', '<leader>gct', act 'merge-conflict.accept.incoming', ' : Theirs')
map('n', '<leader>gca', act 'merge-conflict.accept.both', ' : All')
map('n', '<leader>gcO', act 'merge-conflict.accept.all-current', ' : Ours (File)')
map('n', '<leader>gcT', act 'merge-conflict.accept.all-incoming', ' : Theirs (File)')
map('n', '<leader>gcA', act 'merge-conflict.accept.all-both', ' : All (File)')

-- [K]ompile: elipmoc maps the rest, these two are VSCodium's tasks
map('n', '<leader>kk', act 'workbench.action.tasks.runTask', 'Run task')
map('n', '<leader>kb', act 'workbench.action.tasks.build', 'Build task')

-- [N]otifications (noice natively)
map('n', '<leader>nd', act 'notifications.clearAll', 'Dismiss All Notifications')
map('n', '<leader>nh', act 'notifications.showList', 'Notification History')

-- [U]i
map('n', '<leader>ub', act 'workbench.action.toggleSidebarVisibility', 'Toggle sidebar')
map('n', '<leader>up', act 'workbench.action.togglePanel', 'Toggle panel')
map('n', '<leader>um', act 'workbench.action.toggleMaximizedPanel', 'Toggle maximized panel')
map('n', '<leader>ua', act 'workbench.action.toggleActivityBarVisibility', 'Toggle activitybar')
map('n', '<leader>uS', act 'workbench.action.toggleStatusbarVisibility', 'Toggle statusbar')
map('n', '<leader>uz', act 'workbench.action.toggleZenMode', 'Toggle zen mode')
map('n', '<leader>uc', act 'workbench.action.selectTheme', 'Colorscheme')

-- Text objects
local textobjects = {
  { 'q', '"', '"' },
  { 'z', "'", "'" },
  { 'e', '`', '`' },
  { 'r', '[', '[]' },
  { 'c', '{', '{}' },
  { 'd', '$', '$' },
}
for _, obj in ipairs(textobjects) do
  local key, char, label = obj[1], obj[2], obj[3]
  map({ 'o', 'v' }, 'a' .. key, 'a' .. char, 'around ' .. label, { silent = true })
  map({ 'o', 'v' }, 'i' .. key, 'i' .. char, 'inside ' .. label, { silent = true })
end
