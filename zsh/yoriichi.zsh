# Yoriichi Tsugikuni (Sun Breathing) Zsh Configuration
# Sourced cleanly from ~/.zshrc inside an idempotent fence.

[[ -o interactive ]] || return 0

zmodload zsh/datetime 2>/dev/null || true

# Ensure user local bin is on PATH
case ":${PATH}:" in
  *":${HOME}/.local/bin:"*) ;;
  *) export PATH="${HOME}/.local/bin:${PATH}" ;;
esac

# --- History & Shell Ergonomics ---
HISTFILE="${HISTFILE:-${HOME}/.zsh_history}"
HISTSIZE=50000
SAVEHIST=50000
setopt APPEND_HISTORY SHARE_HISTORY HIST_IGNORE_DUPS HIST_IGNORE_SPACE AUTO_CD INTERACTIVE_COMMENTS

# --- Yoriichi FZF Theme ---
export FZF_DEFAULT_OPTS=" \
--color=bg+:#1C1618,bg:#0D0A0B,spinner:#F59E0B,hl:#DC2626 \
--color=fg:#F5EFE6,header:#F59E0B,info:#EA580C,pointer:#F59E0B \
--color=marker:#EF4444,fg+:#FAF7F2,prompt:#F59E0B,hl+:#EF4444 \
--color=border:#7F1D1D,label:#FBBF24 \
--border=rounded --prompt='☀ ' --pointer='❯' --marker='✦'"

# --- Modern CLI Tool Wiring & Sun Breathing Man Pages ---
export BAT_THEME="Yoriichi"
export LESS="${LESS:--R}"
export LESS_TERMCAP_mb=$'\e[1;38;2;239;68;68m'
export LESS_TERMCAP_md=$'\e[1;38;2;245;158;11m'
export LESS_TERMCAP_me=$'\e[0m'
export LESS_TERMCAP_so=$'\e[1;48;2;127;29;29;38;2;250;247;242m'
export LESS_TERMCAP_se=$'\e[0m'
export LESS_TERMCAP_us=$'\e[4;38;2;56;189;248m'
export LESS_TERMCAP_ue=$'\e[0m'

if command -v bat >/dev/null 2>&1; then
  alias cat='bat --paging=never'
elif command -v batcat >/dev/null 2>&1; then
  alias bat='batcat'
  alias cat='batcat --paging=never'
fi

if command -v eza >/dev/null 2>&1; then
  alias ls='eza --icons --group-directories-first'
  alias ll='eza -lh --icons --git --group-directories-first'
  alias la='eza -lah --icons --git --group-directories-first'
  alias lt='eza --tree --level=2 --icons --group-directories-first'
fi

if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init zsh)"
fi

# --- Dynamic Hooks (Window Title + Timing + Long-Command Desktop Notification) ---
typeset -g _YORIICHI_CMD_START=0
typeset -g _YORIICHI_CMD_TEXT=""
typeset -g _YORIICHI_LAST_DUR=""
typeset -gi _YORIICHI_NOTIFY_THRESHOLD="${YORIICHI_NOTIFY_THRESHOLD:-15}"

_yoriichi_set_title() {
  [[ -t 1 ]] || return 0
  printf '\033]0;%s\007' "$1"
}

_yoriichi_preexec() {
  _YORIICHI_CMD_START="${EPOCHSECONDS:-0}"
  _YORIICHI_CMD_TEXT="$1"
  local short_cmd="${1%% *}"
  _yoriichi_set_title "☀ ${PWD:t} — ${short_cmd}"
}

