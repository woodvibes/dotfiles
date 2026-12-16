vim.api.nvim_create_user_command("AgentChatEnable", function()
	require("agent-chat").enable()
	vim.notify("AgentChat enabled")
end, { desc = "Start logging new `agent:` comments" })

vim.api.nvim_create_user_command("AgentChatDisable", function()
	require("agent-chat").disable()
	vim.notify("AgentChat disabled")
end, { desc = "Stop logging `agent:` comments" })

vim.api.nvim_create_user_command("AgentChatToggle", function()
	local agent_chat = require("agent-chat")
	agent_chat.toggle()
	vim.notify("AgentChat " .. (agent_chat.config.enabled and "enabled" or "disabled"))
end, { desc = "Toggle logging `agent:` comments" })

vim.api.nvim_create_user_command("AgentChatLogPath", function()
	print(require("agent-chat").config.log_path)
end, { desc = "Print the agent chat log path" })
