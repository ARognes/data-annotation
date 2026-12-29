# data-annotation

`da-setup.sh` sets up a clean macOS user for agentic coding tasks: zsh profile, tmux, minimal nvim, an empty `~/.claude`, and two helpers.

- `da-start <repo>`: starts Claude Code in a tmux session in `~/da-work/<repo>`, asking for the proxy URL (or reading `$DA_BASE_URL` / `~/.da-base-url`) and the API key, which is never written to disk.
- `da-capture <repo>`: saves the tmux scrollback to `~/da-work/<repo>-log.log` and checks it for leaked keys.

Run it as the target user: `zsh da-setup.sh`. It is safe to re-run; it backs up any file it replaces.
