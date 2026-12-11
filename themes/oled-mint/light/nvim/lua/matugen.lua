 local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#f4fffa',
    base01 = '#e3f5ec',
    base02 = '#d4f0e2',
    base03 = '#7f998d',
    base04 = '#47635a',
    base05 = '#0e1a15',
    base06 = '#0e1a15',
    base07 = '#0e1a15',
    base08 = '#be123c',
    base09 = '#2f6b55',
    base0A = '#0e7490',
    base0B = '#007a52',
    base0C = '#1b7e5a',
    base0D = '#009967',
    base0E = '#0e708b',
    base0F = '#1296ba',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  -- telescope.nvim
  hi('TelescopeNormal',         { fg = '#0e1a15',          bg = '#f4fffa' })
  hi('TelescopeBorder',         { fg = '#7f998d',             bg = '#f4fffa' })
  hi('TelescopePromptNormal',   { fg = '#0e1a15',          bg = '#f4fffa' })
  hi('TelescopePromptBorder',   { fg = '#7f998d',             bg = '#f4fffa' })
  hi('TelescopePromptPrefix',   { fg = '#007a52',             bg = '#f4fffa' })
  hi('TelescopePromptCounter',  { fg = '#47635a',  bg = '#f4fffa' })
  hi('TelescopePromptTitle',    { fg = '#f4fffa',             bg = '#007a52' })
  hi('TelescopePreviewTitle',   { fg = '#f4fffa',             bg = '#0e7490' })
  hi('TelescopeResultsTitle',   { fg = '#f4fffa',             bg = '#2f6b55' })
  hi('TelescopeSelection',      { fg = '#0e1a15',          bg = '#d4f0e2' })
  hi('TelescopeSelectionCaret', { fg = '#007a52',             bg = '#d4f0e2' })
  hi('TelescopeMatching',       { fg = '#007a52',             bold = true })

  -- mini.pick
  hi('MiniPickNormal',         { fg = '#0e1a15',          bg = '#f4fffa' })
  hi('MiniPickBorder',         { fg = '#7f998d',             bg = '#f4fffa' })
  hi('MiniPickPrompt',   { fg = '#0e1a15',          bg = '#f4fffa' })
  hi('MiniPickPromptPrefix',   { fg = '#007a52',             bg = '#f4fffa' })
  hi('MiniPickBorderText',    { fg = '#f4fffa',             bg = '#007a52' })
  hi('MiniPickMatchCurrent',      { fg = '#0e1a15',          bg = '#d4f0e2' })
  hi('MiniPickPromptCaret', { fg = '#007a52',             bg = '#d4f0e2' })
  hi('MiniPickMatchRanges',       { fg = '#007a52',             bold = true })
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