_yoriichi_precmd() {
  local last_status=$?
  _YORIICHI_LAST_DUR=""
  if (( EUID == 0 )); then
    _yoriichi_set_title "⚠ MARK:${PWD:t}"
  else
    _yoriichi_set_title "☀ ${PWD:t}"
  fi

  if (( _YORIICHI_CMD_START > 0 )) && [[ -n "${_YORIICHI_CMD_TEXT}" ]]; then
    if (( last_status != 0 && last_status != 130 )) && [[ -t 1 ]]; then
      printf '\033[38;2;220;38;38m  ✘ ─── ⚔ Demon Aura [exit %d] ───\033[0m\n' "${last_status}"
    fi
    local now="${EPOCHSECONDS:-0}"
    local elapsed=$(( now - _YORIICHI_CMD_START ))
    if (( elapsed >= 2 )); then
      _YORIICHI_LAST_DUR="⚡ ${elapsed}s "
    fi
    local first_word="${_YORIICHI_CMD_TEXT%% *}"
    first_word="${first_word:t}"

    case "${first_word}" in
      vim|nvim|vi|nano|less|more|man|tmux|btop|htop|top|ssh|fzf|zsh|bash|python|python3|watch|tcb|hinokami|tw|yoriichi-fire|nichirin-3d|sun-hub|sun-workspace|sun-setup)
        ;;
      *)
        if (( elapsed >= _YORIICHI_NOTIFY_THRESHOLD )); then
          if command -v sun-notify >/dev/null 2>&1; then
            if (( last_status == 0 )); then
              sun-notify --kind success --cmd "${_YORIICHI_CMD_TEXT}" --elapsed "${elapsed}" >/dev/null 2>&1 &!
            elif (( last_status == 130 )); then
              sun-notify --kind cancel --cmd "${_YORIICHI_CMD_TEXT}" --elapsed "${elapsed}" --exit-code "${last_status}" >/dev/null 2>&1 &!
            else
              sun-notify --kind error --cmd "${_YORIICHI_CMD_TEXT}" --elapsed "${elapsed}" --exit-code "${last_status}" >/dev/null 2>&1 &!
            fi
          elif command -v notify-send >/dev/null 2>&1; then
            notify-send -a "Yoriichi Tsugikuni" "☀ Form Complete (${elapsed}s)" "${_YORIICHI_CMD_TEXT}" >/dev/null 2>&1 || true
          fi
        fi
        ;;
    esac
  fi

  _YORIICHI_CMD_START=0
  _YORIICHI_CMD_TEXT=""
}

autoload -Uz add-zsh-hook
add-zsh-hook preexec _yoriichi_preexec
add-zsh-hook precmd _yoriichi_precmd

# --- Prompt (Starship if installed, matching Multi-Pill Powerline Zsh fallback) ---
if command -v starship >/dev/null 2>&1; then
  eval "$(starship init zsh)"
else
  setopt PROMPT_SUBST
  _yoriichi_git_pill() {
    command -v git >/dev/null 2>&1 || { printf '%%k%%F{#F59E0B}\ue0b0%%f'; return 0; }
    local branch
    branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null)" || { printf '%%k%%F{#F59E0B}\ue0b0%%f'; return 0; }
    local dirty=""
    if [[ -n "$(git status --porcelain 2>/dev/null | head -n 1)" ]]; then
      dirty=" %F{#EF4444}✦%f"
    fi
    printf '%%F{#F59E0B}%%K{#1C1618}\ue0b0%%f %%B%%F{#FBBF24}⎇ %s%%f%%b%s %%k%%F{#1C1618}\ue0b0%%f' "${branch}" "${dirty}"
  }

  _yoriichi_powerline_prompt() {
    local badge="☀ 日ノ呼吸"
    local badge_bg="#DC2626"
    if (( EUID == 0 )); then
      badge="⚠ MARK:%n"
      badge_bg="#991B1B"
    fi
    local git_seg
    git_seg="$(_yoriichi_git_pill)"
    PROMPT=$'\n'"%k%F{${badge_bg}}░▒▓%f%K{${badge_bg}}%B%F{#FAF7F2} ${badge} %f%b%F{${badge_bg}}%K{#F59E0B}"$'\ue0b0'"%f%K{#F59E0B}%B%F{#0D0A0B} ◆ %3~ %f%b${git_seg}%k%f"$'\n'"%k%f%(?.%B%F{#F59E0B}❯.%B%F{#EF4444}✘)%f%b%k "
    RPROMPT="%k%F{#EA580C}${_YORIICHI_LAST_DUR}%f%(?..%B%F{#EF4444}✘ %? %f%b)%F{#78716C}%T%f%k"
  }
  add-zsh-hook precmd _yoriichi_powerline_prompt
