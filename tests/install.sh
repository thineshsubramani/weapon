#!/usr/bin/env bash
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/space home"
unset ZDOTDIR
mkdir -p "$HOME"
cd "$HOME"
install="$root/install.sh"
echo 'export ORIGINAL=yes' >.bashrc
ln -s missing .zshrc
"$install" --dry-run all --exclude nvim
[[ ! -e .bashrc.before-weapon && ! -L .bashrc ]]
"$install" all --exclude nvim
"$install" zsh bash
bash -ic '[[ $ORIGINAL == yes ]] && alias gop rup bap ep np s'
zsh -ic 'alias gop rup bap ep np s'
"$install" --rollback bash
[[ ! -L .bashrc && $(cat .bashrc) == 'export ORIGINAL=yes' ]]
"$install" --rollback zsh
[[ $(readlink .zshrc) == missing ]]
rm .zshrc
"$install" zsh
"$install" --rollback zsh
[[ ! -L .zshrc && ! -e .zshrc ]]
ln -s "$root" ./checkout
ln -s checkout/.zshrc .zshrc
if "$install" zsh; then exit 1; fi
[[ $(readlink .zshrc) == checkout/.zshrc ]]
rm .zshrc checkout
touch .zshrc.before-weapon
if "$install" bash zsh; then exit 1; fi
[[ ! -L .bashrc ]]
"$install" bash
rm .bashrc
echo local >.bashrc
if "$install" --rollback bash; then exit 1; fi
[[ $(cat .bashrc) == local && $(cat .bashrc.before-weapon) == 'export ORIGINAL=yes' ]]
echo 'Shell install and rollback passed'
