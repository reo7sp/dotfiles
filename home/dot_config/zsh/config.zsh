# vim: ft=zsh

# =============================================================================
# env
can-exec() {
  (( $+commands[$1] ))
}

if can-exec brew && [[ :$FPATH: != *:/opt/homebrew/share/zsh/site-functions:* ]]; then
  eval "$(cd -- "$HOME" && brew shellenv zsh)"
fi

typeset -U PATH path
export PATH="\
$HOME/.local/bin:\
$HOME/.pyenv/bin:\
/usr/local/bin:\
/usr/local/sbin:\
/opt/homebrew/bin:\
/opt/homebrew/sbin:\
/Applications/Sublime Text.app/Contents/SharedSupport/bin:\
/Applications/Sublime Merge.app/Contents/SharedSupport/bin:\
/usr/bin:\
/usr/sbin:\
/bin:\
/sbin:\
$PATH"

export LC_ALL=en_US.UTF-8
export LANG=en_US.UTF-8
export SHELL_SESSIONS_DISABLE=1

if [[ -n $SSH_CLIENT || -n $SSH_TTY || -n $SSH_CONNECTION ]]; then
  export IS_SSH=1
else
  export IS_SSH=0
fi

if [[ $OSTYPE == linux* && $HOST == lima-* ]]; then
  export IS_LIMA=1
else
  export IS_LIMA=0
fi

if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  if (( ! IS_SSH )) && [[ $TERM == 'xterm-kitty' ]]; then
    echo -ne '\e[5 q'   # blinking cursor beam
    echo -ne '\e]2;~\a' # title "~"
  fi
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

if [[ $OSTYPE == darwin* ]]; then
  export IS_MACOS=1
else
  export IS_MACOS=0
fi

if (( IS_MACOS )) && [[ $TERM == 'xterm-kitty' && -f "$HOME/.terminfo/78/xterm-kitty" ]]; then
  export TERMINFO="$HOME/.terminfo"
fi

if can-exec nvim; then
  export EDITOR='nvim'
else
  export EDITOR='vim'
fi

export DOCUMENTS_HOME="${DOCUMENTS_HOME:-$HOME/Documents}"

# =============================================================================
# plugins
fpath+=~/.zfunc
fpath+=~/.ya.completion/zsh

export PYENV_ROOT="$HOME/.pyenv"

export NVM_DIR="$HOME/.nvm"
export NVM_LAZY_LOAD=true
export NVM_LAZY_LOAD_EXTRA_COMMANDS=('open-swagger-ui')
export NVM_COMPLETION=true

# [OPTIMIZATION] Перепривязываем autosuggestions после настройки vi-mode, а не перед каждым prompt.
typeset -g ZSH_AUTOSUGGEST_MANUAL_REBIND=1

source "$HOME/.antidote/antidote.zsh"

antidote load

if (( ! IS_SSH && ! IS_LIMA )); then
  antidote load "${ZDOTDIR:-$HOME}/.zsh_editing_plugins.txt"
fi


# =============================================================================
# plugins settings

# -----------------------------------------------------------------------------
# romkatv/powerlevel10k
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

typeset -g POWERLEVEL9K_INSTANT_PROMPT=quiet
typeset -g POWERLEVEL9K_ASDF_SHOW_SYSTEM=false
typeset -g POWERLEVEL9K_PYENV_SHOW_SYSTEM=false
typeset -g POWERLEVEL9K_GOENV_SHOW_SYSTEM=false
typeset -g POWERLEVEL9K_NODENV_SHOW_SYSTEM=false
typeset -g POWERLEVEL9K_NVM_SHOW_SYSTEM=false
typeset -g POWERLEVEL9K_RBENV_SHOW_SYSTEM=false
typeset -g POWERLEVEL9K_LUAENV_SHOW_SYSTEM=false
typeset -g POWERLEVEL9K_JENV_SHOW_SYSTEM=false
typeset -g POWERLEVEL9K_PLENV_SHOW_SYSTEM=false
typeset -g POWERLEVEL9K_PHPENV_SHOW_SYSTEM=false
typeset -g POWERLEVEL9K_SCALAENV_SHOW_SYSTEM=false
typeset -g POWERLEVEL9K_PYENV_SOURCES=(shell)
typeset -g POWERLEVEL9K_VIRTUALENV_SHOW_PYTHON_VERSION=true
typeset -g POWERLEVEL9K_VIRTUALENV_SHOW_WITH_PYENV=true
typeset -g POWERLEVEL9K_BACKGROUND_JOBS_VERBOSE=true

# -----------------------------------------------------------------------------
# jeffreytse/zsh-vi-mode
ZVM_INSERT_MODE_CURSOR=$ZVM_CURSOR_BLINKING_BEAM
ZVM_NORMAL_MODE_CURSOR=$ZVM_CURSOR_BLOCK
ZVM_VISUAL_MODE_CURSOR=$ZVM_CURSOR_BLINKING_BLOCK
ZVM_VISUAL_LINE_MODE_CURSOR=$ZVM_CURSOR_BLINKING_BLOCK
ZVM_OPPEND_MODE_CURSOR=$ZVM_CURSOR_BLINKING_UNDERLINE

_zvm_init() {
  bindkey -M vicmd '^[' undefined-key
}
zvm_after_init_commands+=(_zvm_init)

# [OPTIMIZATION] Меняем форму курсора через case без subshell.
_zvm_set_cursor() {
  local style=${(L)1}
  case $ZVM_TERM in
    xterm*|rxvt*|screen*|tmux*|konsole*|alacritty*|st*|foot*|wezterm)
      case $style in
        $ZVM_CURSOR_BLOCK) style='\e[2 q';;
        $ZVM_CURSOR_UNDERLINE) style='\e[4 q';;
        $ZVM_CURSOR_BEAM) style='\e[6 q';;
        $ZVM_CURSOR_BLINKING_BLOCK) style='\e[1 q';;
        $ZVM_CURSOR_BLINKING_UNDERLINE) style='\e[3 q';;
        $ZVM_CURSOR_BLINKING_BEAM) style='\e[5 q';;
        $ZVM_CURSOR_USER_DEFAULT) style='\e[0 q';;
      esac
      ;;
    *) style='\e[0 q';;
  esac
  if [[ $style == '\e[0 q' ]]; then
    local old_style
    case $ZVM_MODE in
      $ZVM_MODE_INSERT) old_style=$ZVM_INSERT_MODE_CURSOR;;
      $ZVM_MODE_NORMAL) old_style=$ZVM_NORMAL_MODE_CURSOR;;
      $ZVM_MODE_VISUAL) old_style=$ZVM_VISUAL_MODE_CURSOR;;
      $ZVM_MODE_VISUAL_LINE) old_style=$ZVM_VISUAL_LINE_MODE_CURSOR;;
    esac
    [[ $old_style =~ '\e\][0-9]+;.+\a' ]] && style+='\e\e]112\a'
  fi
  zvm_set_cursor "$style"
}

