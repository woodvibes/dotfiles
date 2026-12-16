local M = {}

local GROUP = "agent-chat"

--- Agent comments seen on last scan
--- @type table<integer, table<string, boolean>>
local seen = {}

M.config = { enabled = false, log_path = vim.fn.stdpath("log") .. "/agent-chat.log" }

--- @class agent-chat.Event
--- @field instance string nvim instance socket path
--- @field pid integer
--- @field buf integer
--- @field bufname string
--- @field buftype string
--- @field cwd string
--- @field gitroot string
--- @field line integer
--- @field message string
--- @field time string

--- @param buf integer
--- @param line integer
--- @param message string
--- @return agent-chat.Event
local function build_event(buf, line, message)
	return {
		instance = vim.v.servername,
		pid = vim.fn.getpid(),
		buf = buf,
		bufname = vim.api.nvim_buf_get_name(buf),
		buftype = vim.bo[buf].buftype,
		cwd = vim.fn.getcwd(),
		gitroot = vim.fs.root(buf, ".git"),
		line = line,
		message = message,
		time = os.date("!%Y-%m-%dT%H:%M:%SZ"),
	}
end

--- parse agent comment
--- @param line string
--- @return string?
local function parse_comment(line)
	local start = line:lower():find("%f[%w_]agent:%s*%S")
	if start then
		return vim.trim(line:sub(start + #"agent:"))
	end
end

--- @param buf integer
local function preload_cache(buf)
	local cache = {}
	for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
		local comment = parse_comment(line)
		if comment then
			cache[comment] = true
		end
	end
	seen[buf] = cache
end

--- @param buf integer
local function scan(buf)
	local previous = seen[buf] or {}
	local current = {}
	local events = {}

	for i, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
		local comment = parse_comment(line)
		if comment then
			if not previous[comment] and not current[comment] then
				table.insert(events, vim.json.encode(build_event(buf, i, comment)))
			end
			current[comment] = true
		end
	end

	seen[buf] = current

	if #events > 0 then
		local ok, err = pcall(vim.fn.writefile, events, M.config.log_path, "a")
		if not ok then
			vim.notify("failed to log agent chat comments: " .. err, vim.log.levels.ERROR)
		end
	end
end

function M.enable()
	local group = vim.api.nvim_create_augroup(GROUP, { clear = true })

	vim.api.nvim_create_autocmd({ "BufReadPost" }, {
		desc = "Load stale `agent: ` comments on buffer read",
		group = group,
		callback = function(args)
			preload_cache(args.buf)
		end,
	})

	-- buffers that were never read (nofile, new files) get their baseline here
	vim.api.nvim_create_autocmd({ "InsertEnter" }, {
		desc = "Load stale `agent:` comments in unread buffers",
		group = group,
		callback = function(args)
			if not seen[args.buf] then
				preload_cache(args.buf)
			end
		end,
	})

	vim.api.nvim_create_autocmd({ "InsertLeave" }, {
		desc = "Log new `agent:` comments",
		group = group,
		callback = function(args)
			scan(args.buf)
		end,
	})

	vim.api.nvim_create_autocmd({ "BufWipeout" }, {
		desc = "Clear buffer cache entries",
		group = group,
		callback = function(args)
			seen[args.buf] = nil
		end,
	})

	vim.fn.mkdir(vim.fs.dirname(M.config.log_path), "p")

	M.config.enabled = true
end

function M.disable()
	vim.api.nvim_create_augroup(GROUP, { clear = true })
	M.config.enabled = false
end

function M.toggle()
	if M.config.enabled then
		M.disable()
	else
		M.enable()
	end
end

--- @class agent-chat.Config
--- @field enabled? boolean start logging immediately
--- @field log_path? string file new `agent:` comments are appended to

--- @param opts? agent-chat.Config
function M.setup(opts)
	M.config = vim.tbl_deep_extend("force", M.config, opts or {})
	if M.config.enabled then
		M.enable()
	end
end

return M
