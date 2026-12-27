#!/usr/bin/env bash
# Run on the device that draws the terminal, never during Neovim startup.
set -eu
url='https://raw.githubusercontent.com/ryanoasis/nerd-fonts/v3.4.0/patched-fonts/JetBrainsMono/NoLigatures/Regular/JetBrainsMonoNLNerdFontMono-Regular.ttf'
blob=bde439ecd84b522076ad06cb862c4f78cb55a35a
termux=0
case ${1:-} in
  termux) termux=1; file="$HOME/.termux/font.ttf" ;;
  linux) file="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/Weapon-JetBrainsMonoNLNerdFontMono-Regular.ttf" ;;
  *) echo "Usage: $0 linux|termux [--undo]" >&2; exit 2 ;;
esac
backup="$file.before-weapon"
state="$file.weapon-state"
exists() { [[ -e $1 || -L $1 ]]; }
matches() { [[ -f $1 && ! -L $1 ]] && [[ $(git hash-object --no-filters -- "$1") == "$blob" ]]; }
fail() { echo "$*" >&2; exit 1; }
case ${2:-} in
  --status)
    if [[ -f $state && ! -L $state ]] && matches "$file"; then
      case $(cat "$state") in
        original) if exists "$backup"; then echo installed; else echo conflict; fi ;;
        empty) if exists "$backup"; then echo conflict; else echo installed; fi ;;
        *) echo conflict ;;
      esac
    elif exists "$state" || exists "$backup" || [[ -d $file ]]; then echo conflict
    else echo unmanaged; fi
    exit 0 ;;
  --dry-run)
    echo "Install JetBrainsMonoNL Nerd Font Mono -> $file"
    if exists "$file"; then echo "Backup $backup"; fi
    exit 0 ;;
  --undo)
    [[ -f $state && ! -L $state ]] || fail "No Weapon font installation."
    if exists "$file"; then matches "$file" || fail "Font changed. Leaving it untouched."; fi
    case $(cat "$state") in
      original) exists "$backup" || fail "Missing backup"; mv -fT "$backup" "$file" ;;
      empty) rm -f "$file" ;;
      *) fail "Invalid font state" ;;
    esac
    rm -f "$state"
    ;;
  "")
    if exists "$state"; then
      matches "$file" || fail "Font changed. Leaving it untouched."
    else
      exists "$backup" && fail "Backup already exists."
      [[ ! -d $file ]] || fail "Expected a font file."
      mkdir -p "${file%/*}"
      tmp=$(mktemp "$file.XXXXXX")
      trap 'rm -f "$tmp"' EXIT
      curl -fsSL --retry 3 "$url" -o "$tmp"
      matches "$tmp" || fail "Font verification failed."
      if exists "$file"; then
        cp -a "$file" "$backup"
        echo original > "$state"
      else
        echo empty > "$state"
      fi
      mv -fT "$tmp" "$file"
    fi
    ;;
  *) fail "Unknown option: $2" ;;
esac
if (( termux )); then
  if command -v termux-reload-settings >/dev/null; then termux-reload-settings; else echo "Restart Termux."; fi
else
  if command -v fc-cache >/dev/null; then fc-cache -f "${file%/*}"; fi
  if [[ ${2:-} != --undo ]]; then echo "Select JetBrainsMonoNL Nerd Font Mono in your terminal profile."; fi
fi
printf 'Go icon check: \uE627\n'
