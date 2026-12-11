 local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#fafafa',
    base01 = '#ffffff',
    base02 = '#f5f5f5',
    base03 = '#919191',
    base04 = '#2e3436',
    base05 = '#2e3436',
    base06 = '#2e3436',
    base07 = '#2e3436',
    base08 = '#e01b24',
    base09 = '#2ec27e',
    base0A = '#2e3436',
    base0B = '#3584e4',
    base0C = '#1b7e51',
    base0D = '#124787',
    base0E = '#1b657e',
    base0F = '#1f8aad',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  -- telescope.nvim
  hi('TelescopeNormal',         { fg = '#2e3436',          bg = '#fafafa' })
  hi('TelescopeBorder',         { fg = '#919191',             bg = '#fafafa' })
  hi('TelescopePromptNormal',   { fg = '#2e3436',          bg = '#fafafa' })
  hi('TelescopePromptBorder',   { fg = '#919191',             bg = '#fafafa' })
  hi('TelescopePromptPrefix',   { fg = '#3584e4',             bg = '#fafafa' })
  hi('TelescopePromptCounter',  { fg = '#2e3436',  bg = '#fafafa' })
  hi('TelescopePromptTitle',    { fg = '#fafafa',             bg = '#3584e4' })
  hi('TelescopePreviewTitle',   { fg = '#fafafa',             bg = '#2e3436' })
  hi('TelescopeResultsTitle',   { fg = '#fafafa',             bg = '#2ec27e' })
  hi('TelescopeSelection',      { fg = '#2e3436',          bg = '#f5f5f5' })
  hi('TelescopeSelectionCaret', { fg = '#3584e4',             bg = '#f5f5f5' })
  hi('TelescopeMatching',       { fg = '#3584e4',             bold = true })

  -- mini.pick
  hi('MiniPickNormal',         { fg = '#2e3436',          bg = '#fafafa' })
  hi('MiniPickBorder',         { fg = '#919191',             bg = '#fafafa' })
  hi('MiniPickPrompt',   { fg = '#2e3436',          bg = '#fafafa' })
  hi('MiniPickPromptPrefix',   { fg = '#3584e4',             bg = '#fafafa' })
  hi('MiniPickBorderText',    { fg = '#fafafa',             bg = '#3584e4' })
  hi('MiniPickMatchCurrent',      { fg = '#2e3436',          bg = '#f5f5f5' })
  hi('MiniPickPromptCaret', { fg = '#3584e4',             bg = '#f5f5f5' })
  hi('MiniPickMatchRanges',       { fg = '#3584e4',             bold = true })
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
