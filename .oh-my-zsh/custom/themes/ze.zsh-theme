# prompt style and colors based on Steve Losh's Prose theme:
# https://github.com/sjl/oh-my-zsh/blob/master/themes/prose.zsh-theme
#
# vcs_info modifications from Bart Trojanowski's zsh prompt:
# http://www.jukie.net/bart/blog/pimping-out-zsh-prompt
#
# git untracked files modification from Brian Carper:
# https://briancarper.net/blog/570/git-info-in-your-zsh-prompt

# Prompt palette: set ZE_PALETTE to "default", "catppuccin",
# "half-life" or "half-life-catppuccin".
# Exact hex colors, so the prompt looks the same in every truecolor terminal.
case ${ZE_PALETTE:=default} in
  catppuccin) # Catppuccin Mocha, matched to the default set
    turquoise="%{%F{#cba6f7}%}" # git branch: Mauve
    orange="%{%F{#f9e2af}%}"    # symbol, unstaged: Yellow
    purple="%{%F{#f5c2e7}%}"    # username: Pink
    hotpink="%{%F{#f38ba8}%}"   # @, untracked: Red
    limegreen="%{%F{#a6e3a1}%}" # path, staged: Green
    pcname="%{%F{#89dceb}%}"    # hostname: Sky
    envcolor="%{%F{#f38ba8}%}"  # virtualenv, ruby: Red
    ;;
  half-life) # oh-my-zsh's half-life, 256-color values as hex
    turquoise="%{%F{#5fd7ff}%}" # git branch: 81
    orange="%{%F{#d75f00}%}"    # symbol, unstaged: 166
    purple="%{%F{#af5fff}%}"    # username: 135
    hotpink="%{%F{#d7005f}%}"   # @, untracked: 161
    limegreen="%{%F{#87ff00}%}" # path, staged: 118
    pcname="%{%F{#74c7ec}%}"    # hostname: not in half-life, Catppuccin Sapphire
    envcolor="%{%F{#d7005f}%}"  # virtualenv, ruby: 161 (half-life uses the terminal's red)
    ;;
  half-life-catppuccin) # Catppuccin Mocha, matched to the half-life set
    turquoise="%{%F{#89dceb}%}" # git branch: Sky
    orange="%{%F{#fab387}%}"    # symbol, unstaged: Peach
    purple="%{%F{#cba6f7}%}"    # username: Mauve
    hotpink="%{%F{#f38ba8}%}"   # @, untracked: Red
    limegreen="%{%F{#a6e3a1}%}" # path, staged: Green
    pcname="%{%F{#74c7ec}%}"    # hostname: Sapphire
    envcolor="%{%F{#f38ba8}%}"  # virtualenv, ruby: Red
    ;;
  *) # default: Dracula
    turquoise="%{%F{#bd93f9}%}" # git branch: Purple
    orange="%{%F{#f1fa8c}%}"    # symbol, unstaged: Yellow
    purple="%{%F{#ff79c6}%}"    # username: Pink
    hotpink="%{%F{#ff5555}%}"   # @, untracked: Red
    limegreen="%{%F{#50fa7b}%}" # path, staged: Green
    pcname="%{%F{#8be9fd}%}"    # hostname: Cyan
    envcolor="%{%F{#ff5555}%}"  # virtualenv, ruby: Red
    ;;
esac

# Prompt symbol: set ZE_SYMBOL to "lambda", "waves", "hammer-and-sickle",
# "yin-yang", "biohazard" or "nuclear". Works with every palette.
ze_symbol_color=$orange
case ${ZE_SYMBOL:=lambda} in
  waves)               ze_symbol="≋" ;;
  hammer-and-sickle)   ze_symbol="☭" ze_symbol_color=$hotpink ;;
  yin-yang)            ze_symbol="☯" ;;
  biohazard)           ze_symbol="☣" ;;
  nuclear)             ze_symbol="☢" ;;
  *)                   ze_symbol="λ" ;; # lambda
esac

autoload -Uz vcs_info
# enable VCS systems you use
zstyle ':vcs_info:*' enable git svn

# check-for-changes can be really slow.
# you should disable it, if you work with large repositories
zstyle ':vcs_info:*:prompt:*' check-for-changes true

# set formats
# %b - branchname
# %u - unstagedstr (see below)
# %c - stagedstr (see below)
# %a - action (e.g. rebase-i)
# %R - repository path
# %S - path in the repository
PR_RST="%{${reset_color}%}"
FMT_BRANCH=" on ${turquoise}%b%u%c${PR_RST}"
FMT_ACTION=" performing a ${limegreen}%a${PR_RST}"
FMT_UNSTAGED="${orange} ●"
FMT_STAGED="${limegreen} ●"

zstyle ':vcs_info:*:prompt:*' unstagedstr   "${FMT_UNSTAGED}"
zstyle ':vcs_info:*:prompt:*' stagedstr     "${FMT_STAGED}"
zstyle ':vcs_info:*:prompt:*' actionformats "${FMT_BRANCH}${FMT_ACTION}"
zstyle ':vcs_info:*:prompt:*' formats       "${FMT_BRANCH}"
zstyle ':vcs_info:*:prompt:*' nvcsformats   ""


function steeef_chpwd {
  PR_GIT_UPDATE=1
}

function steeef_preexec {
  case "$2" in
  *git*|*svn*) PR_GIT_UPDATE=1 ;;
  esac
}

function steeef_precmd {
  (( PR_GIT_UPDATE )) || return

  # check for untracked files or updated submodules, since vcs_info doesn't
  if [[ -n "$(git ls-files --other --exclude-standard 2>/dev/null)" ]]; then
    PR_GIT_UPDATE=1
    FMT_BRANCH="${PM_RST} on ${turquoise}%b%u%c${hotpink} ●${PR_RST}"
  else
    FMT_BRANCH="${PM_RST} on ${turquoise}%b%u%c${PR_RST}"
  fi
  zstyle ':vcs_info:*:prompt:*' formats       "${FMT_BRANCH}"

  vcs_info 'prompt'
  PR_GIT_UPDATE=
}

# vcs_info running hooks
PR_GIT_UPDATE=1

autoload -U add-zsh-hook
add-zsh-hook chpwd steeef_chpwd
add-zsh-hook precmd steeef_precmd
add-zsh-hook preexec steeef_preexec

# ruby prompt settings
ZSH_THEME_RUBY_PROMPT_PREFIX="with${envcolor} "
ZSH_THEME_RUBY_PROMPT_SUFFIX="%{$reset_color%}"
ZSH_THEME_RVM_PROMPT_OPTIONS="v g"

# virtualenv prompt settings
ZSH_THEME_VIRTUALENV_PREFIX=" with${envcolor} "
ZSH_THEME_VIRTUALENV_SUFFIX="%{$reset_color%}"

setopt prompt_subst
PROMPT="${purple}%n${pcname}${hotpink}@${pcname}%m%{$reset_color%} in ${limegreen}%~%{$reset_color%}\$(virtualenv_prompt_info)\$(ruby_prompt_info)\$vcs_info_msg_0_${ze_symbol_color} ${ze_symbol}%{$reset_color%} "