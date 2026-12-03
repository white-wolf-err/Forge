# =============================================================================
# Archived Omarchy-specific Zsh settings, completions, widgets, aliases, and
# helper functions (intentionally NOT sourced by zshrc).
# =============================================================================

# Detect Omarchy OS without spawning subshells
typeset -gi _IS_OMARCHY=0
if [[ -r /etc/os-release ]]; then
  () {
    local os_rel=$'\n'"$(</etc/os-release)"$'\n'
    [[ "$os_rel" == *$'\n'ID=omarchy$'\n'* || "$os_rel" == *$'\n'ID=\"omarchy\"$'\n'* ]] && _IS_OMARCHY=1
  }
fi

if (( _IS_OMARCHY )) && [[ -r /usr/share/omarchy/default/bash/env-bootstrap ]]; then
  source /usr/share/omarchy/default/bash/env-bootstrap
fi

# Completion & shell option tweaks from Omarchy defaults
(( _IS_OMARCHY )) && zstyle ':completion:*' match-hidden-files off
(( _IS_OMARCHY )) && setopt COMBINING_CHARS

# Omarchy FZF ZLE widgets (Ctrl+Alt+F files, Ctrl+Alt+L git log, Ctrl+Alt+V vars)
if (( _IS_OMARCHY )) && (( $+commands[fzf] )); then
  omarchy-fzf-file-widget() {
    local fd_cmd="${commands[fdfind]:-${commands[fd]:-fd}}"
    local current_token="${LBUFFER##* }"
    local expanded_token="${current_token/#\~/$HOME}"
    local -a lines
    local selected

    if [[ "$expanded_token" == */ && -d "$expanded_token" ]]; then
      lines=("${(@f)$($fd_cmd --color=always --base-directory="$expanded_token" 2>/dev/null | \
        fzf --multi --ansi --prompt="Directory $expanded_token> " \
          --preview="[[ -d $expanded_token{} ]] && ls -lah $expanded_token{} || bat --color=always --style=numbers $expanded_token{} 2>/dev/null || cat $expanded_token{}")}")
      lines=("${lines[@]/#/$expanded_token}")
    else
      lines=("${(@f)$($fd_cmd --color=always 2>/dev/null | \
        fzf --multi --ansi --prompt="Directory> " --query="$expanded_token" \
          --preview="[[ -d {} ]] && ls -lah {} || bat --color=always --style=numbers {} 2>/dev/null || cat {}")}")
    fi

    lines=(${lines:#})
    if (( ${#lines[@]} )); then
      selected=$(printf '%q ' "${lines[@]}")
      LBUFFER="${LBUFFER%$current_token}${selected}"
    fi
    zle reset-prompt
  }
  zle -N omarchy-fzf-file-widget
  bindkey -M viins '^[^F' omarchy-fzf-file-widget
  bindkey -M vicmd '^[^F' omarchy-fzf-file-widget

  fzf-git-log-widget() {
    if ! git rev-parse --git-dir >/dev/null 2>&1; then
      zle -M "Not in a git repository."
      return 1
    fi

    local selected
    selected=$(git log --no-show-signature --color=always \
      --format='%C(bold blue)%h%C(reset) - %C(cyan)%ad%C(reset) %C(yellow)%d%C(reset) %C(normal)%s%C(reset)  %C(dim normal)[%an]%C(reset)' \
      --date=short | \
      fzf --ansi --multi --scheme=history --prompt="Git Log> " \
        --preview='git show --color=always --stat --patch {1}' \
        --preview-window=right:50%:wrap | \
      awk '{print $1}' | \
      xargs -r -I {} git rev-parse {} 2>/dev/null | \
      tr '\n' ' ')

    [[ -n "$selected" ]] && LBUFFER="${LBUFFER}${selected}"
    zle reset-prompt
  }
  zle -N fzf-git-log-widget
  bindkey -M viins '^[^L' fzf-git-log-widget
  bindkey -M vicmd '^[^L' fzf-git-log-widget

  fzf-variables-widget() {
    local current_token="${LBUFFER##* }"
    local cleaned_token="${current_token#\$}"
    local selected

    selected=$(typeset -p | awk '{print $1, $2}' | sort -u | awk '{print $2}' | \
      fzf --multi --prompt="Variables> " --preview-window=wrap \
        --preview='echo {} && typeset -p {} 2>/dev/null || echo "No details available"' \
        --query="$cleaned_token")

    if [[ -n "$selected" ]]; then
      [[ "$current_token" == \$* ]] && selected="\$${selected}"
      LBUFFER="${LBUFFER%$current_token}${selected} "
    fi
    zle reset-prompt
  }
  zle -N fzf-variables-widget
  bindkey -M viins '^[^V' fzf-variables-widget
  bindkey -M vicmd '^[^V' fzf-variables-widget
fi

# Omarchy agent & convenience aliases
alias a='omarchy-agent --inline'

if (( _IS_OMARCHY )); then
  alias lsa='ls -a'
  alias lta='lt -a'
  alias d='docker'
  alias r='rails'
  alias t='tmux attach || tmux new -s Work'
  alias ic='tdl c'
  alias ix='tdl cx'
  alias icx='tdl c cx'
  alias g='git'
  alias gcm='git commit -m'
  alias gcam='git commit -a -m'
  alias gcad='git commit -a --amend'

  [[ -r /usr/share/omarchy-zsh/shell/functions ]] && source /usr/share/omarchy-zsh/shell/functions

  eff() {
    local file
    file=$(fzf --preview 'bat --style=numbers --color=always {}') && [[ -n "$file" ]] && "$EDITOR" "$file"
  }

  sff() {
    if (( $# == 0 )); then
      echo "Usage: sff <destination> (e.g. sff host:/tmp/)"
      return 1
    fi
    local file
    file=$(find . -type f -printf '%T@\t%p\n' | sort -rn | cut -f2- | fzf --preview 'bat --style=numbers --color=always {}') && \
      [[ -n "$file" ]] && scp "$file" "$1"
  }
fi
