local icons = require("flake-templates.carousel.icons")
local templates_mod = require("flake-templates.templates")

local M = {}

--- Truncate a string to fit width, adding … if truncated.
local function truncate(str, width)
	if vim.fn.strdisplaywidth(str) <= width then
		return str
	end
	local nchars = vim.fn.strchars(str)
	while vim.fn.strdisplaywidth(str) > width - 1 and nchars > 0 do
		nchars = nchars - 1
		str = vim.fn.strcharpart(str, 0, nchars)
	end
	return str .. "…"
end

--- Build the frame buffer lines (header + blank preview area + footer).
local function build_frame_lines(template, layout)
	local lines = {}
	local inner_width = layout.card_width - 2

	-- Line 1: icon + name
	local icon_info = icons.get(template.language)
	local header = "  " .. icon_info.icon .. "  " .. template.name
	table.insert(lines, truncate(header, inner_width))

	-- Line 2: blank separator
	table.insert(lines, "")

	-- Blank lines for preview area (the preview window overlays this)
	for _ = 1, layout.preview_lines do
		table.insert(lines, "")
	end

	-- Blank separator
	table.insert(lines, "")

	-- Description
	local desc = template.description or ""
	table.insert(lines, "  " .. truncate(desc, inner_width - 2))

	-- Source + date
	local source_tag = template.source == "user" and "user" or "bundled"
	local date = template.modified or template.created or ""
	local footer = "  " .. source_tag
	if date ~= "" then
		footer = footer .. "  " .. date
	end
	table.insert(lines, truncate(footer, inner_width))

	return lines
end

--- Apply header/footer extmark highlights to the frame buffer.
local function apply_frame_highlights(buf, template, layout)
	local ns = vim.api.nvim_create_namespace("flake_carousel_card")
	local icon_info = icons.get(template.language)

	-- Highlight the icon on line 0
	pcall(vim.api.nvim_buf_set_extmark, buf, ns, 0, 2, {
		end_col = 2 + #icon_info.icon,
		hl_group = icon_info.hl,
	})

	-- Highlight the name on line 0
	local name_start = 2 + #icon_info.icon + 2
	pcall(vim.api.nvim_buf_set_extmark, buf, ns, 0, name_start, {
		end_col = name_start + #template.name,
		hl_group = "FlakeCarouselTitle",
	})

	-- Description line (header_lines + preview_lines + 1 for blank separator)
	local desc_line = 2 + layout.preview_lines + 1
	pcall(vim.api.nvim_buf_set_extmark, buf, ns, desc_line, 0, {
		end_row = desc_line + 1,
		hl_group = "FlakeCarouselDesc",
	})

	-- Footer line (source + date)
	local footer_line = desc_line + 1
	pcall(vim.api.nvim_buf_set_extmark, buf, ns, footer_line, 0, {
		end_row = footer_line + 1,
		hl_group = "FlakeCarouselDate",
	})
end

--- Create a preview buffer with full template content and nix treesitter.
local function create_preview_buf(template)
	local content = templates_mod.load_content(template)
	if not content then
		return nil
	end

	local buf = vim.api.nvim_create_buf(false, true)
	vim.bo[buf].buftype = "nofile"

	local content_lines = vim.split(content, "\n", { plain = true })
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, content_lines)

	-- Set filetype for native treesitter highlighting
	vim.bo[buf].filetype = "nix"
	vim.bo[buf].modifiable = false

	return buf
end

