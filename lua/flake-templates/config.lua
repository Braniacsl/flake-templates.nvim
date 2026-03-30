local M = {}

M.defaults = {
	user_templates_path = vim.fn.expand("~/.config/flake-templates"),
	open_after_apply = true,
	carousel = {
		min_card_width = 30,
		max_visible = 3,
	},
}

M.options = {}

function M.setup(opts)
	M.options = vim.tbl_deep_extend("force", {}, M.defaults, opts or {})
end

function M.get()
	return M.options
end

return M
