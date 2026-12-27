# Keep distro defaults and personal settings from before Weapon.
if [[ -r "$HOME/.bashrc.before-weapon" ]]; then
  source "$HOME/.bashrc.before-weapon"
fi
[[ $- == *i* ]] || return 0
_weapon_file=${BASH_SOURCE[0]}
if [[ -L "$_weapon_file" ]]; then
  _weapon_file=$(readlink "$_weapon_file")
fi
source "${_weapon_file%/*}/shell/aliases.sh"
unset _weapon_file
# Docker can run with a host UID that has no entry in /etc/passwd.
if [[ ${WEAPON_OFFLINE:-} == 1 ]]; then PS1='weapon:\w\$ '; fi
if [[ -r "$HOME/.bashrc.local" ]]; then source "$HOME/.bashrc.local"; fi
