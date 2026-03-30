local config = require("flake-templates.config")

local M = {}

--- Compute carousel layout from terminal dimensions.
--- Returns a table with card positions, sizes, and counts.
function M.compute()
	local cfg = config.get().carousel or {}
	local min_card_width = cfg.min_card_width or 30
	local max_visible = cfg.max_visible or 3

	local editor_width = vim.o.columns
	local editor_height = vim.o.lines

	local outer_margin = math.max(6, math.floor(editor_width * 0.08))
	local gap = 3
	local available_width = editor_width - (2 * outer_margin)

	-- Determine how many cards fit
	local num_visible = max_visible
	local card_width

	while num_visible >= 3 do
		card_width = math.floor((available_width - (num_visible - 1) * gap) / num_visible)
		if card_width >= min_card_width then
			break
		end
		num_visible = num_visible - 1
	end

	-- If even 3 cards don't fit, signal fallback
	if num_visible < 3 or card_width < min_card_width then
		return nil
	end

	-- Vertical sizing
	local header_lines = 2 -- icon+name + blank separator
	local footer_lines = 3 -- blank separator + description + date
	local chrome = header_lines + footer_lines
	local max_card_height = math.floor(editor_height * 0.65)
	local preview_lines = math.max(6, max_card_height - chrome - 2) -- -2 for border
	local card_height = preview_lines + chrome

	-- Center the cards vertically
	local total_height = card_height + 2 -- +2 for border
	local top_row = math.max(1, math.floor((editor_height - total_height - 2) / 2)) -- -2 for status bar

	-- Center the cards horizontally
	local total_width = num_visible * card_width + (num_visible - 1) * gap
	local left_col = math.max(0, math.floor((editor_width - total_width) / 2))

	-- Compute position for each slot
	local positions = {}
	for i = 1, num_visible do
		positions[i] = {
			col = left_col + (i - 1) * (card_width + gap),
			row = top_row,
		}
	end

	local center_index = math.ceil(num_visible / 2)

	-- Status bar: align with card group (from first card to last card, including borders)
	local visual_left = positions[1].col - 1 -- left border of first card
	local visual_right = positions[num_visible].col + card_width -- right border of last card
	local status_width = math.min(visual_right - visual_left + 1, editor_width - 2)
	local status_col = math.max(0, visual_left)

	return {
		num_visible = num_visible,
		card_width = card_width,
		card_height = card_height,
		preview_lines = preview_lines,
		center_index = center_index,
		positions = positions,
		-- For the status bar
		status_row = top_row + card_height + 2, -- below cards + border
		status_col = status_col,
		status_width = status_width,
	}
end

return M
