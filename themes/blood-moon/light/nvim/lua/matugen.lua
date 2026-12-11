 local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#fff5f5',
    base01 = '#fbe5e6',
    base02 = '#f8d3d5',
    base03 = '#a8878a',
    base04 = '#70494d',
    base05 = '#24100f',
    base06 = '#24100f',
    base07 = '#24100f',
    base08 = '#c4002f',
    base09 = '#7b3fb5',
    base0A = '#b24a1b',
    base0B = '#b4121f',
    base0C = '#4d1b7e',
    base0D = '#8b0e18',
    base0E = '#853714',
    base0F = '#b14a1b',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  -- telescope.nvim
  hi('TelescopeNormal',         { fg = '#24100f',          bg = '#fff5f5' })
  hi('TelescopeBorder',         { fg = '#a8878a',             bg = '#fff5f5' })
  hi('TelescopePromptNormal',   { fg = '#24100f',          bg = '#fff5f5' })
  hi('TelescopePromptBorder',   { fg = '#a8878a',             bg = '#fff5f5' })
  hi('TelescopePromptPrefix',   { fg = '#b4121f',             bg = '#fff5f5' })
  hi('TelescopePromptCounter',  { fg = '#70494d',  bg = '#fff5f5' })
  hi('TelescopePromptTitle',    { fg = '#fff5f5',             bg = '#b4121f' })
  hi('TelescopePreviewTitle',   { fg = '#fff5f5',             bg = '#b24a1b' })
  hi('TelescopeResultsTitle',   { fg = '#fff5f5',             bg = '#7b3fb5' })
  hi('TelescopeSelection',      { fg = '#24100f',          bg = '#f8d3d5' })
  hi('TelescopeSelectionCaret', { fg = '#b4121f',             bg = '#f8d3d5' })
  hi('TelescopeMatching',       { fg = '#b4121f',             bold = true })

  -- mini.pick
  hi('MiniPickNormal',         { fg = '#24100f',          bg = '#fff5f5' })
  hi('MiniPickBorder',         { fg = '#a8878a',             bg = '#fff5f5' })
  hi('MiniPickPrompt',   { fg = '#24100f',          bg = '#fff5f5' })
  hi('MiniPickPromptPrefix',   { fg = '#b4121f',             bg = '#fff5f5' })
  hi('MiniPickBorderText',    { fg = '#fff5f5',             bg = '#b4121f' })
  hi('MiniPickMatchCurrent',      { fg = '#24100f',          bg = '#f8d3d5' })
  hi('MiniPickPromptCaret', { fg = '#b4121f',             bg = '#f8d3d5' })
  hi('MiniPickMatchRanges',       { fg = '#b4121f',             bold = true })
end

-- Register a signal handler for SIGUSR1 (matugen updates).
-- The handler re-requires this module, which re-runs the code below, so the
-- previous handle is stopped first; otherwise handlers double on every signal.
if _G.__matugen_signal then
  _G.__matugen_signal:stop()
  _G.__matugen_signal:close()
end

local signal = vim.uv.new_signal()
_G.__matugen_signal = signal
signal:start(
  'sigusr1',
  vim.schedule_wrap(function()
    package.loaded['matugen'] = nil
    require('matugen').setup()
  end)
)

return M
