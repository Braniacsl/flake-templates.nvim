-- Minimal Neovim config for testing flake-templates.nvim
-- Usage: nvim --clean -u test-init.lua

-- Add the plugin to runtimepath (current directory)
vim.opt.runtimepath:prepend(".")

-- Set up the plugin with defaults
require("flake-templates").setup({
	-- Override user_templates_path to a local test dir so we don't pollute real config
	user_templates_path = vim.fn.getcwd() .. "/.test-data",
})

-- Basic settings for a usable test session
vim.opt.number = true
vim.opt.termguicolors = true