fi

# --- Zsh Plugins (Kali system packages) ---
if [[ -r /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
  ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#78716C'
  source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
fi

if [[ -r /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
  source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
  ZSH_HIGHLIGHT_STYLES[command]='fg=#F59E0B,bold'
  ZSH_HIGHLIGHT_STYLES[builtin]='fg=#FBBF24,bold'
  ZSH_HIGHLIGHT_STYLES[alias]='fg=#FBBF24'
  ZSH_HIGHLIGHT_STYLES[function]='fg=#38BDF8'
  ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#EF4444,bold'
  ZSH_HIGHLIGHT_STYLES[path]='fg=#F5EFE6,underline'
  ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=#2DD4BF'
  ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=#2DD4BF'
fi

# --- Alt+Y Transparent World Command Hub Keybind ---
_yoriichi_hub_widget() {
  if command -v sun-hub >/dev/null 2>&1; then
    sun-hub </dev/tty
    zle reset-prompt
  fi
}
zle -N _yoriichi_hub_widget
bindkey '\ey' _yoriichi_hub_widget

# --- Mark Awakened Dangerous-Command Guard (ZLE accept-line) ---
_yoriichi_is_dangerous() {
  local cmd="$1"
  [[ "${cmd}" =~ '(^|[;|&[:space:]])rm[[:space:]]+-[[:alnum:]]*r[[:alnum:]]*f[[:alnum:]]*[[:space:]]+(/|~|\$HOME|\*|\.\.)([[:space:]]|$)' ]] && return 0
  [[ "${cmd}" =~ '(^|[;|&[:space:]])(mkfs(\.[a-z0-9]+)?|shred|wipefs)[[:space:]]+' ]] && return 0
  [[ "${cmd}" =~ '(^|[;|&[:space:]])dd[[:space:]].*of=/dev/' ]] && return 0
  [[ "${cmd}" =~ '(^|[;|&[:space:]])chmod[[:space:]]+-R[[:space:]]+777[[:space:]]+/' ]] && return 0
  [[ "${cmd}" =~ '>[[:space:]]*/dev/(sd|nvme|vd|hd)' ]] && return 0
  return 1
}

_yoriichi_accept_line() {
  if [[ -n "${BUFFER}" ]] && _yoriichi_is_dangerous "${BUFFER}"; then
    zle -I
    printf '\033[1;38;2;239;68;68m  ⚠ MARK AWAKENED: High-risk command! Execute anyway? [y/N]: \033[0m' >/dev/tty
    local reply_char=""
    read -rk1 reply_char </dev/tty
    printf '\n' >/dev/tty
    if [[ "${reply_char}" != [yY] ]]; then
      printf '\033[38;2;120;113;108m  Blocked by Yoriichi Mark Guard.\033[0m\n' >/dev/tty
      BUFFER=""
      zle reset-prompt
      return 0
    fi
  fi
  zle .accept-line
}
zle -N accept-line _yoriichi_accept_line

# --- Startup Centerpiece (Runs once per shell; re-sourcing ~/.zshrc will not repeat) ---
if [[ -z "${YORIICHI_NO_BANNER:-}" ]] && [[ -z "${_YORIICHI_STARTED:-}" ]] && (( SHLVL <= 2 )); then
  typeset -g _YORIICHI_STARTED=1
  if [[ -z "${YORIICHI_FAST_START:-}" ]]; then
    if command -v y >/dev/null 2>&1; then
      y --startup
    elif [[ -x "${HOME}/.local/share/yoriichi-terminal/bin/y" ]]; then
      "${HOME}/.local/share/yoriichi-terminal/bin/y" --startup
    fi
  elif command -v sunfetch >/dev/null 2>&1; then
    sunfetch
  fi
fi
