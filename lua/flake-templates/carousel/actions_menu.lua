local M = {}

--- Open the action submenu below the selected card.
--- @param template table The selected template
--- @param card_position table { col, row } of the selected card
--- @param card_width number Width of the card
--- @param card_height number Height of the card
--- @param on_action fun(action: string) Callback with "apply", "edit", or "delete"
--- @param on_dismiss fun() Callback when menu is closed without selection
function M.open(template, card_position, card_width, card_height, on_action, on_dismiss)
	local actions = { "  Apply", "  Edit" }
	local action_keys = { "apply", "edit" }

	-- Only allow delete for user templates
	if template.source == "user" then
		table.insert(actions, "  Delete")
		table.insert(action_keys, "delete")
	end

	local menu_width = 14
	local menu_height = #actions

	local buf = vim.api.nvim_create_buf(false, true)
	vim.bo[buf].buftype = "nofile"
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, actions)
	vim.bo[buf].modifiable = false

	-- Position below center of the selected card
	local col = card_position.col + math.floor((card_width - menu_width) / 2)
	local row = card_position.row + card_height + 2 -- +2 for card border

	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		width = menu_width,
		height = menu_height,
		col = col,
		row = row,
		style = "minimal",
		border = "rounded",
		focusable = true,
		zindex = 60,
		title = { { " Action ", "FlakeCarouselTitle" } },
		title_pos = "center",
	})

	vim.wo[win].cursorline = true
	vim.api.nvim_set_option_value(
		"winhighlight",
		"Normal:FlakeCarouselAction,FloatBorder:FlakeCarouselActionBorder,CursorLine:FlakeCarouselActionSelected",
		{ win = win }
	)

	-- Cursor starts on first line (Apply) for happy path
	vim.api.nvim_win_set_cursor(win, { 1, 0 })

	local closed = false

	local function close_menu()
		if closed then
			return
		end
		closed = true
		if vim.api.nvim_win_is_valid(win) then
			vim.api.nvim_win_close(win, true)
		end
		if vim.api.nvim_buf_is_valid(buf) then
			vim.api.nvim_buf_delete(buf, { force = true })
		end
	end

	local function select_action()
		local line = vim.api.nvim_win_get_cursor(win)[1]
		local action = action_keys[line]
		close_menu()
		if action then
			on_action(action)
		end
	end

	local function dismiss()
		close_menu()
		on_dismiss()
	end

	local opts = { buffer = buf, noremap = true, silent = true }
	vim.keymap.set("n", "<CR>", select_action, opts)
	vim.keymap.set("n", "q", dismiss, opts)
	vim.keymap.set("n", "<Esc>", dismiss, opts)
end

return M
