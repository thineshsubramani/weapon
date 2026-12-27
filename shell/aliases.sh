# Shared by interactive Bash and Zsh. Project paths are relative to this user's home.
alias gop='cd ~/Documents/projects/golang/algo-expert && nvim'
alias rup='cd ~/Documents/projects/rust/algo-expert && nvim'
alias bap='cd ~/Documents/projects/bash && nvim'
alias ep='cd ~/Documents/projects/engineer-expert && nvim'
alias np='cd ~/.config/nvim && nvim'
if [ "$HOME" = /home/thinesh40 ]; then
  alias s='/home/thinesh40/go/bin/sheet'
elif [ -x "$HOME/go/bin/sheet" ]; then
  alias s='"$HOME/go/bin/sheet"'
else
  alias s='sheet'
fi
