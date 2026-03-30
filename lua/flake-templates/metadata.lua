local config = require("flake-templates.config")

local M = {}

local function metadata_path()
	return config.get().user_templates_path .. "/templates.json"
end

function M.read()
	local path = metadata_path()
	local f = io.open(path, "r")
	if not f then
		return { version = 1, templates = {} }
	end
	local content = f:read("*a")
	f:close()
	local ok, data = pcall(vim.json.decode, content)
	if not ok or type(data) ~= "table" then
		return { version = 1, templates = {} }
	end
	data.version = data.version or 1
	data.templates = data.templates or {}
	return data
end

function M.write(data)
	local dir = config.get().user_templates_path
	vim.fn.mkdir(dir, "p")
	local path = metadata_path()
	local f = io.open(path, "w")
	if not f then
		vim.notify("flake-templates: failed to write " .. path, vim.log.levels.ERROR)
		return false
	end
	f:write(vim.json.encode(data))
	f:close()
	return true
end

function M.add(entry)
	local data = M.read()
	-- Remove existing entry with same name
	data.templates = vim.tbl_filter(function(t)
		return t.name ~= entry.name
	end, data.templates)
	table.insert(data.templates, entry)
	return M.write(data)
end

function M.remove(name)
	local data = M.read()
	data.templates = vim.tbl_filter(function(t)
		return t.name ~= name
	end, data.templates)
	return M.write(data)
end

function M.update(name, fields)
	local data = M.read()
	for _, t in ipairs(data.templates) do
		if t.name == name then
			for k, v in pairs(fields) do
				t[k] = v
			end
			break
		end
	end
	return M.write(data)
end

function M.find(name)
	local data = M.read()
	for _, t in ipairs(data.templates) do
		if t.name == name then
			return t
		end
	end
	return nil
end

return M
