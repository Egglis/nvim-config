#!/usr/bin/env bash
# Links ~/.zshrc to shell/.zshrc in this checkout, and offers zsh as the login shell.
# Safe to run again. An existing ~/.zshrc that isn't the link is kept as ~/.zshrc.bak.
# SETUP_YES=1 (setup.sh --yes) changes the login shell without asking.
set -u

source=$(readlink -f "$(dirname "$(readlink -f "$0")")/.zshrc")
target="$HOME/.zshrc"

if [ -L "$target" ] && [ "$(readlink -f "$target")" = "$source" ]; then
  echo "ok $target"
else
  if [ -e "$target" ] || [ -L "$target" ]; then
    mv -f "$target" "$target.bak" || exit 1
    echo "Kept the old profile as $target.bak"
  fi
  ln -s "$source" "$target" || exit 1
  echo "Linked $target -> $source"
fi

zsh_path=$(command -v zsh)
if [ -n "$zsh_path" ] && [ -r /etc/shells ]; then
  zsh_path=$(grep -m1 '/zsh$' /etc/shells || echo "$zsh_path")
fi
login_shell=$(getent passwd "$USER" | cut -d: -f7)
if [ -z "$zsh_path" ]; then
  echo "zsh is not installed yet; run setup again after installing it to make it the login shell"
elif [ "$(basename "$login_shell")" = zsh ]; then
  echo "ok login shell $login_shell"
else
  cmd=(sudo usermod -s "$zsh_path" "$USER")
  answer=n
  if [ "${SETUP_YES:-}" = 1 ]; then
    answer=y
  elif [ -t 0 ]; then
    read -r -p "Make zsh your login shell (now $login_shell)? [y/N] " answer
  fi
  case $answer in
    [yY]*)
      "${cmd[@]}" || exit 1
      echo "Login shell is now $zsh_path (applies to new sessions)"
      ;;
    *) echo "Login shell left as $login_shell; to change it: ${cmd[*]}" ;;
  esac
fi
