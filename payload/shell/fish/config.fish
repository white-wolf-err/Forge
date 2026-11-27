# ~/.config/fish/config.fish

# ─────────────────────────────────────────────────────
# 1. ENVIRONMENT & PATHS
# ─────────────────────────────────────────────────────
if command -q fresh
    set -gx EDITOR fresh
else
    set -gx EDITOR nano
end

set -gx VISUAL $EDITOR
set -gx LANG en_US.UTF-8
set -gx XDG_CONFIG_HOME $HOME/.config
set -gx XDG_DATA_HOME $HOME/.local/share
set -gx XDG_CACHE_HOME $HOME/.cache
set -gx CUSTOM_SCRIPTS $HOME/.config/custom-scripts
set -gx NVM_DIR $HOME/.nvm
set -gx EZA_COLORS "im=33"

set -g fish_greeting
set -g fish_history_max_commands 50000

fish_add_path --global $HOME/.local/bin $HOME/bin

status is-interactive; or return

# ─────────────────────────────────────────────────────
# 2. COMPLETION / SHELL BEHAVIOR
# ─────────────────────────────────────────────────────
# Fish already gives you native completion, autosuggestions, and autocd.
set -g fish_color_command green
set -g fish_color_error red
set -g fish_color_param cyan
set -g fish_color_quote yellow
set -g fish_color_valid_path --underline

# ─────────────────────────────────────────────────────
# 3. TOOL INTEGRATIONS — cached like your zshrc
# ─────────────────────────────────────────────────────
function __source_cached --description 'Cache init output from slow shell integrations' --argument-names cache_name bin_name
    set -l cache_dir $XDG_CACHE_HOME/fish
    set -l cache_file $cache_dir/$cache_name.fish
    set -l tmp_file $cache_file.tmp
    set -l bin_path (command -v $bin_name 2>/dev/null)
    set -l refresh_cache 0
    set -l command_to_run $argv[2..-1]

    test -d $cache_dir; or command mkdir -p $cache_dir

    if not test -f $cache_file
        set refresh_cache 1
    else if test -n "$bin_path"; and test $bin_path -nt $cache_file
        set refresh_cache 1
    end

    if test $refresh_cache -eq 1
        if $command_to_run > $tmp_file
            command mv $tmp_file $cache_file
        else
            command rm -f $tmp_file
            test -f $cache_file; and source $cache_file
            return
        end
    end

    test -f $cache_file; and source $cache_file
end

command -q zoxide; and __source_cached zoxide zoxide init fish --cmd cd
command -q direnv; and __source_cached direnv direnv hook fish
command -q starship; and __source_cached starship starship init fish

if command -q pyenv
    set -gx PYENV_ROOT $HOME/.pyenv
    if test -d $PYENV_ROOT/bin
        fish_add_path --global $PYENV_ROOT/bin
    end
    __source_cached pyenv pyenv init - --no-rehash
end

# ─────────────────────────────────────────────────────
# 4. FZF
# ─────────────────────────────────────────────────────
if command -q fzf
    set -gx FZF_DEFAULT_OPTS "\
      --height=40% --layout=reverse --border=rounded \
      --prompt='  ' --pointer='▶' --marker='✓' \
      --color=fg:#f8f8f2,hl:#bd93f9 \
      --color=fg+:#f8f8f2,bg+:#44475a,hl+:#bd93f9 \
      --color=info:#ffb86c,prompt:#50fa7b,pointer:#ff79c6 \
      --color=marker:#ff79c6,spinner:#ffb86c,header:#6272a4"

    if command -q fd
        set -gx FZF_DEFAULT_COMMAND 'fd --type f --hidden --follow --exclude .git'
        set -gx FZF_CTRL_T_COMMAND $FZF_DEFAULT_COMMAND
        set -gx FZF_ALT_C_COMMAND 'fd --type d --hidden --follow --exclude .git'
    else
        set -gx FZF_DEFAULT_COMMAND 'find . -type f -not -path "*/.git/*"'
        set -gx FZF_CTRL_T_COMMAND $FZF_DEFAULT_COMMAND
        set -gx FZF_ALT_C_COMMAND 'find . -type d -not -path "*/.git/*"'
    end

    if command -q eza
        set -gx FZF_ALT_C_OPTS "--preview 'eza --tree --level=2 --color=always {}'"
    else
        set -gx FZF_ALT_C_OPTS "--preview 'ls -la {}'"
    end
end

