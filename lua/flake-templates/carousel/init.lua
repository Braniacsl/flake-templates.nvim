local highlights = require("flake-templates.carousel.highlights")
local state_mod = require("flake-templates.carousel.state")
local layout_mod = require("flake-templates.carousel.layout")
local cards_mod = require("flake-templates.carousel.cards")
local actions_menu = require("flake-templates.carousel.actions_menu")

local M = {}

-- Active carousel instance state
M._state = nil
M._layout = nil
M._cards = {}
M._ctrl_buf = nil
M._ctrl_win = nil
M._on_select = nil
M._augroup = nil

--- Update the status bar text.
local function update_status_bar()
	if not M._ctrl_buf or not vim.api.nvim_buf_is_valid(M._ctrl_buf) then
		return
	end
	local state = M._state
	local total = #state.templates
	local current = state.selected
	local inner = string.format(
		"◀  h/← prev    l/→ next    <CR> select    <Tab> preview    q/Esc quit    %d / %d  ▶",
		current,
		total
	)

	-- Center the text within the status bar width
	local bar_width = M._layout and M._layout.status_width or 80
	local inner_len = vim.fn.strdisplaywidth(inner)
	local pad = math.max(0, math.floor((bar_width - inner_len) / 2))
	local text = string.rep(" ", pad) .. inner

	vim.bo[M._ctrl_buf].modifiable = true
	vim.api.nvim_buf_set_lines(M._ctrl_buf, 0, -1, false, { text })
	vim.bo[M._ctrl_buf].modifiable = false

	-- Highlight the key hints
	local ns = vim.api.nvim_create_namespace("flake_carousel_status")
	vim.api.nvim_buf_clear_namespace(M._ctrl_buf, ns, 0, -1)

	-- Highlight key bindings
	for _, key in ipairs({ "h/←", "l/→", "<CR>", "<Tab>", "q/Esc" }) do
		local start = text:find(key, 1, true)
		if start then
			pcall(vim.api.nvim_buf_set_extmark, M._ctrl_buf, ns, 0, start - 1, {
				end_col = start - 1 + #key,
				hl_group = "FlakeCarouselStatusKey",
			})
		end
	end

	-- Highlight the counter
	local counter = string.format("%d / %d", current, total)
	local counter_start = text:find(counter, 1, true)
	if counter_start then
		pcall(vim.api.nvim_buf_set_extmark, M._ctrl_buf, ns, 0, counter_start - 1, {
			end_col = counter_start - 1 + #counter,
			hl_group = "FlakeCarouselTitle",
		})
	end
end

--- Redraw all visible cards based on current state.
local function redraw()
	-- Close existing card windows
	cards_mod.close_all(M._cards)

	-- Render new cards
	M._cards = cards_mod.render(state_mod, M._state, M._layout)

	-- Update status bar
	update_status_bar()
end

--- Navigate left.
local function move_left()
	state_mod.move_left(M._state)
	redraw()
end

--- Navigate right.
local function move_right()
	state_mod.move_right(M._state)
	redraw()
end

--- Enter the selected card's preview window for scrolling/reading.
local function enter_preview()
	local selected_card = nil
	for _, card in ipairs(M._cards) do
		if card.is_selected and card.template then
			selected_card = card
			break
		end
	end

	if not selected_card or not selected_card.preview_win then
		return
	end

	local preview_win = selected_card.preview_win
	local preview_buf = selected_card.preview_buf

	if not vim.api.nvim_win_is_valid(preview_win) then
		return
	end

	-- Enter the preview window
	vim.api.nvim_set_current_win(preview_win)

	-- Return-to-carousel function
	local function exit_preview()
		vim.bo[preview_buf].modifiable = false
		if M._ctrl_win and vim.api.nvim_win_is_valid(M._ctrl_win) then
			vim.api.nvim_set_current_win(M._ctrl_win)
		end
	end

	-- Set up keymaps to return to carousel
	local preview_opts = { buffer = preview_buf, noremap = true, silent = true }
	vim.keymap.set("n", "<Esc>", exit_preview, preview_opts)
	vim.keymap.set("n", "<Tab>", exit_preview, preview_opts)
	vim.keymap.set("n", "q", exit_preview, preview_opts)
end

--- Open the action submenu for the selected template.
local function open_actions()
	-- Find the selected card
	local selected_card = nil
	for _, card in ipairs(M._cards) do
		if card.is_selected and card.template then
			selected_card = card
			break
		end
	end

	if not selected_card then
		return
	end

	actions_menu.open(
		selected_card.template,
		selected_card.position,
		M._layout.card_width,
		M._layout.card_height,
		function(action)
			-- Action selected — capture callback before close nils it
			local template = selected_card.template
			local callback = M._on_select
			M.close()
			if callback then
				callback(template, action)
			end
		end,
		function()
			-- Dismissed — refocus the controller window
			if M._ctrl_win and vim.api.nvim_win_is_valid(M._ctrl_win) then
				vim.api.nvim_set_current_win(M._ctrl_win)
			end
		end
	)
