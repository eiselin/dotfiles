# Shared zsh setup, synced by `dot` (app: zsh). Source it at the END of ~/.zshrc:
#
#   [[ -r ~/.config/zsh/shared.zsh ]] && source ~/.config/zsh/shared.zsh
#
# It only adds things: every tool is optional (skipped when not installed), and anything a laptop
# already sets up itself can be skipped by listing it before the source line, e.g.
#
#   ZSH_SHARED_SKIP=(history starship mise)
#
# Sections: path history completion mise starship aliases editor theme fzf zoxide plugins

_zs() { (( ! ${${ZSH_SHARED_SKIP[(Ie)$1]}:-0} )) }   # true unless the section is skipped
_zs_have() { (( $+commands[$1] )) }

autoload -Uz add-zsh-hook

# --- PATH ---
if _zs path; then
  typeset -U path
  path=("$HOME/.local/bin" $path)
fi

# --- History ---
if _zs history; then
  HISTFILE=${HISTFILE:-~/.zsh_history}
  (( HISTSIZE < 50000 )) && HISTSIZE=50000
  (( SAVEHIST < 50000 )) && SAVEHIST=50000
  setopt share_history hist_ignore_all_dups hist_ignore_space hist_reduce_blanks
fi

# --- Completion (compinit only if the zshrc didn't run it already) ---
if _zs completion; then
  (( $+functions[compdef] )) || { autoload -Uz compinit && compinit }
  zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
  zstyle ':completion:*' menu select
fi

# --- mise ---
if _zs mise && _zs_have mise; then
  eval "$(mise activate zsh)"
fi

# --- starship: a simpler prompt inside git repositories ---
if _zs starship && _zs_have starship; then
  starship_pick_config() {
    local cfg=$HOME/.config/starship.toml
    git rev-parse --is-inside-work-tree >/dev/null 2>&1 && cfg=$HOME/.config/starship-simple.toml
    if [[ -r $cfg ]]; then export STARSHIP_CONFIG=$cfg; else unset STARSHIP_CONFIG; fi
  }
  add-zsh-hook chpwd starship_pick_config
  starship_pick_config
  eval "$(starship init zsh)"
fi

# --- Aliases ---
if _zs aliases; then
  _zs_have lazygit && alias lg='lazygit'
  _zs_have nvim && alias nv='nvim'
fi

# --- Editor ---
if _zs editor && _zs_have nvim; then
  export EDITOR=nvim VISUAL=nvim
fi

# --- theme: tab completion, a `y` (yazi) that restarts in place, themed autosuggestions ---
if _zs theme && [[ -r ~/.local/share/theme-switcher/init.zsh ]]; then
  source ~/.local/share/theme-switcher/init.zsh
fi

# --- fzf: Ctrl+R (history), Ctrl+T (files), Alt+C (dirs) ---
if _zs fzf && _zs_have fzf; then
  source <(fzf --zsh)
fi

# --- zoxide replaces cd (and adds cdi for interactive selection) ---
if _zs zoxide && _zs_have zoxide; then
  eval "$(zoxide init zsh --cmd cd)"
fi

# --- Plugins: Homebrew's, or ones cloned to ~/.zsh/<name> (no admin needed). Highlighting last. ---
if _zs plugins; then
  for _p in zsh-autosuggestions zsh-syntax-highlighting; do
    (( $+functions[_zsh_autosuggest_start] )) && [[ $_p == zsh-autosuggestions ]] && continue
    (( $+functions[_zsh_highlight] )) && [[ $_p == zsh-syntax-highlighting ]] && continue
    for _d in "${HOMEBREW_PREFIX:-/opt/homebrew}/share/$_p" /usr/local/share/$_p ~/.zsh/$_p; do
      [[ -r $_d/$_p.zsh ]] && { source $_d/$_p.zsh; break }
    done
  done
  unset _p _d
fi

unfunction _zs _zs_have
