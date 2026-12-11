 local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#1d1b1d',
    base01 = '#262427',
    base02 = '#302e32',
    base03 = '#676767',
    base04 = '#e1e2d5',
    base05 = '#e1e2d5',
    base06 = '#e1e2d5',
    base07 = '#e1e2d5',
    base08 = '#d94a59',
    base09 = '#ffffff',
    base0A = '#ffffff',
    base0B = '#29a3d6',
    base0C = '#e99696',
    base0D = '#94d1eb',
    base0E = '#e99696',
    base0F = '#f4bebe',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  -- telescope.nvim
  hi('TelescopeNormal',         { fg = '#e1e2d5',          bg = '#1d1b1d' })
  hi('TelescopeBorder',         { fg = '#676767',             bg = '#1d1b1d' })
  hi('TelescopePromptNormal',   { fg = '#e1e2d5',          bg = '#1d1b1d' })
  hi('TelescopePromptBorder',   { fg = '#676767',             bg = '#1d1b1d' })
  hi('TelescopePromptPrefix',   { fg = '#29a3d6',             bg = '#1d1b1d' })
  hi('TelescopePromptCounter',  { fg = '#e1e2d5',  bg = '#1d1b1d' })
  hi('TelescopePromptTitle',    { fg = '#1d1b1d',             bg = '#29a3d6' })
  hi('TelescopePreviewTitle',   { fg = '#1d1b1d',             bg = '#ffffff' })
  hi('TelescopeResultsTitle',   { fg = '#1d1b1d',             bg = '#ffffff' })
  hi('TelescopeSelection',      { fg = '#e1e2d5',          bg = '#302e32' })
  hi('TelescopeSelectionCaret', { fg = '#29a3d6',             bg = '#302e32' })
  hi('TelescopeMatching',       { fg = '#29a3d6',             bold = true })

  -- mini.pick
  hi('MiniPickNormal',         { fg = '#e1e2d5',          bg = '#1d1b1d' })
  hi('MiniPickBorder',         { fg = '#676767',             bg = '#1d1b1d' })
  hi('MiniPickPrompt',   { fg = '#e1e2d5',          bg = '#1d1b1d' })
  hi('MiniPickPromptPrefix',   { fg = '#29a3d6',             bg = '#1d1b1d' })
  hi('MiniPickBorderText',    { fg = '#1d1b1d',             bg = '#29a3d6' })
  hi('MiniPickMatchCurrent',      { fg = '#e1e2d5',          bg = '#302e32' })
  hi('MiniPickPromptCaret', { fg = '#29a3d6',             bg = '#302e32' })
  hi('MiniPickMatchRanges',       { fg = '#29a3d6',             bold = true })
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
