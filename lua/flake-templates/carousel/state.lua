local M = {}

function M.new(templates)
	return {
		templates = templates,
		selected = 1,
	}
end

function M.move_left(state)
	state.selected = math.max(1, state.selected - 1)
end

function M.move_right(state)
	state.selected = math.min(#state.templates, state.selected + 1)
end

--- Compute the first visible template index, clamped to list bounds.
--- Selected starts at the left, moves to center as you scroll,
--- stays centered in the middle, then shifts right at the end.
local function first_visible(state, layout)
	local n = #state.templates
	local nv = layout.num_visible
	local center = layout.center_index

	-- Ideal: selected at center slot → start = selected - (center - 1)
	local start_idx = state.selected - (center - 1)

	-- Clamp: never start before 1
	start_idx = math.max(1, start_idx)

	-- Clamp: never show past the end
	start_idx = math.min(start_idx, math.max(1, n - nv + 1))

	return start_idx
end

--- Compute a snapshot of the visible window: start index, selected slot,
--- and a helper to get the template at each slot. Computes first_visible once.
function M.visible_window(state, layout)
	local start_idx = first_visible(state, layout)
	local n = #state.templates

	return {
		start_idx = start_idx,
		selected_slot = state.selected - start_idx + 1,
		template_at = function(slot)
			local idx = start_idx + slot - 1
			if idx < 1 or idx > n then
				return nil
			end
			return state.templates[idx]
		end,
	}
end

return M
