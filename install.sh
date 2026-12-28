#!/usr/bin/env bash
# Link user configuration and optionally install a user font. Never install packages or change the login shell.
set -eu
umask 077
root=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
modules=(bash zsh nvim)
usage() {
  echo "Usage: ./install.sh [--mobile|--legacy] [--dry-run|--status|--rollback|--doctor] all|bash|zsh|nvim|fonts ... [--exclude bash,zsh]"
  echo "Optional: ./install.sh fonts or ./install.sh all fonts (all alone skips fonts)"
}
known() { [[ " ${modules[*]} fonts " == *" $1 "* && $1 != *' '* ]]; }
die() { echo "weapon: $*" >&2; exit 1; }
exists() { [[ -e $1 || -L $1 ]]; }
case ${LEGACY:-0} in
  0) profile=default ;;
  1) profile=legacy ;;
  *) die 'LEGACY must be 0 or 1' ;;
esac
explicit=no
mode=install
selected=()
exclude=,
while (($#)); do
  case $1 in
    --help|-h) usage; exit 0 ;;
    --Beta|--beta|--default) profile=default; explicit=yes ;;
    --mobile) profile=mobile; explicit=yes ;;
    --legacy|--Legacy|LEGACY=1) profile=legacy; explicit=yes ;;
    --dry-run|--status|--rollback|--doctor)
      [[ $mode == install ]] || die 'choose only one action'
      mode=${1#--} ;;
    --exclude)
      shift
      IFS=, read -ra skip <<< "${1:?missing exclusions}"
      for m in "${skip[@]}"; do known "$m" || die "unknown module $m"; exclude+="$m,"; done ;;
    font) selected+=(fonts) ;;
    all) selected+=("${modules[@]}") ;;
    *) known "$1" || die "unknown module $1"; selected+=("$1") ;;
  esac
  shift
done
if [[ $mode == doctor ]]; then
  bash "$root/scripts/doctor.sh"
  exit $?
fi
if [[ ( $explicit == yes || $profile == legacy ) && $mode != status && ${#selected[@]} == 0 ]]; then selected=(nvim); fi
if [[ $mode == status && ${#selected[@]} == 0 ]]; then selected=("${modules[@]}" fonts); fi
if (( ! ${#selected[@]} )); then usage; exit 0; fi

# The state records whether this link originally replaced anything, including
# dangling symlinks. Never restore a stray backup or remove a foreign link.
shell_paths() {
  src="$root/.${1}rc"
  dst="$HOME/.${1}rc"
  backup="$dst.before-weapon"
  state="$dst.weapon-state"
}
shell_status() {
  if [[ -L $dst && $(readlink "$dst") == "$src" ]]; then
    if [[ -f $state && ! -L $state ]]; then echo linked; else echo untracked; fi
  elif [[ $dst -ef $src ]]; then echo untracked
  elif exists "$state" || exists "$backup"; then echo conflict
  else echo unmanaged; fi
}
restore_shell() {
  shell_paths "$1"
  [[ $(shell_status) == linked ]] || return 1
  case $(cat "$state") in
    original)
      exists "$backup" || return 1
      rm "$dst" || return 1
      mv "$backup" "$dst" || { ln -s "$src" "$dst"; return 1; } ;;
    absent)
      ! exists "$backup" || return 1
      rm "$dst" || return 1 ;;
    *) return 1 ;;
  esac
  rm "$state"
}
link_shell() {
  shell_paths "$1"
  local prior=absent
  exists "$dst" && prior=original
  (set -C; echo "$prior" > "$state") || return 1
  if [[ $prior == original ]]; then
    mv "$dst" "$backup" || { rm "$state"; return 1; }
  fi
  if ! ln -s "$src" "$dst"; then
    if [[ $prior == original ]]; then mv "$backup" "$dst" || return 1; fi
    rm "$state"
    return 1
  fi
}
editor() {
  nvim -l "$root/install.lua" "--$profile" "$@"
}
prior_profile=unmanaged
font_module() {
  local platform=linux
  if [[ -n ${TERMUX_VERSION:-} || -n ${TERMUX_APP__APP_VERSION_NAME:-} || ${PREFIX:-} == */com.termux/files/usr ]]; then
    platform=termux
  fi
  bash "$root/scripts/font.sh" "$platform" "$@"
}
pending=()
font_pending=no
seen=,
for m in "${selected[@]}"; do
  [[ $exclude != *",$m,"* && $seen != *",$m,"* ]] || continue
  seen+="$m,"
  if [[ $m == fonts ]]; then
    status=$(font_module --status)
    echo "fonts: $status"
    [[ $mode != status ]] || continue
    if [[ $mode == rollback ]]; then
      [[ $status != unmanaged ]] || continue
      [[ $status == installed ]] || die "check font or backup"
    else
      [[ $status != installed ]] || continue
      [[ $status == unmanaged ]] || die "check font or backup"
      font_module --dry-run
    fi
    font_pending=yes
    continue
  fi
  if [[ $m == nvim ]]; then
    if ! command -v nvim >/dev/null; then
      if [[ $mode == status ]]; then echo 'nvim: unavailable'; continue; fi
      die 'Neovim 0.12+ required for nvim. Use --exclude nvim to skip.'
    fi
    status=$(editor --status 2>&1) || die "$status"
    case $status in default|mobile|legacy|unmanaged) prior_profile=$status ;; *) die "$status" ;; esac
    echo "nvim: $status"
    [[ $mode != status ]] || continue
    if [[ $mode == rollback ]]; then
      [[ $status != unmanaged ]] || continue
    else
      [[ $status != "$profile" ]] || continue
      editor --dry-run
    fi
    pending+=(nvim)
    continue
  else
    shell_paths "$m"
    status=$(shell_status)
  fi
  echo "$m: $status"
  [[ $mode != status ]] || continue
  if [[ $mode == rollback ]]; then
    [[ $status != unmanaged ]] || continue
    [[ $status == linked ]] || die "refusing to replace $m ($status)"
  else
    [[ $status != linked ]] || continue
    [[ $status == unmanaged ]] || die "check existing link or backup for $m"
    [[ -f $src && ! -d $dst ]] || die "invalid source or destination for $m"
    echo "Link $dst -> $src"
    if exists "$dst"; then echo "Backup $backup"; fi
  fi
  pending+=("$m")
done
[[ $mode != dry-run && $mode != status ]] || exit 0
if [[ $font_pending == yes ]]; then pending+=(fonts); fi
undo() {
  if [[ $1 == fonts ]]; then font_module --undo; return; fi
  if [[ $1 != nvim ]]; then restore_shell "$1"
  elif [[ $mode == rollback || $prior_profile == unmanaged ]]; then editor --undo
  else nvim -l "$root/install.lua" "--$prior_profile"; fi
}
done_modules=()
for m in "${pending[@]}"; do
  if [[ $mode == rollback ]]; then
    undo "$m" || die "cannot safely restore $m"
    echo "Restored $m"
    continue
  fi
  if [[ $m == fonts ]]; then action=font_module; args=()
  elif [[ $m == nvim ]]; then action=editor; args=()
  else action=link_shell; args=("$m"); fi
  if "$action" "${args[@]}"; then
    done_modules+=("$m")
    echo "Installed $m"
  else
    for previous in "${done_modules[@]}"; do
      undo "$previous" || echo "Check $previous backup" >&2
    done
    die "failed to install $m"
  fi
done
