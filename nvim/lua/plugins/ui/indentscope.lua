-- higlight scope lines
return {
  'nvim-mini/mini.indentscope',
  version = '*',
  lazy = false,
  -- ft = { 'lua', 'python', 'c', 'cpp', 'h', 'tsx', 'ts', 'js' },
  opts = {
    draw = { delay = 0 },
    symbol = '│',
  },
}
