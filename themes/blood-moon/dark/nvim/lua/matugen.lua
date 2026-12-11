 local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#000000',
    base01 = '#0f0f0f',
    base02 = '#191919',
    base03 = '#5a5a5a',
    base04 = '#c9a3a7',
    base05 = '#ffeaea',
    base06 = '#ffeaea',
    base07 = '#ffeaea',
    base08 = '#ff3355',
    base09 = '#d4a5ff',
    base0A = '#ff8c61',
    base0B = '#ff4d5a',
    base0C = '#c280ff',
    base0D = '#ff8089',
    base0E = '#ffa280',
    base0F = '#ffc7b3',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  -- telescope.nvim
  hi('TelescopeNormal',         { fg = '#ffeaea',          bg = '#000000' })
  hi('TelescopeBorder',         { fg = '#5a5a5a',             bg = '#000000' })
  hi('TelescopePromptNormal',   { fg = '#ffeaea',          bg = '#000000' })
  hi('TelescopePromptBorder',   { fg = '#5a5a5a',             bg = '#000000' })
  hi('TelescopePromptPrefix',   { fg = '#ff4d5a',             bg = '#000000' })
  hi('TelescopePromptCounter',  { fg = '#c9a3a7',  bg = '#000000' })
  hi('TelescopePromptTitle',    { fg = '#000000',             bg = '#ff4d5a' })
  hi('TelescopePreviewTitle',   { fg = '#000000',             bg = '#ff8c61' })
  hi('TelescopeResultsTitle',   { fg = '#000000',             bg = '#d4a5ff' })
  hi('TelescopeSelection',      { fg = '#ffeaea',          bg = '#191919' })
  hi('TelescopeSelectionCaret', { fg = '#ff4d5a',             bg = '#191919' })
  hi('TelescopeMatching',       { fg = '#ff4d5a',             bold = true })

  -- mini.pick
  hi('MiniPickNormal',         { fg = '#ffeaea',          bg = '#000000' })
  hi('MiniPickBorder',         { fg = '#5a5a5a',             bg = '#000000' })
  hi('MiniPickPrompt',   { fg = '#ffeaea',          bg = '#000000' })
  hi('MiniPickPromptPrefix',   { fg = '#ff4d5a',             bg = '#000000' })
  hi('MiniPickBorderText',    { fg = '#000000',             bg = '#ff4d5a' })
  hi('MiniPickMatchCurrent',      { fg = '#ffeaea',          bg = '#191919' })
  hi('MiniPickPromptCaret', { fg = '#ff4d5a',             bg = '#191919' })
  hi('MiniPickMatchRanges',       { fg = '#ff4d5a',             bold = true })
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
