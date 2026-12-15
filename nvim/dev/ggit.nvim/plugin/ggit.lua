vim.api.nvim_create_user_command("GGOpenCommitExplorer", function()
	require("ggit.ui").commit_explorer()
end, { desc = "Browse recent commits and diff them against their parent" })