end

--- Set up keymaps on the controller buffer.
local function bind_keys()
	local opts = { buffer = M._ctrl_buf, noremap = true, silent = true }

	vim.keymap.set("n", "h", move_left, opts)
	vim.keymap.set("n", "l", move_right, opts)
	vim.keymap.set("n", "<Left>", move_left, opts)
	vim.keymap.set("n", "<Right>", move_right, opts)
	vim.keymap.set("n", "<CR>", open_actions, opts)
	vim.keymap.set("n", "<Tab>", enter_preview, opts)
	vim.keymap.set("n", "q", function()
		M.close()
	end, opts)
	vim.keymap.set("n", "<Esc>", function()
		M.close()
	end, opts)
end

--- Open the carousel.
--- @param templates table[] List of template objects
--- @param opts table Options (unused for now, reserved for future)
--- @param on_select fun(template: table, action: string) Callback
function M.open(templates, opts, on_select)
	-- Set up highlight groups
	highlights.setup()

	-- Compute layout
	local layout = layout_mod.compute()
	if not layout then
		-- Terminal too small — fall back to vim.ui.select
		vim.ui.select(templates, {
			prompt = (opts and opts.prompt) or "Select a template",
			format_item = function(t)
				local tag = t.source == "user" and "[user]" or "[bundled]"
				return string.format("%s %s — %s", tag, t.name, t.description)
			end,
		}, function(choice)
			if choice then
				on_select(choice, "apply")
			end
		end)
		return
	end

	-- Initialize state
	M._state = state_mod.new(templates)
	M._layout = layout
	M._on_select = on_select
	M._augroup = vim.api.nvim_create_augroup("FlakeCarousel", { clear = true })

	-- Create controller window (status bar)
	M._ctrl_buf = vim.api.nvim_create_buf(false, true)
	vim.bo[M._ctrl_buf].buftype = "nofile"

	M._ctrl_win = vim.api.nvim_open_win(M._ctrl_buf, true, {
		relative = "editor",
		width = layout.status_width,
		height = 1,
		col = layout.status_col,
		row = layout.status_row,
		style = "minimal",
		border = "none",
		focusable = true,
		zindex = 50,
	})

	vim.api.nvim_set_option_value("winhighlight", "Normal:FlakeCarouselStatusBar", { win = M._ctrl_win })
	vim.wo[M._ctrl_win].cursorline = false
	vim.wo[M._ctrl_win].number = false
	vim.wo[M._ctrl_win].relativenumber = false
	vim.wo[M._ctrl_win].signcolumn = "no"

	-- Bind keymaps
	bind_keys()

	-- Render cards
	redraw()

	-- Handle terminal resize
	vim.api.nvim_create_autocmd("VimResized", {
		group = M._augroup,
		callback = function()
			local new_layout = layout_mod.compute()
			if not new_layout then
				M.close()
				return
			end
			M._layout = new_layout

			-- Reposition controller
			if M._ctrl_win and vim.api.nvim_win_is_valid(M._ctrl_win) then
				vim.api.nvim_win_set_config(M._ctrl_win, {
					relative = "editor",
					width = new_layout.status_width,
					col = new_layout.status_col,
					row = new_layout.status_row,
				})
			end

			redraw()
		end,
	})

	-- Safety: if controller window is somehow closed, clean up everything
	vim.api.nvim_create_autocmd("WinClosed", {
		group = M._augroup,
		pattern = tostring(M._ctrl_win),
		once = true,
		callback = function()
			-- Defer to avoid issues with closing windows during WinClosed
			vim.schedule(function()
				M.close()
			end)
		end,
	})
end

--- Close the carousel and clean up all resources.
function M.close()
	-- Clear augroup first to prevent re-entrant WinClosed callbacks
	if M._augroup then
		vim.api.nvim_del_augroup_by_id(M._augroup)
		M._augroup = nil
	end

	-- Close card windows
	cards_mod.close_all(M._cards)
	M._cards = {}

	-- Close controller window
	if M._ctrl_win and vim.api.nvim_win_is_valid(M._ctrl_win) then
		vim.api.nvim_win_close(M._ctrl_win, true)
	end
	M._ctrl_win = nil

	if M._ctrl_buf and vim.api.nvim_buf_is_valid(M._ctrl_buf) then
		vim.api.nvim_buf_delete(M._ctrl_buf, { force = true })
	end
	M._ctrl_buf = nil

	M._state = nil
	M._layout = nil
	M._on_select = nil
end

return M
