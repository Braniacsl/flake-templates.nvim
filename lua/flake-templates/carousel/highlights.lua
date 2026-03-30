local M = {}

M._did_setup = false

function M.setup()
	if M._did_setup then
		return
	end
	M._did_setup = true

	local groups = {
		-- Selected card
		FlakeCarouselSelected = { link = "NormalFloat" },
		FlakeCarouselSelectedBorder = { link = "FloatBorder" },

		-- Unselected cards (dimmed)
		FlakeCarouselDim = { link = "Comment" },
		FlakeCarouselDimBorder = { link = "Comment" },

		-- Card content
		FlakeCarouselTitle = { link = "Title" },
		FlakeCarouselIcon = { link = "Special" },
		FlakeCarouselDesc = { link = "Comment" },
		FlakeCarouselDate = { link = "Number" },
		FlakeCarouselSource = { link = "Keyword" },

		-- Status bar
		FlakeCarouselStatusBar = { link = "StatusLine" },
		FlakeCarouselStatusKey = { link = "Special" },

		-- Action menu
		FlakeCarouselAction = { link = "NormalFloat" },
		FlakeCarouselActionBorder = { link = "FloatBorder" },
		FlakeCarouselActionSelected = { link = "CursorLine" },
	}

	for name, def in pairs(groups) do
		vim.api.nvim_set_hl(0, name, vim.tbl_extend("keep", { default = true }, def))
	end
end

return M
