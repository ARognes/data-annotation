#!/bin/zsh
# da-setup.sh: set up the DA user's config. Run it AS the DA user on the Air.
# Safe to re-run: any existing file is backed up to <file>.bak.<timestamp> before it is rewritten.
set -euo pipefail

[[ "$(whoami)" == "${DA_USER:-$(whoami)}" ]] || exit 1
echo "Setting up for user: $(whoami)  (Ctrl+C now if this is your main account)"
sleep 3

TS=$(date +%Y%m%d%H%M%S)
write() {  # write <path>; content comes on stdin
  local f="$1"
  [[ -e "$f" ]] && cp "$f" "$f.bak.$TS" && echo "  backed up $f"
  cat > "$f"
  echo "  wrote $f"
}

# Find brew (Apple Silicon or Intel)
if   [[ -x /opt/homebrew/bin/brew ]]; then BREW=/opt/homebrew/bin/brew
elif [[ -x /usr/local/bin/brew ]];    then BREW=/usr/local/bin/brew
else echo "Homebrew not found; install it from the main user first." >&2; exit 1; fi

mkdir -p ~/bin ~/da-work ~/.config/nvim

# Shell environment
write ~/.zprofile <<EOF
eval "\$($BREW shellenv)"
export PATH="\$HOME/bin:\$PATH"
export EDITOR=nvim
EOF

# tmux
write ~/.tmux.conf <<'EOF'
set -g history-limit 100000
set -g mouse on
EOF

# Minimal nvim: no plugins, no AI
write ~/.config/nvim/init.lua <<'EOF'
vim.o.number = true
vim.o.expandtab = true
vim.o.shiftwidth = 2
vim.o.tabstop = 2
vim.o.ignorecase = true
vim.o.smartcase = true
EOF

# Clean Claude Code config: no memory, MCPs, plugins or hooks
if [[ -d ~/.claude ]] && [[ -n "$(ls -A ~/.claude 2>/dev/null)" ]]; then
  echo "  NOTE: ~/.claude is not empty; check it has no CLAUDE.md, settings hooks, or MCPs."
else
  mkdir -p ~/.claude; echo "  ~/.claude ready (empty)"
fi

# Launcher
write ~/bin/da-start <<'EOF'
#!/bin/zsh
# Usage: da-start <repo-dir-name-in-~/da-work>
set -euo pipefail
REPO="${1:?usage: da-start <repo>}"
DIR="$HOME/da-work/$REPO"
[[ -d "$DIR" ]] || { echo "No such repo: $DIR" >&2; exit 1; }
for f in CLAUDE.md .claude AGENTS.md; do
  [[ -e "$DIR/$f" ]] && echo "WARNING: $DIR/$f exists; remove it before the tar/attempt." || true
done
BASE_URL="${DA_BASE_URL:-$(cat ~/.da-base-url 2>/dev/null || true)}"
[[ -n "$BASE_URL" ]] || read -r "BASE_URL?Proxy base URL (from the task page): "
read -rs "KEY?DA proxy key: "; echo
[[ -n "$KEY" ]] || { echo "Empty key" >&2; exit 1; }
tmux kill-server 2>/dev/null || true
cd "$DIR"
tmux new-session -s da \
  "ANTHROPIC_BASE_URL='$BASE_URL' \
   ANTHROPIC_API_KEY='$KEY' \
   ANTHROPIC_MODEL=claude-opus-5-5 CLAUDE_CODE_EFFORT_LEVEL=medium claude; exec zsh"
EOF
chmod +x ~/bin/da-start

# Log capture helper (run inside tmux: da-capture <repo>)
write ~/bin/da-capture <<'EOF'
#!/bin/zsh
OUT="$HOME/da-work/${1:?usage: da-capture <repo>}-log.log"
tmux capture-pane -t da -p -S - > "$OUT"
echo "Saved $OUT  ($(wc -l < "$OUT") lines)"
echo "sk- occurrences (must be 0): $(grep -c 'sk-' "$OUT" || true)"
EOF
chmod +x ~/bin/da-capture

# Check tools
echo; echo "Tool check:"
source ~/.zprofile
for t in git tmux nvim claude codex rg jq; do
  printf "  %-7s %s\n" "$t" "$(command -v $t || echo MISSING)"
done
echo; echo "Done. Open a new terminal (or: source ~/.zprofile), then test with a dummy key: da-start <repo>"
