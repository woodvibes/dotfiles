---
name: nvim-agent
description: Watch the agent-chat.nvim log and act on `agent:` comments the user writes in Neovim, across every project, until told to stop. Use when the user runs /nvim-agent or asks Claude to follow, watch, or listen for their Neovim agent comments.
argument-hint: "[log path]"
---

# nvim-agent

The user's Neovim plugin, agent-chat.nvim, appends one JSON line to a log
whenever they save a file containing a new `agent:` comment. Follow that log
with a Monitor and treat each new entry as a request from the user.

## 1. Find the log

Use `$ARGUMENTS` as the log path if it isn't empty. Otherwise use the
plugin's default:

```sh
${XDG_STATE_HOME:-$HOME/.local/state}/nvim/agent-chat.log
```

If the user configured a different `log_path`, `:AgentChatLogPath` in Neovim
prints it. The file may not exist yet; that's fine, the follow script waits
for it.

## 2. Start the monitor

Create an empty state file once per session and keep its path for re-arming:

```sh
mktemp -t nvim-agent
```

The state file records how far into the log you've read. Because it starts
empty, only entries written from now on are picked up; earlier entries are
ignored.

Arm a Monitor that runs `scripts/follow.sh` from this skill's base directory:

- `command`: `sh "<skill dir>/scripts/follow.sh" "<log path>" "<state file>"`
- `description`: `agent: comments from Neovim`
- `timeout_ms`: `1800000` (the maximum)

Then tell the user, in one or two lines, that you're listening, which log
you're following, and that they can say "stop" to end it. Remind them that
logging only happens while `:AgentChatEnable` is on.

## 3. Handle each entry

Each event is one JSON object per line. Several may arrive batched together;
handle them in order, except that entries for the same file go from the
highest `line` to the lowest, so edits for one entry don't shift the lines of
the next.

| Field      | Meaning                                                    |
|------------|------------------------------------------------------------|
| `message`  | The user's request: the text after `agent:`                |
| `bufname`  | Absolute path of the file containing the comment           |
| `buf`      | Buffer number in the Neovim instance that wrote it         |
| `buftype`  | The buffer's `'buftype'`; empty for a normal file          |
| `line`     | 1-based line number of the comment at save time            |
| `gitroot`  | Project root; missing if the file isn't in a git repo      |
| `cwd`      | Neovim's working directory when the comment was saved      |
| `instance` | Socket of the Neovim instance that wrote it                |
| `pid`      | Process ID of that instance                                |
| `time`     | UTC time the entry was written                             |

For each entry:

1. **Get the context.** The project is `gitroot`, or `cwd` if `gitroot` is
   missing. The entry was written on save, so the file on disk matches what
   the user sees. If `buftype` isn't empty, the buffer may not be a real file
   (oil.nvim, fugitive, scratch buffers); ask before treating `bufname` as a
   path. Find the comment by searching for `message` near `line`, since
   `line` goes stale once the file changes; the comment usually refers to
   the code next to it. Read that project's CLAUDE.md before editing if you
   haven't already this session, and follow its conventions. Work with
   absolute paths, because the project is often not your working directory.
2. **Act on it.** Treat `message` as the user asking you about that spot in
   the code: answer the question, or make the change. Keep edits scoped to
   what was asked.
3. **Report back in the chat** with a short reply headed by the location, so
   the user can tell entries apart when moving between projects:

   ```
   **project-name** · `relative/path.lua:42` — "the message"
   <what you found or changed>
   ```

Guidelines:

- **Leave the `agent:` comment in place** unless the message asks you to
  remove it. The user decides when a conversation is done.
- **Files you edit are probably open in Neovim.** After editing, reload the
  buffer in the instance that wrote the entry, substituting `instance` and
  `buf`:

  ```sh
  nvim --server "<instance>" --remote-expr 'luaeval("vim.api.nvim_buf_call(_A, function() if vim.bo.modified then return false end vim.cmd.edit() return true end)", <buf>)'
  ```

  It prints `true` when the buffer was reloaded. On `false` the buffer has
  unsaved changes, so leave it alone and tell the user to reconcile with
  `:e`. If the command fails (Neovim closed, buffer gone), mention that the
  file changed on disk and move on.
- **Ask before anything hard to undo or outward-facing**, such as commits,
  pushes, deleting files, or running unfamiliar commands, even if the
  message asks for it. A comment is a quick note, not a considered approval.
- **Skip entries that aren't requests.** The plugin matches `agent:` anywhere
  on a line, so prose or strings like `Contact agent: Bob` get logged too. If
  an entry clearly wasn't meant for you, say so in one line and move on. If
  you can't tell, ask.
- **Stay quiet between entries.** Don't post status updates while waiting.

## 4. Keep it running

When the monitor expires, re-arm it right away with the same command and the
**same state file**. The state file makes the new monitor start exactly where
the old one stopped, so nothing written in between is lost or repeated. Don't
announce routine re-arms.

If the monitor exits on its own (not by timeout), tell the user, check that
the log path still exists, and re-arm once. If it fails again, stop and
report the error.

## 5. Stop

When the user says to stop, end the monitor with TaskStop and confirm in one
line. Don't re-arm after that.