zvm_update_cursor() {
  $ZVM_CURSOR_STYLE_ENABLED || return
  if $ZVM_OPPEND_MODE; then
    _zvm_set_cursor "$ZVM_OPPEND_MODE_CURSOR"
    return
  fi
  case ${1:-$ZVM_MODE} in
    $ZVM_MODE_NORMAL) _zvm_set_cursor "$ZVM_NORMAL_MODE_CURSOR";;
    $ZVM_MODE_INSERT) _zvm_set_cursor "$ZVM_INSERT_MODE_CURSOR";;
    $ZVM_MODE_VISUAL) _zvm_set_cursor "$ZVM_VISUAL_MODE_CURSOR";;
    $ZVM_MODE_VISUAL_LINE) _zvm_set_cursor "$ZVM_VISUAL_LINE_MODE_CURSOR";;
  esac
}

zvm_zle-line-finish() {
  _zvm_set_cursor "$ZVM_CURSOR_USER_DEFAULT"
  zvm_switch_keyword_history=()
}

# -----------------------------------------------------------------------------
# mdumitru/fancy-ctrl-z
_fancy_ctrl_z_with_zvm() {
  fancy-ctrl-z
  zvm_enter_insert_mode
}
_fancy_ctrl_z_with_zvm_init() {
  zvm_define_widget fancy_ctrl_z_with_zvm _fancy_ctrl_z_with_zvm
  zvm_bindkey viins '^Z' fancy_ctrl_z_with_zvm
  zvm_bindkey vicmd '^Z' fancy_ctrl_z_with_zvm
}
zvm_after_init_commands+=(_fancy_ctrl_z_with_zvm_init)

# -----------------------------------------------------------------------------
# zsh-users/zsh-autosuggestions
if (( ! IS_SSH && ! IS_LIMA )); then
  export ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20

  _zsh_autosuggestions_init() {
    bindkey '^ ' autosuggest-accept
    zsh-defer _zsh_autosuggest_bind_widgets
  }
  zvm_after_init_commands+=(_zsh_autosuggestions_init)
  zvm_after_lazy_keybindings_commands+=('zsh-defer _zsh_autosuggest_bind_widgets')
fi

# -----------------------------------------------------------------------------
# zsh-users/zsh-history-substring-search
export HISTORY_SUBSTRING_SEARCH_PREFIXED=1

_zsh_history_substring_search_init() {
  bindkey '^[[A' history-substring-search-up
  bindkey '^[[B' history-substring-search-down
  bindkey '^P' history-substring-search-up
  bindkey '^N' history-substring-search-down
}
zvm_after_init_commands+=(_zsh_history_substring_search_init)

# -----------------------------------------------------------------------------
# zimfw/git
export PATH="$(antidote path reo7sp/zimfw-git)/functions:$PATH"

# -----------------------------------------------------------------------------
# belak/zsh-utils path:completion
compstyle prezto


# =============================================================================
# zsh settings

# -----------------------------------------------------------------------------
# colors
export CLICOLOR=true
export LSCOLORS='exfxcxdxbxegedabagacad'

# -----------------------------------------------------------------------------
# history
export HISTFILE="$HOME/.zsh_history"
export HISTSIZE=10000
export SAVEHIST=$HISTSIZE
# add timestamps to history
setopt EXTENDED_HISTORY
setopt PROMPT_SUBST
setopt CORRECT
setopt COMPLETE_IN_WORD
# adds history
setopt APPEND_HISTORY
# adds history incrementally and share it across sessions
setopt INC_APPEND_HISTORY
setopt SHARE_HISTORY
# don't record dupes in history
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_REDUCE_BLANKS
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_VERIFY
setopt HIST_EXPIRE_DUPS_FIRST

# -----------------------------------------------------------------------------
# glob
unsetopt nomatch

# -----------------------------------------------------------------------------
# keybinds
WORDCHARS=${WORDCHARS/\/}
WORDCHARS=${WORDCHARS/_}
WORDCHARS=${WORDCHARS/|}
WORDCHARS=${WORDCHARS/-}
WORDCHARS=${WORDCHARS/=}
zmodload zsh/complist
bindkey -M menuselect '^[[Z' reverse-menu-complete # shift-tab

_bindkeys() {
  bindkey '^B' backward-char
  bindkey '^F' forward-char
  bindkey '^[b' backward-word
  bindkey '^[f' forward-word
  bindkey '^A' beginning-of-line
  bindkey '^E' end-of-line

  autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
  zle -N up-line-or-beginning-search
  zle -N down-line-or-beginning-search
  bindkey -M viins '^P' up-line-or-beginning-search
  bindkey -M viins '^N' down-line-or-beginning-search
}
zvm_after_init_commands+=(_bindkeys)

if (( IS_MACOS )) && can-exec macism; then
  ZSH_AUTOSUGGEST_IGNORE_WIDGETS+=(.zsh-focus-in .zsh-focus-out)

  _zsh_focus_tracking_enable() {
    printf '\e[?1004h'
  }

  _zsh_focus_tracking_disable() {
    printf '\e[?1004l'
  }

  _zsh_focus_in() {
    macism com.apple.keylayout.ABC > /dev/null 2>&1 &!
  }

  _zsh_focus_out() {
    return 0
  }

  _zsh_precmd_input_source() {
    [[ -n $KITTY_WINDOW_ID && -n $KITTY_LISTEN_ON ]] || return 0
    # Check live focus: focus tracking is disabled while a command runs.
    if kitty @ --to "$KITTY_LISTEN_ON" ls --match "id:$KITTY_WINDOW_ID and state:focused" 2>/dev/null |
        jq -e 'any(.[]; .is_focused)' >/dev/null 2>&1; then
      _zsh_focus_in
    fi
  }

  _zsh_focus_events_init() {
    zle -N .zsh-focus-in _zsh_focus_in
    zle -N .zsh-focus-out _zsh_focus_out
    local keymap
    for keymap in viins vicmd visual viopp isearch command menuselect; do
      bindkey -M "$keymap" $'\e[I' .zsh-focus-in
      bindkey -M "$keymap" $'\e[O' .zsh-focus-out
    done

    autoload -Uz add-zsh-hook
    add-zsh-hook precmd _zsh_focus_tracking_enable
    add-zsh-hook precmd _zsh_precmd_input_source
    add-zsh-hook preexec _zsh_focus_tracking_disable
    _zsh_focus_tracking_enable
  }
  zvm_after_init_commands+=(_zsh_focus_events_init)
fi


# =============================================================================
# aliases & settings

# -----------------------------------------------------------------------------
# general
alias l='ls'
alias lla='ll -a'
alias o='open'
alias w='which'
alias h='history'
alias le='less'

lcd() {
  cd "$(pwd -P)"
}

mkcd() {
  mkdir -p "$@"
  cd "$@"
}

new-tmp() {
  mkcd "$DOCUMENTS_HOME/oneoff-code/$(date '+%Y-%m-%d')"
}

cd-tmps() {
  cd "$DOCUMENTS_HOME/oneoff-code/"
}

rmdir-empty-tmps() {
  local tmp_root="$DOCUMENTS_HOME/oneoff-code"
  [[ -d "$tmp_root" ]] || return 0

  find "$tmp_root" -mindepth 1 -maxdepth 1 -type d -empty -exec rmdir {} +
}

