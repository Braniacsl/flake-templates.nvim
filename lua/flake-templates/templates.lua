local config = require("flake-templates.config")
local metadata = require("flake-templates.metadata")

local M = {}

--- Get the root path of the plugin
function M.plugin_root()
	local source = debug.getinfo(1, "S").source:sub(2)
	return vim.fn.fnamemodify(source, ":h:h:h")
end

--- Bundled template metadata
M.bundled = {
	{
		name = "rust",
		description = "Rust via rust-overlay with rust-analyzer and rust-src",
		language = "rust",
		file = "rust.nix",
		source = "bundled",
	},
	{
		name = "python",
		description = "Python with nix-managed packages, pyright, and ruff",
		language = "python",
		file = "python.nix",
		source = "bundled",
	},
	{
		name = "python-uv",
		description = "Python with uv for pyproject.toml-based workflows",
		language = "python",
		file = "python-uv.nix",
		source = "bundled",
	},
	{
		name = "c-cpp",
		description = "C/C++ with gcc, valgrind, and clangd",
		language = "c/c++",
		file = "c-cpp.nix",
		source = "bundled",
	},
	{
		name = "java",
		description = "Java 21 with maven and jdt-language-server",
		language = "java",
		file = "java.nix",
		source = "bundled",
	},
	{
		name = "node",
		description = "Node/TypeScript with typescript-language-server and prettier",
		language = "node",
		file = "node.nix",
		source = "bundled",
	},
	{
		name = "julia",
		description = "Julia with JULIA_NUM_THREADS=auto",
		language = "julia",
		file = "julia.nix",
		source = "bundled",
	},
	{
		name = "jupyter",
		description = "Jupyter with Python kernel, pyright, and common data science packages",
		language = "python",
		file = "jupyter.nix",
		source = "bundled",
	},
	{
		name = "minimal",
		description = "Minimal empty devShell placeholder",
		language = "generic",
		file = "minimal.nix",
		source = "bundled",
	},
}

--- List user templates from metadata.json
function M.list_user()
	local data = metadata.read()
	local result = {}
	for _, t in ipairs(data.templates) do
		local entry = vim.tbl_extend("force", t, { source = "user" })
		table.insert(result, entry)
	end
	return result
end

--- List all templates (user first, then bundled; user overrides bundled by name)
function M.list_all()
	local user = M.list_user()
	local user_names = {}
	for _, t in ipairs(user) do
		user_names[t.name] = true
	end

	local all = {}
	for _, t in ipairs(user) do
		table.insert(all, t)
	end
	for _, t in ipairs(M.bundled) do
		if not user_names[t.name] then
			table.insert(all, t)
		end
	end
	return all
end

--- Get the file path for a template
function M.template_path(template)
	if template.source == "bundled" then
		return M.plugin_root() .. "/templates/" .. template.file
	else
		return config.get().user_templates_path .. "/templates/" .. template.file
	end
end

--- Read template file content
function M.load_content(template)
	local path = M.template_path(template)
	local f = io.open(path, "r")
	if not f then
		return nil, "Could not read template file: " .. path
	end
	local content = f:read("*a")
	f:close()
	return content
end

--- Save content as a user template
function M.save(name, description, language, content)
	local cfg = config.get()
	local templates_dir = cfg.user_templates_path .. "/templates"
	vim.fn.mkdir(templates_dir, "p")

	local filename = name .. ".nix"
	local path = templates_dir .. "/" .. filename

	local f = io.open(path, "w")
	if not f then
		return false, "Could not write to " .. path
	end
	f:write(content)
	f:close()

	local today = os.date("%Y-%m-%d")
	metadata.add({
		name = name,
		description = description or "",
		language = language or "generic",
		file = filename,
		created = today,
		modified = today,
	})

	return true
end

--- Fork a bundled template to user space
function M.fork_to_user(template)
	local content, err = M.load_content(template)
	if not content then
		return false, err
	end
	return M.save(template.name, template.description, template.language, content)
end

--- Delete a user template
function M.delete(name)
	local entry = metadata.find(name)
	if not entry then
		return false, "Template not found: " .. name
	end

	local path = config.get().user_templates_path .. "/templates/" .. entry.file
	os.remove(path)
	metadata.remove(name)
	return true
end

return M
