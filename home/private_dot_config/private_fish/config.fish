# andxyz fish conf

set -g fish_greeting # Disable welcome msg

fish_add_path ~/bin
fish_add_path ~/.local/bin

mkdir -p ~/.config ~/.local/share ~/.local/state ~/.cache
set -Ux XDG_CONFIG_HOME "$HOME/.config"
set -Ux XDG_DATA_HOME   "$HOME/.local/share"
set -Ux XDG_STATE_HOME  "$HOME/.local/state"
set -Ux XDG_CACHE_HOME  "$HOME/.cache"

###
# OSX specific
###
set -Ux CAROOT "$HOME/Library/Application Support/mkcert"

if status is-interactive
  # Commands to run in interactive sessions can go here
  eval "$(/opt/homebrew/bin/brew shellenv)"
  claude-complete _carapace fish | source
  source "$HOME/.cargo/env.fish"
  
  ###
  # OSX specific
  ###
  alias htop="sudo /opt/homebrew/bin/htop"

  oh-my-posh init fish --config ~/.config/oh-my-posh/config.omp.json | source
end
