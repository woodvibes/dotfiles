local ggit = require("ggit")

local M = {}

M.setup = function() end

local function resolve_file(rev, filepath)
	local ok, out = pcall(ggit.show, rev .. ":" .. filepath)
	return ok and out or ""
end

local function render_diffs(rev1, rev2, filepaths)
	for _, filepath in ipairs(filepaths) do
		local old = resolve_file(rev1, filepath)
		local new = resolve_file(rev2, filepath)

		local ft = vim.filetype.match({ filename = filepath })

		vim.cmd.tabnew()

		local function setup_buf(buf, rev, fp, output)
			vim.bo[buf].buftype = "nofile"
			vim.bo[buf].bufhidden = "wipe"
			vim.bo[buf].filetype = ft or ""
			vim.api.nvim_buf_set_name(buf, rev .. ":" .. fp)
			vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(output, "\n"))
			vim.cmd.diffthis()
		end

		setup_buf(vim.api.nvim_get_current_buf(), rev1, filepath, old)
		vim.cmd.vnew()
		setup_buf(vim.api.nvim_get_current_buf(), rev2, filepath, new)
	end
end

local function render_commit_explorer(commits)
	local commit_messages = {}
	for _, commit in ipairs(commits) do
		table.insert(commit_messages, commit.sha .. " | " .. commit.message)
	end

	local buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, commit_messages)
	vim.bo[buf].modifiable = false -- is this line needed?

	local curr_win_height = vim.api.nvim_win_get_height(0)
	local win = vim.api.nvim_open_win(buf, true, {
		title = "Commit Log",
		title_pos = "center",
		relative = "editor",
		anchor = "SW",
		border = { " ", "─", " ", " ", " ", " ", " ", " " },
		style = "minimal",
		row = curr_win_height,
		col = 0,
		width = vim.api.nvim_win_get_width(0),
		height = math.max(1, math.floor(curr_win_height / 2)),
	})

	vim.wo[win].cursorline = true

	-- close handler
	vim.keymap.set("n", "<Esc>", function()
		vim.api.nvim_win_close(win, true)
	end, { buffer = buf, nowait = true })

	-- select handler: diff the selected commit against its parent
	vim.keymap.set("n", "<CR>", function()
		local line_no = vim.api.nvim_win_get_cursor(win)[1]
		local commit = commits[line_no]
		if not commit then
			return
		end
		-- sha^ works for the last listed commit too; only the root commit
		-- has no parent, and git's error is reported below
		local rev1, rev2 = commit.sha .. "^", commit.sha
		ggit.diff(rev1, rev2, nil, function(err, filepaths)
			if err then
				vim.notify("failed to call ggit.diff: " .. err, vim.log.levels.ERROR)
			else
				render_diffs(rev1, rev2, filepaths)
			end
		end)
	end, { buffer = buf, nowait = true })
end

M.commit_explorer = function()
	ggit.log({ number = 50 }, function(err, commits)
		if err then
			vim.notify("failed to call ggit.log: " .. err, vim.log.levels.ERROR)
		else
			render_commit_explorer(commits)
		end
	end)
end

return M
