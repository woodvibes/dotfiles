local M = {}

--- @class ggit.Commit
--- @field sha string
--- @field message string

--- @class ggit.Opts
--- @field cwd? string directory to run git in (default: git root of the current buffer)

--- @param opts? ggit.Opts
--- @return string
local function resolve_cwd(opts)
	if opts and opts.cwd then
		return opts.cwd
	end
	return vim.fs.root(0, ".git") or assert(vim.uv.cwd())
end

--- @param output string
--- @return string[]
local function split_lines(output)
	return vim.split(output, "\n", { trimempty = true })
end

--- @param output string
--- @return ggit.Commit[]
local function parse_commits(output)
	local commits = {}
	for _, line in ipairs(split_lines(output)) do
		local sha, msg = line:match("^(%S+) (.*)$")
		if sha then
			table.insert(commits, { sha = sha, message = msg })
		end
	end
	return commits
end

--- Runs cmd synchronously, or asynchronously when a callback is given.
--- Sync errors are raised with error(); async errors are passed to the callback.
--- @param cmd string[]
--- @param opts? ggit.Opts
--- @param parse fun(stdout: string): any
--- @param callback? fun(err: string?, result: any?)
--- @return any?
local function run(cmd, opts, parse, callback)
	local function handle(obj)
		if obj.code ~= 0 then
			return ("`%s` failed: %s"):format(table.concat(cmd, " "), vim.trim(obj.stderr or ""))
		end
		return nil, parse(obj.stdout)
	end

	local sys_opts = { text = true, cwd = resolve_cwd(opts) }

	if callback then
		vim.system(cmd, sys_opts, function(obj)
			vim.schedule(function()
				callback(handle(obj))
			end)
		end)
		return
	end

	local err, result = handle(vim.system(cmd, sys_opts):wait())
	if err then
		error(err)
	end
	return result
end

--- @class ggit.LogOpts: ggit.Opts
--- @field number? integer max number of commits

--- Calls git log and returns a list of commits
--- @overload fun(opts?: ggit.LogOpts): ggit.Commit[]
--- @overload fun(opts: ggit.LogOpts?, callback: fun(err: string?, commits: ggit.Commit[]?))
--- @param opts? ggit.LogOpts
--- @param callback? fun(err: string?, commits: ggit.Commit[]?)
--- @return ggit.Commit[]?
function M.log(opts, callback)
	opts = opts or {}

	local cmd = { "git", "log", "--no-color", "--format=%h %s" }
	if opts.number then
		table.insert(cmd, "-n")
		table.insert(cmd, tostring(opts.number))
	end

	return run(cmd, opts, parse_commits, callback)
end

--- Calls git diff and returns the filepaths changed between two revisions
--- @overload fun(rev1: string, rev2: string, opts?: ggit.Opts): string[]
--- @overload fun(rev1: string, rev2: string, opts: ggit.Opts?, callback: fun(err: string?, filepaths: string[]?))
--- @param rev1 string
--- @param rev2 string
--- @param opts? ggit.Opts
--- @param callback? fun(err: string?, filepaths: string[]?)
--- @return string[]?
function M.diff(rev1, rev2, opts, callback)
	-- TODO: generalize this so that the callback
	-- can handle diff objects instead of names
	local cmd = { "git", "diff", "--name-only", rev1 .. ".." .. rev2 }
	return run(cmd, opts, split_lines, callback)
end

--- Calls git show and returns the raw output
--- @overload fun(ref: string, opts?: ggit.Opts): string
--- @overload fun(ref: string, opts: ggit.Opts?, callback: fun(err: string?, out: string?))
--- @param ref string
--- @param opts? ggit.Opts
--- @param callback? fun(err: string?, out: string?)
--- @return string?
function M.show(ref, opts, callback)
	return run({ "git", "show", ref }, opts, function(out)
		return out
	end, callback)
end

return M
