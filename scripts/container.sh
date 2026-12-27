#!/bin/sh
set -eu
umask 077
# Support --user UID:GID without making the plugin tree writable or copying it.
data="$HOME/.local/share/nvim"
# NvChad UI v3 opens its news window on every fresh HOME and takes editor focus.
mkdir -p "$data/nvnotify1"
if [ ! -e "$data/lazy" ]; then
  ln -s /opt/weapon/seed/lazy "$data/lazy"
fi
if [ ! -d "$data/base46" ]; then
  cp -R /opt/weapon/seed/base46 "$data/"
fi
link_config() {
  if [ ! -e "$HOME/$2" ] && [ ! -L "$HOME/$2" ]; then
    ln -s "/opt/weapon/$1" "$HOME/$2"
  fi
}
mkdir -p "$HOME/.config"
link_config nvim .config/nvim
link_config .bashrc .bashrc
if [ -f /opt/weapon/.zshrc ]; then
  mkdir -p "$ZSH_CACHE_DIR"
  link_config omz .oh-my-zsh
  link_config .zshrc .zshrc
fi
if [ -t 0 ] && [ ! -w /workspace ]; then
  echo "Weapon: /workspace is not writable. Check the mount mode and host UID/GID." >&2
fi
if [ "$#" -eq 0 ]; then
  exec "$SHELL"
fi
if [ "${1:-}" = --shell ]; then
  shift
  exec "$SHELL" "$@"
fi
if [ "$1" = nvim ]; then shift; fi
exec nvim "$@"
