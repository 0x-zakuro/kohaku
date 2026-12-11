 local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#ffffff',
    base01 = '#f3f2f5',
    base02 = '#e8e6ec',
    base03 = '#969499',
    base04 = '#3a3a3a',
    base05 = '#1d1b1d',
    base06 = '#1d1b1d',
    base07 = '#1d1b1d',
    base08 = '#d94a59',
    base09 = '#2d2a2e',
    base0A = '#e6e4e8',
    base0B = '#29a3d6',
    base0C = '#651b7e',
    base0D = '#196280',
    base0E = '#4c1b7e',
    base0F = '#661fad',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  -- telescope.nvim
  hi('TelescopeNormal',         { fg = '#1d1b1d',          bg = '#ffffff' })
  hi('TelescopeBorder',         { fg = '#969499',             bg = '#ffffff' })
  hi('TelescopePromptNormal',   { fg = '#1d1b1d',          bg = '#ffffff' })
  hi('TelescopePromptBorder',   { fg = '#969499',             bg = '#ffffff' })
  hi('TelescopePromptPrefix',   { fg = '#29a3d6',             bg = '#ffffff' })
  hi('TelescopePromptCounter',  { fg = '#3a3a3a',  bg = '#ffffff' })
  hi('TelescopePromptTitle',    { fg = '#ffffff',             bg = '#29a3d6' })
  hi('TelescopePreviewTitle',   { fg = '#ffffff',             bg = '#e6e4e8' })
  hi('TelescopeResultsTitle',   { fg = '#ffffff',             bg = '#2d2a2e' })
  hi('TelescopeSelection',      { fg = '#1d1b1d',          bg = '#e8e6ec' })
  hi('TelescopeSelectionCaret', { fg = '#29a3d6',             bg = '#e8e6ec' })
  hi('TelescopeMatching',       { fg = '#29a3d6',             bold = true })

  -- mini.pick
  hi('MiniPickNormal',         { fg = '#1d1b1d',          bg = '#ffffff' })
  hi('MiniPickBorder',         { fg = '#969499',             bg = '#ffffff' })
  hi('MiniPickPrompt',   { fg = '#1d1b1d',          bg = '#ffffff' })
  hi('MiniPickPromptPrefix',   { fg = '#29a3d6',             bg = '#ffffff' })
  hi('MiniPickBorderText',    { fg = '#ffffff',             bg = '#29a3d6' })
  hi('MiniPickMatchCurrent',      { fg = '#1d1b1d',          bg = '#e8e6ec' })
  hi('MiniPickPromptCaret', { fg = '#29a3d6',             bg = '#e8e6ec' })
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
