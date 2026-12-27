#!/usr/bin/env bash
# No sourcing user rc files, installing dependencies or network requests.
set -u
root=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
result=0
for tool in git bash zsh go cargo python3 sheet; do
  if path=$(command -v "$tool"); then echo "[OK] $tool $path"
  else echo "[WARN] $tool missing"; fi
done
for shell in bash zsh; do
  file="$HOME/.${shell}rc"
  if [[ -L $file && ! -e $file ]]; then echo "[FAIL] Broken link $file"; result=1
  elif [[ $file -ef $root/.${shell}rc ]]; then
    echo "[OK] $file linked"
    if [[ ! -f $file.weapon-state ]] || { [[ $(cat "$file.weapon-state") == original ]] && [[ ! -e $file.before-weapon && ! -L $file.before-weapon ]]; }; then
      echo "[WARN] Check $file backup and state"
    fi
  else echo "[INFO] $file unmanaged"; fi
done
omz="$HOME/.oh-my-zsh"
if [[ -r $omz/oh-my-zsh.sh ]]; then
  echo "[OK] Oh My Zsh"
  for plugin in git zsh-autosuggestions zsh-syntax-highlighting; do
    if [[ -d ${ZSH_CUSTOM:-$omz/custom}/plugins/$plugin || -d $omz/plugins/$plugin ]]; then
      echo "[OK] $plugin"
    else echo "[WARN] $plugin missing"; fi
  done
else echo "[INFO] Oh My Zsh not installed"; fi
bash "$root/install.sh" --status fonts || result=1
if command -v nvim >/dev/null; then
  nvim -l "$root/install.lua" --doctor || result=1
else echo "[FAIL] Neovim missing"; result=1; fi
exit "$result"
