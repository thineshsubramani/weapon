#!/bin/sh
set -eu
umask 077
# Support --user UID:GID without making the plugin tree writable or copying it.
data="$HOME/.local/share/nvim"
mkdir -p "$data"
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
