return {
  'junegunn/vim-easy-align',
  event = 'InsertEnter',

  keys = {
    { 'ga', '<Plug>(EasyAlign)', mode = 'x', desc = 'EasyAlign (visual)' },
    { 'ga', '<Plug>(EasyAlign)', mode = 'n', desc = 'EasyAlign (normal)' },
  },
}
