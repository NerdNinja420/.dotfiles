---@diagnostic disable: inject-field
local home = vim.env.HOME
local bundles = vim.fn.glob(
  home .. '/.local/opt/java-debug/com.microsoft.java.debug.plugin/target/com.microsoft.java.debug.plugin-*.jar',
  true,
  true
)
-- TODO: Fix debuging the Test Classes

local extra_bundles = vim.fn.glob(home .. '/.local/opt/vscode-java-test/server/*.jar', true, true)
vim.list_extend(bundles, extra_bundles)

vim.lsp.config['jdtls'] = {
  cmd = {
    'jdtls',
    '--java-executable',
    '/usr/lib/jvm/java-21-openjdk/bin/java',
  },
  filetypes = { 'java' },
  root_markers = { '.classpath', '.project', 'pom.xml', 'build.gradle', '.git' },
  init_options = {
    bundles = bundles,
  },
}

vim.lsp.config['rustanal'] = {
  cmd = { 'rust-analyzer' },
  root_markers = { 'Cargo.toml', '.gitignore' },
  filetypes = { 'rust' },
  settings = {
    ['rust-analyzer'] = {
      -- Diagnostics come from clippy, not from a plain `cargo check`: clippy is
      -- a superset, so this is the compiler's errors plus its lints, and there
      -- is no reason to see the first set twice. Running or compiling is
      -- elipmoc's job — this is only what shows up as you edit.
      checkOnSave = true,
      -- Nothing else belongs here: rust-analyzer already passes `--all-targets`
      -- (check.allTargets, on by default), and repeating it in `extraArgs` makes
      -- cargo reject the whole command line — the watcher then never starts and
      -- the only diagnostics left are the few rust-analyzer finds without cargo.
      check = { command = 'clippy' },
    },
  },
}

vim.lsp.config['clangd'] = {
  cmd = { 'clangd', '--function-arg-placeholders=0' },
  root_markers = { '.clangd', 'Makefile', '.clang-format', '.git', 'main.c' },
  filetypes = { 'c', 'cpp' },
}

vim.lsp.config['emmylua_ls'] = {
  cmd = { 'emmylua_ls' },
  filetypes = { 'lua' },
  root_markers = { { '.emmyrc.json', '.stylua.toml' }, 'init.lua', '.git' },
  settings = {
    Lua = {
      runtime = {
        version = 'LuaJIT',
        path = vim.split(package.path, ';'),
      },
      diagnostics = {
        runtime = { version = 'LuaJIT' },
        globals = { 'vim', 'hl' },
      },
    },
    -- settings = { Lua = { runtime = { version = 'LuaJIT' } } },
  },
}

local get_python_path = require('custom.ext.python').get_python_path

vim.lsp.config['basedpyright'] = {
  cmd = { 'basedpyright-langserver', '--stdio' },
  filetypes = { 'python' },
  root_markers = { '.git', 'main.py' },
  on_init = function (client)
    local path = get_python_path()
    client.config.settings.python.pythonPath = path
    vim.notify(string.format('Python3 Path:\n%s', path), vim.log.levels.INFO)
  end,
  settings = {
    python = {
      pythonPath = get_python_path(),
      analysis = {
        typeCheckingMode = 'standard',
        autoSearchPaths = true,
        useLibraryCodeForTypes = true,
        extraPaths = { '/home/nerdninja420/school/prog/<course>/lib' },
      },
    },
  },
}

vim.lsp.config['kotlin_lsp'] = {
  cmd = { 'kotlin-lsp', '--stdio' },
  cmd_env = {
    JAVA_HOME = '/usr/lib/jvm/java-21-openjdk',
    ANDROID_HOME = '/home/nerdninja420/Android/Sdk',
    ANDROID_SDK_ROOT = '/home/nerdninja420/Android/Sdk',
  },
  filetypes = { 'kotlin' },
  root_markers = { 'settings.gradle.kts', 'settings.gradle', '.git' },
}

vim.lsp.config['biome'] = {
  cmd = { 'biome', 'lsp-proxy' },
  filetypes = { 'typescript', 'typescriptreact', 'javascript', 'javascriptreact', 'json', 'jsonc' },
  root_markers = { 'biome.json', 'biome.jsonc', 'package.json' },
}

vim.lsp.config['ts_ls'] = {
  cmd = { 'typescript-language-server', '--stdio' },
  filetypes = { 'typescript', 'typescriptreact', 'javascript', 'javascriptreact' },
  root_markers = { 'tsconfig.json', 'package.json', '.git' },
  init_options = { hostInfo = 'neovim' },
  settings = {
    typescript = {
      inlayHints = {
        includeInlayParameterNameHints = 'all',
        includeInlayFunctionLikeReturnTypeHints = true,
      },
    },
  },
}

vim.lsp.config['texlab'] = {
  cmd = { 'texlab' },
  filetypes = { 'tex', 'bib' },
  root_markers = { '.git', '.latexmkrc', 'Makefile', 'aux' },
}

vim.lsp.enable {
  'emmylua_ls',
  'basedpyright',
  'ts_ls',
  'biome',
  'clangd',
  'rustanal',
  'jdtls',
  'kotlin_lsp',
  'texlab',
}
