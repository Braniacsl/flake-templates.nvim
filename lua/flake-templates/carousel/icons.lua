-- Nerd Font icons by language
-- Using vim.fn.nr2char to ensure codepoints survive file encoding
local function icon(codepoint)
	return vim.fn.nr2char(codepoint)
end

local M = {}

M.map = {
	rust = { icon = icon(0xe7a8), hl = "FlakeCarouselIcon" },
	python = { icon = icon(0xe73c), hl = "FlakeCarouselIcon" },
	["c/c++"] = { icon = icon(0xe61e), hl = "FlakeCarouselIcon" },
	java = { icon = icon(0xe738), hl = "FlakeCarouselIcon" },
	haskell = { icon = icon(0xe777), hl = "FlakeCarouselIcon" },
	node = { icon = icon(0xe718), hl = "FlakeCarouselIcon" },
	generic = { icon = icon(0xf313), hl = "FlakeCarouselIcon" },
}

function M.get(language)
	return M.map[language] or M.map.generic
end

return M