cd-ob() {
  if [[ ! -e ~/obsidian ]]; then
    ln -sf "$HOME/Library/Mobile Documents/iCloud~md~obsidian/Documents/Oleg" ~/obsidian || return 1
  fi
  cd ~/obsidian
}

alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'
alias rgrep='rgrep --color=auto'
alias zgrep='zgrep --color=auto'
alias zfgrep='zfgrep --color=auto'
alias zegrep='zegrep --color=auto'
alias bzgrep='bzgrep --color=auto'
alias bzfgrep='bzfgrep --color=auto'
alias bzegrep='bzegrep --color=auto'

if can-exec colordiff; then
  alias diff='colordiff'
fi

alias rm='rm -f'
alias cp='cp -f'
alias mv='mv -f'

rsync-same() {
  local relative_path="${2#"$HOME"/}"
  rsync -vaR "$HOME/./$relative_path" "$1:~/"
}

alias suz='su -m -c zsh'
alias sudoz="sudo ZDOTDIR=\$HOME PATH=\$PATH zsh"

if (( IS_MACOS )); then
  alias show-ports='lsof -iTCP -sTCP:LISTEN -n -P'
else
  alias show-ports='netstat -tulpn'
fi

alias edit-hosts='sudo vim /etc/hosts'

aliases-ls() {
  cat $(antidote path zimfw/exa)/init.zsh
}

# -----------------------------------------------------------------------------
# zsh
if can-exec direnv; then
  eval "$(direnv hook zsh)"
  functions[_direnv_original_hook]=$functions[_direnv_hook]

  # [OPTIMIZATION] Пропускаем direnv без активного окружения и .envrc/.env в текущем или родительских каталогах.
  _direnv_hook() {
    if [[ -z ${DIRENV_DIR-}${DIRENV_FILE-}${DIRENV_DIFF-} ]]; then
      local directory=$PWD
      while [[ ! -e $directory/.envrc && ! -L $directory/.envrc && ! -e $directory/.env && ! -L $directory/.env ]]; do
        [[ $directory == / ]] && return 0
        directory=${directory:h}
      done
    fi
    _direnv_original_hook "$@"
  }
fi

alias edit-direnv='vim .envrc'
alias edit-envrc='vim .envrc'

alias edit-zsh='vim ~/.config/zsh/config.zsh; source ~/.zshrc'
alias edit-zsh-plugins='vim ~/.zsh_plugins.txt; source ~/.zshrc'
alias edit-zsh-p10k='vim ~/.p10k.zsh; source ~/.zshrc'
alias edit-zshrc='vim ~/.zshrc; source ~/.zshrc'
alias edit-zsh-custom='vim ~/.config/zsh/custom.zsh; source ~/.zshrc'

bak-edit() {
  local result=0
  bak-edit-zshrc "$@" || result=$?
  bak-edit-zsh-custom "$@" || result=$?
  bak-edit-vim-custom "$@" || result=$?
  return "$result"
}

bak-edit-zshrc() {
  if [[ -f "$HOME/.zshrc.bak" ]]; then
    cp "$HOME/.zshrc.bak" "$HOME/.zshrc.bak.2" || return
  fi
  cp "$HOME/.zshrc" "$HOME/.zshrc.bak"
}

rsync-edit-zshrc() {
  rsync -a ~/.zshrc "$1":~/.zshrc
}

bak-edit-zsh-custom() {
  if [[ -f "$HOME/.config/zsh/custom.zsh.bak" ]]; then
    cp "$HOME/.config/zsh/custom.zsh.bak" "$HOME/.config/zsh/custom.zsh.bak.2" || return
  fi
  cp "$HOME/.config/zsh/custom.zsh" "$HOME/.config/zsh/custom.zsh.bak"
}

rsync-edit-zsh-custom() {
  rsync -a ~/.config/zsh/custom.zsh "$1":~/.config/zsh/custom.zsh
}

upgrade-edit-zsh() {
  antidote update
}

clear-cache-edit-zsh() {
  rm -rf \
    "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/compcache" \
    "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/compdump" \
    "${ZDOTDIR:-$HOME}/.zcompcache" \
    "${ZDOTDIR:-$HOME}/.zcompdump"
  exec zsh
}

# -----------------------------------------------------------------------------
# vim
if can-exec nvim; then
  vim() {
    lcd
    nvim "$@"
  }
elif can-exec vim; then
  vim() {
    lcd
    command vim "$@"
  }
fi

if can-exec v; then
  vlang() {
    command v "$@"
  }
fi
alias v='vim'

alias vdiff='vimdiff'

xargs-vim() {
  vim -q -
}
alias xargs-v='xargs-vim'

alias edit-vim='vim ~/.config/nvim/init.lua'
alias edit-vim-plugins='vim ~/.config/nvim/lua/plugins/'
alias edit-vim-commands='vim ~/.config/nvim/lua/commands.lua'
alias edit-vim-settings='vim ~/.config/nvim/lua/settings.lua'
alias edit-vim-custom-plugins='vim ~/.config/nvim/lua/plugins/custom.lua'
alias edit-vim-custom-commands='vim ~/.config/nvim/lua/commands/custom.lua'
alias edit-vim-custom-gopls='vim ~/.config/nvim/bin/custom-gopls'

alias cd-edit-vim='cd ~/.config/nvim/'

bak-edit-vim-custom() {
  local file
  for file in \
    "$HOME/.config/nvim/lua/plugins/custom.lua" \
    "$HOME/.config/nvim/lua/commands/custom.lua" \
    "$HOME/.config/nvim/bin/custom-gopls"; do
    if [[ -f "$file.bak" ]]; then
      cp "$file.bak" "$file.bak.2" || return
    fi
    cp "$file" "$file.bak" || return
  done
}

rsync-edit-vim-custom() {
  local file
  for file in \
    lua/plugins/custom.lua \
    lua/commands/custom.lua \
    bin/custom-gopls; do
    rsync -a "$HOME/.config/nvim/$file" "$1":~/.config/nvim/"$file" || return
  done
}

upgrade-edit-vim() {
  NVIM_SKIP_CUSTOM_PLUGINS=1 nvim --headless "+Lazy! sync" +qa || return
  nvim --headless -c 'autocmd User MasonUpdateAllComplete quitall' -c 'MasonUpdateAll' || return
  nvim --headless "+lua assert(require('nvim-treesitter').update():wait(300000))" +qa || return
  chezmoi re-add "$HOME/.config/nvim/lazy-lock.json" || return
  NVIM_SKIP_INSTALL_PLUGINS=1 chezmoi apply "$HOME/.chezmoiscripts/nvim/install_plugins.sh" || return
}

time-start-vim() {
  vim --startuptime /tmp/startuptime.log "$@" +qa
  cat /tmp/startuptime.log
}

profile-start-vim() {
  vim --cmd 'profile start /tmp/profile.log' --cmd 'profile func *' --cmd 'profile file *' -c 'profdel func *' -c 'profdel file *' "$@" -c 'qa!'
  cat /tmp/profile.log
}

