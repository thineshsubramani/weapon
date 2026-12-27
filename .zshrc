export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="clean"
plugins=(git zsh-autosuggestions zsh-syntax-highlighting)
# Optional local settings load before Oh My Zsh. Keep highlighting last.
if [[ -r "$HOME/.zshrc.settings" ]]; then source "$HOME/.zshrc.settings"; fi
if [[ -r "$ZSH/oh-my-zsh.sh" ]]; then
  zstyle ':omz:update' mode disabled
  _weapon_plugins=()
  for _weapon_plugin in "${plugins[@]}"; do
    if [[ -d "${ZSH_CUSTOM:-$ZSH/custom}/plugins/$_weapon_plugin" || -d "$ZSH/plugins/$_weapon_plugin" ]]; then
      _weapon_plugins+=("$_weapon_plugin")
    fi
  done
  plugins=("${_weapon_plugins[@]}")
  unset _weapon_plugin _weapon_plugins
  source "$ZSH/oh-my-zsh.sh"
fi
source "${${(%):-%N}:A:h}/shell/aliases.sh"
if [[ -r "$HOME/.zshrc.local" ]]; then source "$HOME/.zshrc.local"; fi
