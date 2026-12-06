-- autopairs; blink's own auto_brackets adds `(` after accepted functions
return {
  'windwp/nvim-autopairs',
  event = 'InsertEnter',
  opts = {
    -- Pair only at end of line or before whitespace or a closing bracket;
    -- the default list misses \, _, -, : and friends.
    ignored_next_char = '[^%s%)%]%}]',
  },
}