# -----------------------------------------------------------------------------
# yazi
alias lll='yazi'

function cdlll() {
	local tmp cwd; tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
	command yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ "$cwd" != "$PWD" ] && [ -d "$cwd" ] && builtin cd -- "$cwd" || builtin true
	command rm -f -- "$tmp"
}

alias edit-yazi='vim ~/.config/yazi/'

# -----------------------------------------------------------------------------
# kitty
alias icat="kitten icat"
alias title="kitten @ set-tab-title"

alias edit-kitty='vim ~/.config/kitty/kitty.conf'

# -----------------------------------------------------------------------------
# tmux
alias edit-tmux='vim ~/.tmux.conf'

# -----------------------------------------------------------------------------
# ssh
if [[ $TERM == 'xterm-kitty' ]]; then
  alias ssh='TERM=xterm-256color ssh'
fi

alias edit-ssh='vim ~/.ssh/config'

copy-ssh() {
  local public_key="$HOME/.ssh/id_rsa.pub"
  if [[ ! -f "$public_key" ]]; then
    echo "Missing $public_key" >&2
    return 1
  fi

  if can-exec pbcopy; then
    pbcopy < "$public_key"
  elif can-exec wl-copy; then
    wl-copy < "$public_key"
  elif can-exec xclip; then
    xclip -selection clipboard < "$public_key"
  else
    echo "No clipboard command found (pbcopy, wl-copy, or xclip)" >&2
    return 1
  fi
}

# -----------------------------------------------------------------------------
# lima
export LIMA_INSTANCE="ubuntu"
export LIMA_WORKDIR="/home/${USER}.guest"

# -----------------------------------------------------------------------------
# rg
export RIPGREP_CONFIG_PATH="$HOME/.ripgreprc"

alias edit-rg="vim $RIPGREP_CONFIG_PATH"

# -----------------------------------------------------------------------------
# fd
if can-exec fdfind; then
  FD_BIN=fdfind
else
  FD_BIN=fd
fi

export FD_OPTIONS='--no-require-git'

fd() {
  command "$FD_BIN" $FD_OPTIONS "$@"
}

# -----------------------------------------------------------------------------
# zoxide
if can-exec zoxide; then
  zvm_after_init_commands+=('eval "$(zoxide init zsh)"')
fi

alias zr='zoxide remove "$PWD"'
alias ze='zoxide edit'

# -----------------------------------------------------------------------------
# fzf
export FZF_DEFAULT_OPTS='--color=light --layout=reverse'
export FZF_DEFAULT_COMMAND="$FD_BIN $FD_OPTIONS --type f --strip-cwd-prefix"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"

if can-exec fzf; then
  zvm_after_init_commands+=('source <(fzf --zsh 2>/dev/null)')
fi

alias f='fzf'

_fzf_open() {
  local selected
  selected=$(fzf) || return
  [[ -n $selected ]] || return
  "$@" "$selected"
}

catf() {
  _fzf_open cat
}

batf() {
  _fzf_open bat
}

lessf() {
  _fzf_open less
}

vimf() {
  lcd
  _fzf_open "$EDITOR"
}
alias vf='vimf'

tf() {
  lcd
  _fzf_open subl
}

cdf() {
  cd "$(find . -type d -not -path '*/\.*' -print 2> /dev/null | fzf)"
}

# -----------------------------------------------------------------------------
# git
alias gg='lazygit'

alias gbd='gb -D'
gbdr() {
  echo "$@" | xargs -n1 git branch -D
  echo "$@" | xargs -n1 -P0 git push origin --delete
}
gbdm() {
  local default_branch branch
  default_branch=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD) || return
  git fetch origin || return

  while IFS= read -r branch; do
    [[ "$branch" == "${default_branch#origin/}" ]] && continue
    git branch -d -- "$branch"
  done < <(git for-each-ref --merged "$default_branch" --format='%(refname:short)' refs/heads)
}
alias gb-all="find . -maxdepth 1 -type d | xargs -n1 -t -I{} git -C '{}' branch"

alias gcom='gco master'
alias gcomm='gco origin/master'
alias gcoh='gco HEAD'
gcoi() {
  local branch
  branch=$(git for-each-ref --sort=-committerdate --format='%(refname:short)' refs/heads | fzf --no-multi) || return
  [[ -n $branch ]] || return

  git checkout "$branch"
}
gcsd() {
  gcs "$@" | delta --side-by-side
}
alias gcst='gcs --ext-diff'
alias gcsn='gcs --name-only --pretty=""'
alias gcss='git rev-parse HEAD'
alias gcsj='git show --no-patch'
alias gcsk='git show --stat'
alias gcu='git add -A && git commit --amend --reuse-message HEAD'
alias gc-wip="git commit -m 'wip'"
alias gc-fix="git commit -m 'fix'"
alias gc-upd="git commit -m 'update'"
alias gc-kik="git commit -m 'kik'"
alias gcp='git cherry-pick'
alias gcpa='git cherry-pick --abort'
alias gcpc='git cherry-pick --continue'