function __select_directory --description 'Select a directory with fzf'
    if not command -q fzf
        return 1
    end

    set -l preview_cmd 'ls -la {}'
    command -q eza; and set preview_cmd 'eza --tree --level=2 --color=always {}'

    if command -q fd
        fd --type d --hidden --follow --exclude .git |
            fzf --height=40% --layout=reverse --border=rounded --prompt='Dirs> ' --preview $preview_cmd
    else
        find . -type d -not -path '*/.git/*' 2>/dev/null |
            fzf --height=40% --layout=reverse --border=rounded --prompt='Dirs> ' --preview $preview_cmd
    end
end

function fh --description 'Search command history with fzf'
    if not command -q fzf
        commandline -f history-pager
        return
    end

    if test -z "$fish_private_mode"
        builtin history merge
    end

    set -l selected (
        builtin history |
            fzf --height=40% --layout=reverse --border=rounded --prompt='History> ' --query=(commandline)
    )

    if test -n "$selected"
        commandline --replace -- $selected
    end

    commandline -f repaint
end

function __fzf_cd_widget --description 'Change directory with fzf'
    set -l dir (__select_directory)
    if test -n "$dir"
        cd $dir
    end
    commandline -f repaint
end

# ─────────────────────────────────────────────────────
# 5. KEY BINDINGS
# ─────────────────────────────────────────────────────
function fish_user_key_bindings
    fish_default_key_bindings -M insert

    bind home beginning-of-line
    bind end end-of-line
    bind \e\[H beginning-of-line
    bind \e\[F end-of-line
    bind \e\[1\;5D backward-word
    bind \e\[1\;5C forward-word
    bind \ch backward-kill-word
    bind \e\[3\;5~ kill-word
    bind \e\[3~ delete-char
    bind \e\[A history-prefix-search-backward
    bind \e\[B history-prefix-search-forward
    bind \cf fh
    bind \cr fh
    bind \ec __fzf_cd_widget
end

fish_user_key_bindings

# ─────────────────────────────────────────────────────
# 6. ALIASES
# ─────────────────────────────────────────────────────
if command -q fresh
    alias nano 'fresh'
    alias vi 'fresh'
    alias edit 'fresh'
end

alias fucking 'sudo'
alias c 'clear'
alias cl 'clear'
command -q fastfetch; and alias ff 'fastfetch'
alias q 'exit'
command -q zeditor; and alias zed 'zeditor'

if command -q eza
    alias ls 'eza --icons --group-directories-first'
    alias la 'eza -a --icons --group-directories-first'
    alias ll 'eza -lh --icons --group-directories-first --git'
    alias lla 'eza -la --icons --group-directories-first --git'
    alias lt 'eza --tree --icons --level=2'
end

if command -q bat
    alias cat 'bat --paging=never'
    alias less 'bat --paging=always'
end

alias .. 'cd ..'
alias ... 'cd ../..'
alias cp 'cp -iv'
alias mv 'mv -v'
alias rm 'rm -v'
alias mkdir 'mkdir -pv'
alias df 'df -h'
alias du 'du -sh'

# Keep the real `ps` command untouched. Use `pi` for pacman installs.
function pi --wraps 'pacman -S --noconfirm' --description 'Install packages with pacman'
    command sudo pacman -S --noconfirm $argv
end

function pu --wraps 'pacman -Syyu --noconfirm' --description 'Upgrade packages with pacman'
    command sudo pacman -Syyu --noconfirm $argv
end

function pr --wraps 'pacman -Rns --noconfirm' --description 'Remove packages with pacman'
    command sudo pacman -Rns --noconfirm $argv
end

function pq --wraps 'pacman -Qi' --description 'Show package info with pacman'
    command pacman -Qi $argv
end

function pss --wraps 'pacman -Ss' --description 'Search packages with pacman'
    command pacman -Ss $argv
end

function psc --wraps 'pacman -Sc' --description 'Clean pacman cache'
    command sudo pacman -Sc $argv
end

function cleanup --description 'Remove orphaned pacman packages'
    set -l orphans (pacman -Qtdq 2>/dev/null)
    if test (count $orphans) -eq 0
        echo 'No orphan packages found.'
        return 0
    end
    command sudo pacman -Rns $orphans
end

if command -q yay
    function ys --wraps 'yay -S --noconfirm' --description 'Install packages with yay'
        command yay -S --noconfirm $argv
    end

    function yu --wraps 'yay -Syyu' --description 'Upgrade packages with yay'
        command yay -Syyu $argv
    end

    function yr --wraps 'yay -Rns --noconfirm' --description 'Remove packages with yay'
        command yay -Rns --noconfirm $argv
    end

    function yss --wraps 'yay -Ss' --description 'Search packages with yay'
        command yay -Ss $argv
    end

    function clean --wraps 'yay -Sc' --description 'Clean yay cache'
        command yay -Sc $argv
    end

    function orphans --description 'Remove orphaned yay packages'
        set -l orphan_pkgs (yay -Qtdq 2>/dev/null)
        if test (count $orphan_pkgs) -eq 0
            echo 'No orphan packages found.'
            return 0
        end
        command yay -Rns $orphan_pkgs
    end
end

command -q code; and alias codefish 'code ~/.config/fish/config.fish'
command -q fresh; and alias nanofish 'fresh ~/.config/fish/config.fish'
command -q zeditor; and alias zfish 'zeditor ~/.config/fish/config.fish'

function fishrc --description 'Open Fish config in $EDITOR'
    $EDITOR $HOME/.config/fish/config.fish
end

function refish --description 'Reload Fish config'
    source $HOME/.config/fish/config.fish
    clear
    echo '✓ fish config reloaded'
end

# Legacy names from your zsh setup, now pointing at fish.
command -q code; and alias codezsh 'code ~/.config/fish/config.fish'
command -q fresh; and alias nanozsh 'fresh ~/.config/fish/config.fish'
command -q zeditor; and alias zzsh 'zeditor ~/.config/fish/config.fish'

function zshrc --description 'Legacy shortcut for opening Fish config'
    fishrc
end

function rezsh --description 'Legacy shortcut for reloading Fish config'
    refish
end

alias reload 'hyprctl reload && clear && echo "✓ hyprland reloaded"'
command -q zeditor; and alias zhypr 'zeditor ~/.config/hypr/hyprland.conf'
command -q code; and alias codehypr 'code ~/.config/hypr/hyprland.conf'
command -q fresh; and alias nanohypr 'fresh ~/.config/hypr/hyprland.conf'
command -q code; and alias codecolors 'code ~/.config/hypr/modules/colors.conf'
command -q code; and alias codelayout 'code ~/.config/hypr/modules/layout.conf'
command -q code; and alias codewindowrules 'code ~/.config/hypr/modules/windowrules.conf'
command -q code; and alias codecursor 'code ~/.config/hypr/modules/cursor.conf'
command -q code; and alias codeoutputs 'code ~/.config/hypr/modules/outputs.conf'
command -q code; and alias codebinds 'code ~/.config/hypr/modules/binds.conf'
command -q code; and alias cnb 'code ~/.config/hypr/modules/noc-binds.conf'
command -q code; and alias cdb 'code ~/.config/hypr/modules/dmsc-binds.conf'

alias g 'git'
alias ga 'git add'
alias gc 'git clone'
alias gcm 'git commit -m'
alias gp 'git push'
alias gl 'git log --oneline --graph --decorate'
alias gst 'git status'
alias gd 'git diff'

function path --description 'Print PATH entries one per line'
    printf '%s\n' $PATH
end

alias myip 'curl -s ifconfig.me'
alias ports 'ss -tulpn'
alias mem 'free -h'
alias journal 'journalctl -xe'
alias sctl 'sudo systemctl'
alias usctl 'systemctl --user'
command -q btop; and alias top 'btop'
command -q btop; and alias htop 'btop'
alias sstart 'sudo systemctl start'
alias sstop 'sudo systemctl stop'
alias srestart 'sudo systemctl restart'
alias sstatus 'systemctl status'
alias senable 'sudo systemctl enable --now'
alias update 'cachy-update'
alias update-grub 'sudo grub-mkconfig -o /boot/grub/grub.cfg'
alias exe 'chmod +x'

alias cs 'cd $CUSTOM_SCRIPTS'
alias aur 'bash $CUSTOM_SCRIPTS/aur.sh'
alias install 'bash $CUSTOM_SCRIPTS/pacman.sh'
alias edit-scripts 'fresh $CUSTOM_SCRIPTS'
alias list-scripts 'eza -la --icons $CUSTOM_SCRIPTS'
alias font-install 'bash $CUSTOM_SCRIPTS/font-installer.sh'

# Helpers for bash/zsh-only syntax.
function bashc --description 'Run a quoted command string in bash'
    if test (count $argv) -eq 0
        echo "Usage: bashc '[[ -f file ]] && echo ok'"
        return 1
    end
    command bash -lc (string join ' ' -- $argv)
end

function zshc --description 'Run a quoted command string in zsh'
    if test (count $argv) -eq 0
        echo "Usage: zshc 'print -l **/*.txt'"
        return 1
    end
    command zsh -lc (string join ' ' -- $argv)
end

# ─────────────────────────────────────────────────────
# 7. FUNCTIONS
# ─────────────────────────────────────────────────────
function mkcd --description 'mkdir + cd'
    mkdir -p $argv; and cd $argv[-1]
end

function extract --description 'Universal archive extractor'
    if not test -f $argv[1]
        echo "'$argv[1]' is not a file"
        return 1
    end

    switch $argv[1]
        case '*.tar.gz' '*.tgz'
            tar xzf $argv[1]
        case '*.tar.bz2' '*.tbz2'
            tar xjf $argv[1]
        case '*.tar.xz'
            tar xJf $argv[1]
        case '*.tar.zst'
            tar --zstd -xf $argv[1]
        case '*.zip'
            unzip $argv[1]
        case '*.gz'
            gunzip $argv[1]
        case '*.bz2'
            bunzip2 $argv[1]
        case '*.xz'
            unxz $argv[1]
        case '*.zst'
            zstd -d $argv[1]
        case '*.rar'
            unrar x $argv[1]
        case '*.7z'
            7z x $argv[1]
        case '*'
            echo "'$argv[1]': unknown archive format"
            return 1
    end
end

function fcd --description 'Fuzzy cd via fd + fzf'
    set -l dir (__select_directory)
    test -n "$dir"; and cd $dir
end

function fz --description 'Fuzzy jump from zoxide history'
    if not command -q zoxide
        echo 'zoxide is not installed.'
        return 1
    end

    if not command -q fzf
        echo 'fzf is not installed.'
        return 1
    end

    set -l dir (
        zoxide query -l |
            fzf --height=40% --layout=reverse --border=rounded --header 'Jump to recent directory'
    )
    test -n "$dir"; and cd $dir
end

function pacs-install --description 'Fuzzy AUR package install'
    if not command -q yay; or not command -q fzf
        echo 'yay and fzf are required for pacs-install.'
        return 1
    end

    yay -Slq | fzf --multi --preview 'yay -Si {}' | xargs -ro yay -S
end

function puninstall --description 'Fuzzy package uninstall'
    if not command -q fzf
        echo 'fzf is required for puninstall.'
        return 1
    end

    set -l pkgs (
        pacman -Qq |
            fzf -m --preview 'pacman -Qi {}' --header 'Select packages to REMOVE (Tab = multi-select)'
    )

    if test -n "$pkgs"
        echo $pkgs | xargs -ro sudo pacman -Rns
    end
end

function svc --description 'systemctl status <unit>'
    systemctl status $argv[1]
end

function create_user --description 'Interactively create a new system user'
    read -P 'Enter the new username: ' username

    if id $username &>/dev/null
        echo "Error: User '$username' already exists."
        return 1
    end

    set -l groups
    getent group sudo >/dev/null; and set --append groups sudo
    getent group wheel >/dev/null; and set --append groups wheel
    set -l group_list (string join , $groups)
    set -l zsh_path (command -v zsh 2>/dev/null)

    if test -z "$zsh_path"
        set zsh_path /usr/bin/zsh
    end

    echo "Creating user '$username' with groups: "(test -n "$group_list"; and echo $group_list; or echo none)"..."

    if test -n "$group_list"
        command sudo useradd -m -s $zsh_path -G $group_list $username
    else
        command sudo useradd -m -s $zsh_path $username
    end

    if test $status -eq 0
        echo 'User created. Setting password:'
        command sudo passwd $username
        command sudo -u $username xdg-user-dirs-update
        echo "Done! '$username' is ready."
    else
        echo 'Failed to create user.'
        return 1
    end
end

# ─────────────────────────────────────────────────────
# 8. LAZY NVM
# ─────────────────────────────────────────────────────
function __nvm_load --description 'Load nvm on first use'
    functions -q __nvm_loaded; and return 0

    if not test -f /usr/share/nvm/init-nvm.sh
        echo 'nvm init script not found: /usr/share/nvm/init-nvm.sh'
        return 1
    end

    functions -e nvm node npm npx yarn pnpm 2>/dev/null
    source /usr/share/nvm/init-nvm.sh
    function __nvm_loaded; end
end

function nvm
    __nvm_load; and nvm $argv
end

function node
    __nvm_load; and node $argv
end

function npm
    __nvm_load; and npm $argv
end

function npx
    __nvm_load; and npx $argv
end

function yarn
    __nvm_load; and yarn $argv
end

function pnpm
    __nvm_load; and pnpm $argv
end

# ─────────────────────────────────────────────────────
# 9. SECRETS
# ─────────────────────────────────────────────────────
test -f $HOME/.config/fish/secrets.fish; and source $HOME/.config/fish/secrets.fish


# Added by Antigravity CLI installer
set -gx PATH "/home/atomic/.local/bin" $PATH
