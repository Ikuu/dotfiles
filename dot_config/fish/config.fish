source /usr/share/cachyos-fish-config/cachyos-config.fish
source ~/.config/fzf/config.fzf

set -gx EDITOR micro
set -gx ANDROID_HOME ~/Android/Sdk
fish_add_path $ANDROID_HOME/cmdline-tools/latest/bin

# overwrite greeting
# potentially disabling fastfetch
function fish_greeting
end
#

fzf --fish | source
starship init fish | source
zoxide init --cmd cd fish | source