--- Render all visible card windows.
--- Each card = frame window (non-interactive) + preview window (scrollable when focused).
--- Returns a list of card entries.
function M.render(state_mod, state, layout)
	local cards = {}
	local window = state_mod.visible_window(state, layout)

	for slot = 1, layout.num_visible do
		local template = window.template_at(slot)
		local pos = layout.positions[slot]
		local is_selected = (slot == window.selected_slot)

		if template then
			-- Create frame buffer
			local frame_lines = build_frame_lines(template, layout)
			local frame_buf = vim.api.nvim_create_buf(false, true)
			vim.bo[frame_buf].buftype = "nofile"
			vim.api.nvim_buf_set_lines(frame_buf, 0, -1, false, frame_lines)
			vim.bo[frame_buf].modifiable = false

			apply_frame_highlights(frame_buf, template, layout)

			-- Create frame window
			local frame_win = vim.api.nvim_open_win(frame_buf, false, {
				relative = "editor",
				width = layout.card_width,
				height = layout.card_height,
				col = pos.col,
				row = pos.row,
				style = "minimal",
				border = is_selected and "double" or "rounded",
				focusable = false,
				zindex = is_selected and 45 or 40,
			})

			-- Apply frame window highlights
			if is_selected then
				vim.api.nvim_set_option_value(
					"winhighlight",
					"Normal:FlakeCarouselSelected,FloatBorder:FlakeCarouselSelectedBorder",
					{ win = frame_win }
				)
			else
				vim.api.nvim_set_option_value(
					"winhighlight",
					"Normal:FlakeCarouselDim,FloatBorder:FlakeCarouselDimBorder",
					{ win = frame_win }
				)
			end

			-- Create preview buffer + window (overlays the blank area in the frame)
			local preview_buf = create_preview_buf(template)
			local preview_win = nil

			if preview_buf then
				-- Position preview inside the card: below header (2 lines), inset by 1 col
				-- The frame window's content starts at pos.col+1 (inside border),
				-- and the preview sits at row offset 2 (after icon+name and blank line)
				preview_win = vim.api.nvim_open_win(preview_buf, false, {
					relative = "editor",
					width = layout.card_width - 2,
					height = layout.preview_lines,
					col = pos.col + 1, -- inside frame border
					row = pos.row + 3, -- frame border(1) + header(1) + blank(1)
					style = "minimal",
					border = "none",
					focusable = is_selected,
					zindex = (is_selected and 45 or 40) + 1, -- above the frame
				})

				-- Apply matching window highlights for dimming
				if is_selected then
					vim.api.nvim_set_option_value("winhighlight", "Normal:FlakeCarouselSelected", { win = preview_win })
				else
					vim.api.nvim_set_option_value("winhighlight", "Normal:FlakeCarouselDim", { win = preview_win })
				end

				-- Disable UI clutter in preview
				vim.wo[preview_win].number = false
				vim.wo[preview_win].relativenumber = false
				vim.wo[preview_win].signcolumn = "no"
				vim.wo[preview_win].cursorline = false
				vim.wo[preview_win].wrap = false
				vim.wo[preview_win].foldenable = true
			end

			table.insert(cards, {
				frame_buf = frame_buf,
				frame_win = frame_win,
				preview_buf = preview_buf,
				preview_win = preview_win,
				template = template,
				position = pos,
				is_selected = is_selected,
			})
		else
			-- Empty slot
			table.insert(cards, {
				frame_buf = nil,
				frame_win = nil,
				preview_buf = nil,
				preview_win = nil,
				template = nil,
			})
		end
	end

	return cards
end

--- Close all card windows and wipe buffers.
function M.close_all(cards)
	for _, card in ipairs(cards) do
		-- Close preview first (it's on top)
		if card.preview_win and vim.api.nvim_win_is_valid(card.preview_win) then
			vim.api.nvim_win_close(card.preview_win, true)
		end
		if card.preview_buf and vim.api.nvim_buf_is_valid(card.preview_buf) then
			vim.api.nvim_buf_delete(card.preview_buf, { force = true })
		end
		-- Then frame
		if card.frame_win and vim.api.nvim_win_is_valid(card.frame_win) then
			vim.api.nvim_win_close(card.frame_win, true)
		end
		if card.frame_buf and vim.api.nvim_buf_is_valid(card.frame_buf) then
			vim.api.nvim_buf_delete(card.frame_buf, { force = true })
		end
	end
end

return M
