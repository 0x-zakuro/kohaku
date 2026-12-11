 local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#000000',
    base01 = '#0f0f0f',
    base02 = '#191919',
    base03 = '#5a5a5a',
    base04 = '#9dbdb0',
    base05 = '#e6fff5',
    base06 = '#e6fff5',
    base07 = '#e6fff5',
    base08 = '#ff6b81',
    base09 = '#a7f3d0',
    base0A = '#22d3ee',
    base0B = '#3df5b0',
    base0C = '#8ff0c3',
    base0D = '#86f9ce',
    base0E = '#89e7f6',
    base0F = '#b8f1fa',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  -- telescope.nvim
  hi('TelescopeNormal',         { fg = '#e6fff5',          bg = '#000000' })
  hi('TelescopeBorder',         { fg = '#5a5a5a',             bg = '#000000' })
  hi('TelescopePromptNormal',   { fg = '#e6fff5',          bg = '#000000' })
  hi('TelescopePromptBorder',   { fg = '#5a5a5a',             bg = '#000000' })
  hi('TelescopePromptPrefix',   { fg = '#3df5b0',             bg = '#000000' })
  hi('TelescopePromptCounter',  { fg = '#9dbdb0',  bg = '#000000' })
  hi('TelescopePromptTitle',    { fg = '#000000',             bg = '#3df5b0' })
  hi('TelescopePreviewTitle',   { fg = '#000000',             bg = '#22d3ee' })
  hi('TelescopeResultsTitle',   { fg = '#000000',             bg = '#a7f3d0' })
  hi('TelescopeSelection',      { fg = '#e6fff5',          bg = '#191919' })
  hi('TelescopeSelectionCaret', { fg = '#3df5b0',             bg = '#191919' })
  hi('TelescopeMatching',       { fg = '#3df5b0',             bold = true })

  -- mini.pick
  hi('MiniPickNormal',         { fg = '#e6fff5',          bg = '#000000' })
  hi('MiniPickBorder',         { fg = '#5a5a5a',             bg = '#000000' })
  hi('MiniPickPrompt',   { fg = '#e6fff5',          bg = '#000000' })
  hi('MiniPickPromptPrefix',   { fg = '#3df5b0',             bg = '#000000' })
  hi('MiniPickBorderText',    { fg = '#000000',             bg = '#3df5b0' })
  hi('MiniPickMatchCurrent',      { fg = '#e6fff5',          bg = '#191919' })
  hi('MiniPickPromptCaret', { fg = '#3df5b0',             bg = '#191919' })
  hi('MiniPickMatchRanges',       { fg = '#3df5b0',             bold = true })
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
