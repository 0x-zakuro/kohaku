return {
	{
		"nyoom-engineering/oxocarbon.nvim",
		build = false,
		lazy = false,
		priority = 1000,
		config = function()
			vim.api.nvim_create_autocmd("ColorScheme", {
				pattern = "oxocarbon",
				callback = function()
					for _, g in ipairs({
						"Normal", "NormalNC", "NormalFloat", "SignColumn", "LineNr", "EndOfBuffer", "FoldColumn",
						"FloatBorder", "FloatTitle", "WinSeparator", "StatusLine", "StatusLineNC",
						"SnacksPicker", "SnacksPickerBorder", "SnacksPickerTitle",
						"SnacksPickerList", "SnacksPickerInput", "SnacksPickerInputBorder",
						"SnacksPickerBox", "SnacksPickerBoxBorder", "SnacksPickerBoxTitle",
					}) do
						vim.cmd("hi " .. g .. " guibg=NONE ctermbg=NONE")
					end
					vim.api.nvim_set_hl(0, "SnacksPickerPathHidden", { fg = "#a8a8a8" })
					vim.api.nvim_set_hl(0, "SnacksPickerPathIgnored", { fg = "#8a8a8a" })
				end,
			})
		end,
	},
	{
		"LazyVim/LazyVim",
		opts = {
			colorscheme = "oxocarbon",
		},
	},
	{
		"nvim-lualine/lualine.nvim",
		enabled = false,
	},
	{
		"folke/snacks.nvim",
		opts = {
			picker = {
				sources = {
					explorer = {
						layout = {
							preset = "sidebar",
							preview = false,
							hidden = { "input" },
							layout = {
								backdrop = false,
								width = 30,
								min_width = 30,
								height = 0,
								position = "left",
								border = "none",
								box = "vertical",
								{ win = "input", height = 1, border = "solid", title = "{title} {live} {flags}", title_pos = "center" },
								{ win = "list", border = "none" },
							},
						},
					},
				},
			},
		},
	},
}