gfcd() {
  local repo=$1
  local dir=$2

  if [[ -z "$dir" ]]; then
    dir=${repo##*/}
    dir=${dir%.git}
  fi

  git clone "$repo" "$dir"
  cd "$dir"
}
alias gfm-all='find . -maxdepth 1 -type d ! -name . | sort -R | while read -r d; do echo "$d:"; git -C "$d" pull; sleep 2; done'
alias gfr-all='find . -maxdepth 1 -type d ! -name . | sort -R | while read -r d; do echo "$d:"; git -C "$d" pull --rebase; sleep 2; done'

alias giaa='git add -A :/'

alias gww='gws'
gwdd() {
  gwd "$@" | delta --side-by-side
}
alias gwdt='gwd --ext-diff'
alias gwdn='gwd --name-only'
alias gwdh='gwd HEAD'
gwddh() {
  gwd HEAD "$@" | delta --side-by-side
}
alias gwdth='gwdt HEAD'
alias gwdnh='gwdn HEAD'

git-default-branch() {
  git symbolic-ref refs/remotes/origin/HEAD | cut -f4 -d/
}

glab-cd() {
  local repo=$1
  local dir=$2

  if [[ -z "$dir" ]]; then
    dir=${repo##*/}
    dir=${dir%.git}
  fi

  glab repo clone "$repo" "$dir"
  cd "$dir"
}

gh-cd() {
  local repo=$1
  local dir=$2

  if [[ -z "$dir" ]]; then
    dir=${repo##*/}
    dir=${dir%.git}
  fi

  gh repo clone "$repo" "$dir"
  cd "$dir"
}

git-fix-macos() {
  # 1) Очищаем существующие fetch правила
  echo "🔧 Очищаю существующие fetch правила..."
  git config --unset-all remote.origin.fetch 2>/dev/null || true
  git config --add remote.origin.fetch "+refs/heads/*:refs/remotes/origin/*"
  git config --add remote.origin.fetch "+refs/tags/*:refs/tags/*"

  # 2) Получаем список удаленных ссылок
  echo "📡 Получаю список удаленных ссылок..."
  remote_heads=$(git ls-remote --heads origin)
  remote_tags=$(git ls-remote --tags --refs origin)

  # 3) Анализирую ветки
  echo "🌿 Анализирую ветки..."
  branch_dups=$(echo "$remote_heads" | awk '/refs\/heads\// {print $2}' \
    | sed 's#refs/heads/##' | awk '{print tolower($0)}' | sort | uniq -d)

  if [ -n "$branch_dups" ]; then
    count=0
    total=$(echo "$branch_dups" | wc -l)
    echo "$branch_dups" | while read -r dup; do
      count=$((count + 1))
      echo "[$count/$total] Обрабатываю конфликт имён веток: $dup"

      variants=$(echo "$remote_heads" | awk -v d="$dup" '/refs\/heads\// {
        name = $2; gsub(/refs\/heads\//, "", name);
        if (tolower(name) == d) print name
      }')

      canonical=""
      for v in ${(f)variants}; do
        if [ "$v" = "$dup" ]; then
          canonical="$v"
          break
        fi
      done
      if [ -z "$canonical" ]; then
        canonical="${variants%%$'\n'*}"
      fi

      echo "  ✅ Оставляю: $canonical"
      for v in ${(f)variants}; do
        if [ "$v" != "$canonical" ]; then
          echo "  ❌ Исключаю: $v"
          git config --add remote.origin.fetch "^refs/heads/$v"
        fi
      done
    done
  fi

  # 4) Анализирую теги
  echo "🏷️ Анализирую теги..."
  tag_dups=$(echo "$remote_tags" | awk '/refs\/tags\// {print $2}' \
    | sed 's#refs/tags/##' \
    | awk '{print tolower($0)}' | sort | uniq -d)

  if [ -n "$tag_dups" ]; then
    count=0
    total=$(echo "$tag_dups" | wc -l)
    echo "$tag_dups" | while read -r dup; do
      count=$((count + 1))
      echo "[$count/$total] Обрабатываю конфликт имён тегов: $dup"

      variants=$(echo "$remote_tags" | awk -v d="$dup" '/refs\/tags\// {
        name = $2; gsub(/refs\/tags\//, "", name);
        if (tolower(name) == d) print name
      }')

      canonical=""
      for v in ${(f)variants}; do
        if [ "$v" = "$dup" ]; then
          canonical="$v"
          break
        fi
      done
      if [ -z "$canonical" ]; then
        canonical="${variants%%$'\n'*}"
      fi

      echo "  ✅ Оставляю тег: $canonical"
      for v in ${(f)variants}; do
        if [ "$v" != "$canonical" ]; then
          echo "  ❌ Исключаю тег: $v"
          git config --add remote.origin.fetch "^refs/tags/$v"
        fi
      done
    done
  fi

  # 5) Очищаю локальные ссылки
  echo "🧹 Очищаю локальные ссылки..."
  rm -f .git/packed-refs.lock .git/refs/remotes/origin/*.lock .git/refs/tags/*.lock
  rm -rf .git/refs/remotes/origin .git/refs/tags 2>/dev/null || true
  mkdir -p .git/refs/remotes/origin .git/refs/tags

  # 6) Выполняю fetch
  echo "📥 Выполняю fetch..."
  git fetch --prune origin
}

aliases-git() {
  cat $(antidote path reo7sp/zimfw-git)/init.zsh
}

alias edit-git-config='vim ~/.gitconfig'
alias edit-git-ignore='vim ~/.gitignore_global'
alias edit-lazygit='vim ~/.config/lazygit/config.yml'
alias edit-lazygit-sh='vim ~/.config/lazygit/shell.sh'

# -----------------------------------------------------------------------------
# arc
alias aa='lazyarc'

alias ab='arc branch'
alias abc='arc checkout -b'
alias abd='arc branch -d'
alias abdf='arc branch -D'
abdm() {
  setopt localoptions pipefail
  local branches merged owner prs branch head remote pr current_head
  local delete_status=0
  local -A reviews

  arc fetch trunk || return
  merged=$(arc branch --merged arcadia/trunk --json | jq -r '.[].name') || return
  branches=$(arc branch -vv --json | jq -r '
    .[] | select(.local and (.current | not) and .name != "trunk")
    | [.name, .commit.id, ((.remote // "") | sub("^arcadia/"; ""))] | @tsv
  ') || return

  while IFS=$'\t' read -r branch head remote; do
    [[ -n $branch && -n $head ]] || continue
    if ! grep -Fxq -- "$branch" <<< "$merged"; then
      [[ $remote == users/*/* ]] || continue
      owner=${remote#users/}
      owner=${owner%%/*}
      if (( ! ${+reviews[$owner]} )); then
        prs=$(arc pr list --author "$owner" --status all --limit 500 --json |
          jq -sc 'group_by(.from_branch) | map(max_by(.id)) |
            map(select(.status == "merged" and .to_branch == "trunk")) |
            INDEX(.from_branch)') || return
        reviews[$owner]=$prs
      fi
      pr=$(jq -r --arg remote "$remote" '.[$remote].from_id // empty' <<< "${reviews[$owner]}") || return
      [[ -n $pr ]] || continue
      if [[ $pr != "$head" ]]; then
        printf 'Skipping %s (merged PR has a different commit)\n' "$branch" >&2
        continue
      fi
    fi

    current_head=$(arc rev-parse "$branch") || return
    [[ $current_head == "$head" ]] || return 1
    arc branch -d "$branch" || delete_status=$?
  done <<< "$branches"
  return "$delete_status"
}
alias abl='arc branch -v'

alias ac='arc commit'
alias aca='arc commit --all'
alias acm='arc commit --message'
alias aco='arc checkout'
acoi() {
  local branch
  branch=$(arc branch --list | sed 's/^[*[:space:]]*//' | fzf --no-multi) || return
  [[ -n $branch ]] || return

  arc checkout "$branch"
}
alias acom='arc checkout trunk'
alias acf='arc commit --amend --no-edit'
alias acF='arc commit --amend'
alias acp='arc cherry-pick'
alias acpa='arc cherry-pick --abort'
alias acpc='arc cherry-pick --continue'
alias acr='arc revert'
acs() {
  arc show --git "$@" | delta
}
acsc() {
  arc show --git "$@" | _arc_filter_diff_without_tests | delta
}
acsd() {
  arc show --git "$@" | delta --side-by-side
}
acsdc() {
  arc show --git "$@" | _arc_filter_diff_without_tests | delta --side-by-side
}
acst() {
  local commit="${1:-HEAD}"
  (( $# )) && shift
  arc difftool -t difft "${commit}^" "$commit" "$@"
}
acstc() {
  local commit="${1:-HEAD}" names file
  local -a files
  (( $# )) && shift
  names=$(arc diff --git --name-only --relative=. "${commit}^" "$commit" "$@") || return
  for file in "${(@f)names}"; do
    file="${(Q)file}"
    [[ -n "$file" && "${file:t}" != test_* ]] && files+=("$PWD/$file")
  done
  (( ${#files} )) || return 0
  arc difftool -t difft "${commit}^" "$commit" "${files[@]}"
}
alias acsn='arc show --git --name-only'
alias acss='arc rev-parse HEAD'
acsj() {
  arc show --git --quiet "$@" | delta
}
acsk() {
  arc show --git --stat "$@" | delta
}
alias acu='arc add -A && arc commit --amend --no-edit'
alias ac-wip="arc commit -m 'wip'"
alias ac-fix="arc commit -m 'fix'"
alias ac-upd="arc commit -m 'update'"
alias ac-kik="arc commit -m 'kik'"

alias ad='arc ls-files'
alias adc='arc ls-files --cached'
alias adm='arc ls-files --modified'
alias adu='arc ls-files --other'

alias af='arc fetch'
alias afm='arc pull --ff-only'
alias afmm='arc pull --ff-only trunk'
alias afM='arc pull'
alias afr='arc pull --rebase'

alias aia='arc add'
alias aiaa='arc add "$(arc root)/"'
alias air='arc reset'

alias al='arc log'
ald() {
  arc log --patch "$@" | delta --side-by-side
}
alias alo='arc log --oneline'
alias alr='arc reflog'

alias ap='arc push'
alias apf='arc push --force'
alias apr='arc pr'
alias aprc='arc pr create'
alias aprco='arc pr checkout'
alias aprl='arc pr list'
alias aprr='arc pr status'
alias aprs='arc pr view'
alias aprp='arc pr publish'

alias ar='arc rebase'
alias ara='arc rebase --abort'
alias arC='arc rebase --continue'
alias ari='arc rebase --interactive'
alias ars='arc rebase --skip'
alias arm='arc rebase trunk'

alias as='arc stash'
alias asa='arc stash apply'
alias asx='arc stash drop'
alias asl='arc stash list'
alias asp='arc stash pop'
alias ass='arc stash push --include-untracked'
alias asu='arc submit'

alias aww='arc status --short'
awwc() {
  arc status --short "$@" | _arc_filter_status_without_tests
}
alias awS='arc status'
awd() {
  arc diff --git "$@" | delta
}
awdc() {
  arc diff --git "$@" | _arc_filter_diff_without_tests | delta
}
awdd() {
  arc diff --git "$@" | delta --side-by-side
}
awddc() {
  arc diff --git "$@" | _arc_filter_diff_without_tests | delta --side-by-side
}
alias awdt='arc difftool -t difft'
alias awdn='arc diff --git --name-only'
awdnc() {
  arc diff --git --name-only "$@" | _arc_filter_names_without_tests
}
awdh() {
  arc diff --git HEAD "$@" | delta
}
awdhc() {
  arc diff --git HEAD "$@" | _arc_filter_diff_without_tests | delta
}
awddh() {
  arc diff --git HEAD "$@" | delta --side-by-side
}
awddhc() {
  arc diff --git HEAD "$@" | _arc_filter_diff_without_tests | delta --side-by-side
}
awdch() {
  arc diff --git --cached HEAD "$@" | delta
}
awdchc() {
  arc diff --git --cached HEAD "$@" | _arc_filter_diff_without_tests | delta
}
alias awdnh='arc diff --git --name-only HEAD'
awdnhc() {
  arc diff --git --name-only HEAD "$@" | _arc_filter_names_without_tests
}
alias awr='arc reset'
alias awR='arc reset --hard'
alias awc='arc clean --dry-run'
alias awC='arc clean -d'
alias awm='arc mv'
alias awx='arc rm'

_arc_filter_status_without_tests() {
  local line status_path old_file new_file

  while IFS= read -r line; do
    status_path="${line[4,-1]}"
    old_file="${(Q)${status_path%% -> *}}"
    new_file="${(Q)${status_path##* -> }}"
    if [[ "${old_file:t}" != test_* && "${new_file:t}" != test_* ]]; then
      print -r -- "$line"
    fi
  done
}
_arc_filter_diff_without_tests() {
  local -a header_parts
  local block line old_file new_file
  local skip=0

  while IFS= read -r line; do
    if [[ "$line" == "diff --git "* ]]; then
      (( skip )) || print -rn -- "$block"
      block=
      skip=0
      header_parts=("${(z)line}")
      old_file="${(Q)header_parts[3]}"
      new_file="${(Q)header_parts[4]}"
      if [[ "${old_file:t}" == test_* || "${new_file:t}" == test_* ]]; then
        skip=1
      fi
    fi
    block+="$line"$'\n'
  done
  (( skip )) || print -rn -- "$block"
}
_arc_filter_names_without_tests() {
  local file

  while IFS= read -r file; do
    [[ "${file:t}" == test_* ]] || print -r -- "$file"
  done
}

cda() {
  cd "$(arc root 2>/dev/null || printf "%s\n" "$HOME/arcadia")/$1"
}

cata() {
  cat "$(arc root 2>/dev/null || printf "%s\n" "$HOME/arcadia")/$1"
}

bata() {
  bat "$(arc root 2>/dev/null || printf "%s\n" "$HOME/arcadia")/$1"
}

lessa() {
  less "$(arc root 2>/dev/null || printf "%s\n" "$HOME/arcadia")/$1"
}

vima() {
  vim "$(arc root 2>/dev/null || printf "%s\n" "$HOME/arcadia")/$1"
}
alias va='vima'

ta() {
  subl "$(arc root 2>/dev/null || printf "%s\n" "$HOME/arcadia")/$1"
}

arc-mount() {
  local mount_dir mount_status=0

  for mount_dir in "$HOME"/arcadia{,-2,-3,-4}; do
    arc mount "$mount_dir" || mount_status=$?
  done

  return "$mount_status"
}

arc-remount() {
  local original_dir="$PWD" mount_dir mount_status=0
  local -a unmount_options

  case "$#:${1-}" in
    0:) ;;
    1:--force) unmount_options=(--force) ;;
    *) print -u2 'Usage: arc-remount [--force]'; return 2 ;;
  esac

  builtin cd -- "$HOME" || return

  for mount_dir in "$HOME"/arcadia{,-2,-3,-4}; do
    {
      arc unmount "${unmount_options[@]}" "$mount_dir" &&
        arc mount "$mount_dir" &&
        /bin/ls -1 -- "$mount_dir" >/dev/null &&
        print -r -- "Readable: $mount_dir"
    } || mount_status=$?
  done

  builtin cd -- "$original_dir" || return
  return "$mount_status"
}

ab-mounts() {
  setopt localoptions pipefail
  arc mount --list --json | jq -r --arg home "$HOME" '
    INDEX(.[] | select(.status == "mounted"); .mount) as $mounts
    | ["MOUNT", "BRANCH"], (
        ["arcadia", "arcadia-2", "arcadia-3", "arcadia-4"][] as $name
        | [$name, ($mounts[$home + "/" + $name].branch // "-")]
      )
    | @tsv
  ' | column -t -s $'\t'
}

_arc_mount_cd() {
  local target_dir="$1" arc_root current_dir

  if arc_root=$(arc root 2>/dev/null); then
    arc_root=${arc_root:A}
    current_dir=${PWD:A}
    target_dir+="${current_dir#"$arc_root"}"
  fi

  cd -- "$target_dir"
}

alias cda1='_arc_mount_cd "$HOME/arcadia"'
alias cda2='_arc_mount_cd "$HOME/arcadia-2"'
alias cda3='_arc_mount_cd "$HOME/arcadia-3"'
alias cda4='_arc_mount_cd "$HOME/arcadia-4"'

_arc_mount_checkout_trunk() {
  (cd -- "$1" && arc checkout trunk)
}

alias acom1='_arc_mount_checkout_trunk "$HOME/arcadia"'
alias acom2='_arc_mount_checkout_trunk "$HOME/arcadia-2"'
alias acom3='_arc_mount_checkout_trunk "$HOME/arcadia-3"'
alias acom4='_arc_mount_checkout_trunk "$HOME/arcadia-4"'

_arc_mount_pull_trunk() {
  (cd -- "$1" && afmm)
}

afmm-mounts() {
  local mount_dir pull_status=0

  for mount_dir in "$HOME"/arcadia{,-2,-3,-4}; do
    printf '%s\n' "${mount_dir:t}"
    _arc_mount_pull_trunk "$mount_dir" || pull_status=$?
  done

  return "$pull_status"
}

alias afmm1='_arc_mount_pull_trunk "$HOME/arcadia"'
alias afmm2='_arc_mount_pull_trunk "$HOME/arcadia-2"'
alias afmm3='_arc_mount_pull_trunk "$HOME/arcadia-3"'
alias afmm4='_arc_mount_pull_trunk "$HOME/arcadia-4"'

_arc_mount_delete_merged_branches() {
  (cd -- "$1" && abdm)
}

abdm-mounts() {
  local mount_dir delete_status=0

  for mount_dir in "$HOME"/arcadia{,-2,-3,-4}; do
    printf '%s\n' "${mount_dir:t}"
    _arc_mount_delete_merged_branches "$mount_dir" || delete_status=$?
  done

  return "$delete_status"
}

alias abdm1='_arc_mount_delete_merged_branches "$HOME/arcadia"'
alias abdm2='_arc_mount_delete_merged_branches "$HOME/arcadia-2"'
alias abdm3='_arc_mount_delete_merged_branches "$HOME/arcadia-3"'
alias abdm4='_arc_mount_delete_merged_branches "$HOME/arcadia-4"'

# -----------------------------------------------------------------------------
# ya
alias ya='$HOME/arcadia/ya'
alias yg='ya grep'
alias ygr='ya grep --remote'

alias install-ya='sudo ln -sfn "$HOME/arcadia/ya" /usr/local/bin/ya'

# -----------------------------------------------------------------------------
# delta
delta() {
  command delta --config "$HOME/.config/delta/config" "$@"
}
alias deltad='DELTA_FEATURES=+side-by-side delta'

# -----------------------------------------------------------------------------
# difft
export DFT_CONTEXT=10
export DFT_DISPLAY=side-by-side-show-both
export DFT_GRAPH_LIMIT=99999999
export DFT_PARSE_ERROR_LIMIT=9999

# -----------------------------------------------------------------------------
# bat
export BAT_THEME='Catppuccin Latte'
export BAT_PAGING=never

# -----------------------------------------------------------------------------
# tree
alias tree='tree --dirsfirst'

# -----------------------------------------------------------------------------
# sublime text
t() {
  lcd
  if [[ -z $1 ]]; then
    subl .
  else
    subl "$@"
  fi
}

# -----------------------------------------------------------------------------
# sublime merge
m() {
  lcd
  if [[ -z $1 ]]; then
    smerge -n .
  else
    smerge -n "$@"
  fi
}

# -----------------------------------------------------------------------------
# codex
if can-exec codex && [[ "${NO_PROXY_CODEX:-0}" != '1' ]] && ! alias codex &>/dev/null; then
  function codex {
    ALL_PROXY=socks5h://127.0.0.1:1086 command codex "$@"
  }
fi

alias c='codex'

codex-rm-old() {
  local db="${CODEX_HOME:-$HOME/.codex}/state_5.sqlite"
  if [[ ! -f $db ]]; then
    echo "Codex state database not found: $db" >&2
    return 1
  fi

  local cutoff=$(( $(date +%s) - 7 * 86400 ))
  local chats
  chats=$(
    cd -- "${db:h}" || exit
    {
      if [[ -r thread_history_1.sqlite ]]; then
        cat <<'SQL'
ATTACH DATABASE 'file:thread_history_1.sqlite?mode=ro' AS history;
CREATE TEMP VIEW empty_chats AS
SELECT thread_id
FROM history.thread_history_projection_state AS projection
WHERE NOT EXISTS (
  SELECT 1 FROM history.thread_items
  WHERE thread_id = projection.thread_id
    AND item_type IN ('userMessage', 'agentMessage')
);
SQL
      else
        printf '%s\n' 'CREATE TEMP VIEW empty_chats AS SELECT NULL AS thread_id WHERE 0;'
      fi
      cat <<SQL
WITH chats AS (
  SELECT id, cwd, recency_at, max(updated_at, recency_at) AS last_message_at,
         replace(coalesce(
           nullif(trim(name, char(9, 10, 13, 32)), ''),
           nullif(trim(title, char(9, 10, 13, 32)), ''),
           nullif(trim(first_user_message, char(9, 10, 13, 32)), ''),
           nullif(trim(preview, char(9, 10, 13, 32)), '')
         ), char(13), char(10)) AS title
  FROM threads
  WHERE archived = 0
    AND source IN ('cli', 'vscode', 'exec')
    AND attached_thread_parent_id IS NULL
)
SELECT id, cwd,
       CASE
         WHEN title IS NOT NULL THEN substr(title, 1, instr(title || char(10), char(10)) - 1)
         WHEN EXISTS (SELECT 1 FROM empty_chats WHERE thread_id = chats.id) THEN 'Empty chat'
         ELSE '[Untitled chat: ' || id || ']'
       END AS title,
       datetime(last_message_at, 'unixepoch', 'localtime') AS last_message_at
FROM chats
WHERE last_message_at < $cutoff
ORDER BY cwd, recency_at DESC, id;
SQL
    } | sqlite3 -readonly -bail -json -cmd '.timeout 5000' ./state_5.sqlite
  ) || return
  [[ -n $chats ]] || return 0

  local archived archive_status=0
  archived=$(node --input-type=module 3<<<"$chats" <<'JS'
import { spawn } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { createInterface } from 'node:readline';

const chats = JSON.parse(readFileSync(3, 'utf8'));
const server = spawn('codex', ['app-server', '--listen', 'stdio://'], {
  stdio: ['pipe', 'pipe', 'inherit'],
});
const responses = createInterface({ input: server.stdout })[Symbol.asyncIterator]();
const send = (message) => server.stdin.write(JSON.stringify(message) + '\n');
let requestId = 0;

async function request(method, params) {
  const id = ++requestId;
  const timeout = setTimeout(() => server.kill(), 30000);
  try {
    send({ id, method, params });
    for (let response = await responses.next(); !response.done; response = await responses.next()) {
      const message = JSON.parse(response.value);
      if (message.id === id) return message;
    }
    throw new Error(`Codex app-server stopped during ${method}`);
  } finally {
    clearTimeout(timeout);
  }
}

try {
  const initialization = await request('initialize', {
    clientInfo: { name: 'codex-rm-old', version: '1' },
  });
  if (initialization.error) throw new Error(initialization.error.message);
  send({ method: 'initialized' });

  let cwd;
  for (const chat of chats) {
    const response = await request('thread/archive', { threadId: chat.id });
    if (response.error) {
      console.error(`${chat.id}: ${response.error.message}`);
      process.exitCode = 1;
      continue;
    }
    if (chat.cwd !== cwd) {
      if (cwd !== undefined) console.log();
      cwd = chat.cwd;
      console.log(`${cwd}:`);
    }
    console.log(`${chat.title} (last message at ${chat.last_message_at})`);
  }
} finally {
  server.stdin.end();
  server.kill();
}
JS
  ) || archive_status=$?
  [[ -z $archived ]] || echo -E "$archived"

  return "$archive_status"
}

# -----------------------------------------------------------------------------
# claude
if can-exec claude && [[ "${NO_PROXY_CLAUDE:-0}" != '1' ]] && ! alias claude &>/dev/null; then
  function claude {
    ALL_PROXY=socks5h://127.0.0.1:1086 command claude "$@"
  }
fi

# -----------------------------------------------------------------------------
# cursor-agent
if can-exec cursor-agent && [[ "${NO_PROXY_CURSOR:-0}" != '1' ]] && [[ "${NO_PROXY_CURSOR_AGENT:-0}" != '1' ]]; then
  if ! alias cursor-agent &>/dev/null; then
    function cursor-agent {
      ALL_PROXY=socks5h://127.0.0.1:1086 command cursor-agent "$@"
    }
  fi

  if ! alias agent &>/dev/null; then
    function agent {
      ALL_PROXY=socks5h://127.0.0.1:1086 command cursor-agent "$@"
    }
  fi
fi

# -----------------------------------------------------------------------------
# go
export GOTESTSUM_FORMAT=testname

# -----------------------------------------------------------------------------
# python
if can-exec python3 && ! can-exec python; then
  python() {
    python3 "$@"
  }
fi

alias pip='python -m pip'
alias pip2='python2 -m pip'
alias pip3='python3 -m pip'

if can-exec pyenv; then
  lazyload pyenv -- 'eval "$(pyenv init -)"'
fi

alias p='python3'
alias p2='python2'
alias pp='python3 -m ptpython || ptpython'
alias install-pp='pip3 install ptpython --break-system-packages'
alias jn='jupyter notebook'

install-venv() {
  if [[ ! -e "$HOME/venv" ]]; then
    python3 -m venv "$HOME/venv"
  fi
}

# -----------------------------------------------------------------------------
# docker
export DOCKER_BUILDKIT=1

if (( IS_MACOS )) && can-exec colima; then
  export DOCKER_HOST="unix://$HOME/.colima/default/docker.sock"
fi

alias d='docker'
alias dc='docker-compose'

alias install-colima-docker='colima start --vm-type=vz --vz-rosetta --cpus 8 --memory 8'

# -----------------------------------------------------------------------------
# k8s
alias k='kubectl'

# -----------------------------------------------------------------------------
# swagger
alias open-swagger='open-swagger-ui --open'

# -----------------------------------------------------------------------------
# utils
random-string() {
  local arg=$1
  openssl rand -hex "$((arg / 2))"
}

alias timestamp='date +%s'

is-ip-in-net() {
  python3 -c 'import sys; from ipaddress import ip_address, ip_network; print(ip_address(sys.argv[1]) in ip_network(sys.argv[2]))' "$1" "$2"
}

decode-json-data() {
  python3 -c 'import sys,json; sys.stdout.buffer.write(json.load(sys.stdin)["data"].encode("latin1"))'
}

# -----------------------------------------------------------------------------
# encode / decode
encode-url() {
  python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$1"
}

decode-url() {
  python3 -c 'import sys, urllib.parse; print(urllib.parse.unquote_plus(sys.argv[1]))' "$1"
}

encode-html() {
  python3 -c 'import sys, html; print(html.escape(sys.argv[1]))' "$1"
}

decode-html() {
  python3 -c 'import sys, html; print(html.unescape(sys.argv[1]))' "$1"
}

encode-base64() {
  python3 -c 'import sys, base64; sys.stdout.buffer.write(base64.b64encode(sys.argv[1].encode()))' "$1"
}

decode-base64() {
  python3 -c 'import sys, base64; sys.stdout.buffer.write(base64.b64decode(sys.argv[1]))' "$1"
}

# -----------------------------------------------------------------------------
# flags
decode-flags-bin() {
  python3 -c 'import sys; print([f"(1 << {i})" for i, v in enumerate(bin(int(sys.argv[1]))[2:][::-1]) if v == "1"])' "$1"
}

decode-flags-hex() {
  python3 -c 'import sys; print([hex(1 << i) for i, v in enumerate(bin(int(sys.argv[1]))[2:][::-1]) if v == "1"])' "$1"
}

# -----------------------------------------------------------------------------
# markdown
make-markdown() {
  marked "$1" -o "${1%.*}".html --gfm && echo '<style>body { font: 16px sans-serif; width: 720px; margin: 1em auto; } img { width: 100%; }</style>' >> "${1%.*}".html
}

watch-markdown() {
  make-markdown "$1"
  open "${1%.*}".html
  fswatch "$1" | while read; do make-markdown "$1"; done
}

# -----------------------------------------------------------------------------
# plantuml
plantuml-server-start() {
  docker run -d --rm --name plantuml -p 18080:8080 plantuml/plantuml-server:jetty
}

plantuml-server-stop() {
  docker stop plantuml
}

make-plantuml-slow() {
  plantuml -tpng "$1"
}

make-plantuml() {
  curl -sS "http://localhost:18080/png/`cat "$1" | gzip -c | tail -c +11 | base64 | tr ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789/+ 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_- | tr -d '\n'`" > "${1%.*}".png
}

watch-plantuml-slow() {
  make-plantuml-slow "$1"
  open "${1%.*}".png
  fswatch "$1" | while read; do make-plantuml-slow "$1"; done
}

watch-plantuml() {
  make-plantuml "$1"
  open "${1%.*}".png
  fswatch "$1" | while read; do make-plantuml "$1"; done
}

plantuml-editor-start() {
  docker run -d --rm --name plantuml-editor -p 18081:8080 hakenadu/plantuml-editor
}

plantuml-editor-stop() {
  docker stop plantuml-editor
}

# -----------------------------------------------------------------------------
# mermaid
make-mermaid() {
  mmdc -i "$1" -o "${1%.*}".png
}

watch-mermaid() {
  make-mermaid "$1"
  open "${1%.*}".png
  fswatch "$1" | while read; do make-mermaid "$1"; done
}

mermaid-editor-start() {
  docker run -d --rm --name mermaid-editor -p 18082:8080 ghcr.io/mermaid-js/mermaid-live-editor
}

mermaid-editor-stop() {
  docker stop mermaid-editor
}
