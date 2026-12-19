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
if [ "${1:-}" = --shell ]; then
  shift
  exec zsh -f "$@"
fi
exec nvim "$@"
