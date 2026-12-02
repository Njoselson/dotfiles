# --- PATH ---
if [[ "$(uname)" == "Darwin" ]]; then
    export PATH="/opt/homebrew/bin:$PATH"
    source '/opt/homebrew/share/google-cloud-sdk/path.zsh.inc' 2>/dev/null
fi
export PATH="$HOME/.local/bin:$PATH"

# --- pyenv ---
export PYENV_ROOT="$HOME/.pyenv"
export PATH="$PYENV_ROOT/bin:$PATH"
if command -v pyenv &>/dev/null; then
    eval "$(pyenv init --path)"
    eval "$(pyenv init -)"
    eval "$(pyenv virtualenv-init -)"
fi

# --- oh-my-zsh (optional — skipped if not installed) ---
if [ -d "$HOME/.oh-my-zsh" ]; then
    export ZSH="$HOME/.oh-my-zsh"
    ZSH_THEME="robbyrussell"
    plugins=(zsh-autosuggestions zsh-vi-mode git)
    zstyle ':completion:*' menu select
    fpath+=~/.zfunc
    source $ZSH/oh-my-zsh.sh
fi

# --- Editor ---
export EDITOR=nvim
export VISUAL=nvim
alias vim="nvim"

# --- Aliases ---
alias x="exit"
alias config='/usr/bin/git --git-dir=$HOME/.cfg/ --work-tree=$HOME'

# ===================== EIQ TUNNEL MANAGEMENT =====================
# VM aliases, lifecycle, forwards, and workflows are in ~/.zshrc.local
# (machine-specific: instance names, zones, projects, ports)

# --- fzf (shell keybindings: C-r history, C-t file, M-c cd) ---
if command -v fzf &>/dev/null; then
    source <(fzf --zsh 2>/dev/null) || true
fi

# --- uv ---
[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

# --- Claude Code: sync vault permissions into global settings ---
() {
    local vault perms cfg
    for vault in "$HOME/obsidian" "$HOME/Documents/obsidian"; do
        perms="$vault/system/claude-permissions.json"
        [ -f "$perms" ] && break || perms=""
    done
    cfg="$HOME/.claude/settings.json"
    [[ -z "$perms" || ! -f "$cfg" ]] && return
    python3 -c '
import json,sys
p,c=sys.argv[1:3]
with open(p) as f: want=json.load(f)["allow"]
with open(c) as f: cfg=json.load(f)
have=cfg.setdefault("permissions",{}).setdefault("allow",[])
added=[r for r in want if r not in have]
if not added: sys.exit(0)
have.extend(added)
with open(c,"w") as f: json.dump(cfg,f,indent=2); f.write("\n")
' "$perms" "$cfg" 2>/dev/null
}

# --- Local overrides (secrets, machine-specific) ---
[ -f ~/.zshrc.local ] && source ~/.zshrc.local
[[ "$(uname)" == "Darwin" ]] && ulimit -n 2147483646
