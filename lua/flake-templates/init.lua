local M = {}

function M.setup(opts)
	local config = require("flake-templates.config")
	config.setup(opts)

	-- Register commands
	local actions = require("flake-templates.actions")

	vim.api.nvim_create_user_command("FlakeTemplate", function()
		actions.apply()
	end, { desc = "Browse flake template menu" })

	vim.api.nvim_create_user_command("FlakeTemplateNew", function()
		actions.create()
	end, { desc = "Create a new flake template" })

	vim.api.nvim_create_user_command("FlakeTemplateEdit", function()
		actions.edit()
	end, { desc = "Edit an existing flake template" })

	vim.api.nvim_create_user_command("FlakeTemplateSave", function()
		actions.save_as_template()
	end, { desc = "Save current flake as a reusable template" })

	vim.api.nvim_create_user_command("FlakeTemplateDelete", function()
		actions.delete()
	end, { desc = "Delete a user template" })
end

return M
