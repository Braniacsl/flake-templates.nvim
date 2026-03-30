local config = require("flake-templates.config")
local templates = require("flake-templates.templates")
local metadata = require("flake-templates.metadata")
local carousel = require("flake-templates.carousel")

local M = {}

--- Apply a template to project
function M._do_apply(template)
	local content, err = templates.load_content(template)
	if not content then
		vim.notify("flake-templates: " .. err, vim.log.levels.ERROR)
		return
	end

	local target = vim.fn.getcwd() .. "/flake.nix"

	local function write_and_open()
		local f = io.open(target, "w")
		if not f then
			vim.notify("flake-templates: failed to write " .. target, vim.log.levels.ERROR)
			return
		end
		f:write(content)
		f:close()
		vim.notify("flake-templates: created " .. target)

		if config.get().open_after_apply then
			vim.cmd("edit " .. vim.fn.fnameescape(target))
		end
	end

	if vim.fn.filereadable(target) == 1 then
		vim.ui.select({ "Yes", "No" }, {
			prompt = "flake.nix already exists. Overwrite?",
		}, function(choice)
			if choice == "Yes" then
				write_and_open()
			else
				vim.notify("flake-templates: aborted")
			end
		end)
	else
		write_and_open()
	end
end

--- Edit a template
--- Forks bundled to user space if editing bundled
function M._do_edit(template)
	local path

	if template.source == "bundled" then
		local ok, err = templates.fork_to_user(template)
		if not ok then
			vim.notify("flake-templates: " .. err, vim.log.levels.ERROR)
			return
		end
		vim.notify("flake-templates: copied bundled template '" .. template.name .. "' to user space")
		local cfg = config.get()
		path = cfg.user_templates_path .. "/templates/" .. template.file
	else
		path = templates.template_path(template)
	end

	vim.cmd("edit " .. vim.fn.fnameescape(path))

	local bufnr = vim.api.nvim_get_current_buf()
	vim.api.nvim_create_autocmd("BufWritePost", {
		buffer = bufnr,
		once = true,
		callback = function()
			metadata.update(template.name, { modified = os.date("%Y-%m-%d") })
		end,
	})
end

--- Delete a user template
function M._do_delete(template)
	if template.source ~= "user" then
		vim.notify("flake-templates: can only delete user templates", vim.log.levels.WARN)
		return
	end

	vim.ui.select({ "Yes", "No" }, {
		prompt = "Delete template '" .. template.name .. "'? This cannot be undone.",
	}, function(confirm)
		if confirm == "Yes" then
			local ok, err = templates.delete(template.name)
			if ok then
				vim.notify("flake-templates: deleted '" .. template.name .. "'")
			else
				vim.notify("flake-templates: " .. err, vim.log.levels.ERROR)
			end
		end
	end)
end

--- Browse templates via carousel and dispatch the selected action
function M.apply()
	local all = templates.list_all()
	if #all == 0 then
		vim.notify("flake-templates: no templates available", vim.log.levels.WARN)
		return
	end

	carousel.open(all, {}, function(template, action)
		if not template then
			return
		end
		if action == "apply" then
			M._do_apply(template)
		elseif action == "edit" then
			M._do_edit(template)
		elseif action == "delete" then
			M._do_delete(template)
		end
	end)
end

--- Create a new user template via buffer
function M.create()
	vim.ui.input({ prompt = "Template name: " }, function(name)
		if not name or name == "" then
			return
		end
		local safe_name = name:gsub("[^%w%-_]", "-"):lower()

		vim.ui.input({ prompt = "Description: " }, function(description)
			description = description or ""

			vim.ui.input({ prompt = "Language: " }, function(language)
				language = language or "generic"

				local cfg = config.get()
				local templates_dir = cfg.user_templates_path .. "/templates"
				vim.fn.mkdir(templates_dir, "p")

				local filepath = templates_dir .. "/" .. safe_name .. ".nix"
				local bufnr = vim.api.nvim_create_buf(true, false)
				vim.api.nvim_buf_set_name(bufnr, filepath)
				vim.api.nvim_set_current_buf(bufnr)
				vim.bo[bufnr].filetype = "nix"

				vim.api.nvim_create_autocmd("BufWriteCmd", {
					buffer = bufnr,
					once = true,
					callback = function()
						local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
						local content = table.concat(lines, "\n") .. "\n"

						local f = io.open(filepath, "w")
						if not f then
							vim.notify("flake-templates: failed to write " .. filepath, vim.log.levels.ERROR)
							return
						end
						f:write(content)
						f:close()

						local today = os.date("%Y-%m-%d")
						metadata.add({
							name = safe_name,
							description = description,
							language = language,
							file = safe_name .. ".nix",
							created = today,
							modified = today,
						})

						vim.bo[bufnr].modified = false
						vim.notify("flake-templates: saved template '" .. safe_name .. "'")
					end,
				})

				vim.notify("flake-templates: write your template, then :w to save as '" .. safe_name .. "'")
			end)
		end)
	end)
end

--- Edit an existing template (standalone command)
function M.edit()
	local all = templates.list_all()
	if #all == 0 then
		vim.notify("flake-templates: no templates available", vim.log.levels.WARN)
		return
	end

	carousel.open(all, {}, function(template, _)
		if not template then
			return
		end
		M._do_edit(template)
	end)
end

--- Save current project's flake.nix as a reusable template
function M.save_as_template()
	local source = vim.fn.getcwd() .. "/flake.nix"
	if vim.fn.filereadable(source) ~= 1 then
		vim.notify("flake-templates: no flake.nix found in current directory", vim.log.levels.ERROR)
		return
	end

	local f = io.open(source, "r")
	if not f then
		vim.notify("flake-templates: could not read " .. source, vim.log.levels.ERROR)
		return
	end
	local content = f:read("*a")
	f:close()

	vim.ui.input({ prompt = "Template name: " }, function(name)
		if not name or name == "" then
			return
		end
		local safe_name = name:gsub("[^%w%-_]", "-"):lower()

		vim.ui.input({ prompt = "Description: " }, function(description)
			description = description or ""

			vim.ui.input({ prompt = "Language: " }, function(language)
				language = language or "generic"

				local ok, err = templates.save(safe_name, description, language, content)
				if ok then
					vim.notify("flake-templates: saved template '" .. safe_name .. "'")
				else
					vim.notify("flake-templates: " .. err, vim.log.levels.ERROR)
				end
			end)
		end)
	end)
end

--- Delete a user template (standalone command)
function M.delete()
	local user_templates = templates.list_user()
	if #user_templates == 0 then
		vim.notify("flake-templates: no user templates to delete", vim.log.levels.WARN)
		return
	end

	vim.ui.select(user_templates, {
		prompt = "Delete template",
		format_item = function(t)
			return t.name .. " — " .. t.description
		end,
	}, function(choice)
		if not choice then
			return
		end
		M._do_delete(choice)
	end)
end

return M
