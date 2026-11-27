#!/usr/bin/env bash
# Includes this checkout's git settings from the global git config: git/config and git/linux.config,
# plus git/wsl.config inside WSL. Adds each include once; everything else in ~/.gitconfig is kept.
# Asks for user.name/user.email when unset (interactive, not SETUP_YES=1), else prints the commands.
set -u

dir=$(readlink -f "$(dirname "$(readlink -f "$0")")")

is_wsl() {
  [ -n "${WSL_DISTRO_NAME:-}" ] || [ -e /proc/sys/fs/binfmt_misc/WSLInterop ]
}

files=("$dir/config" "$dir/linux.config")
is_wsl && files+=("$dir/wsl.config")

fail=0
for f in "${files[@]}"; do
  if git config --global --get-all include.path | grep -Fxq -- "$f"; then
    echo "ok include $f"
  elif git config --global --add include.path "$f"; then
    echo "Added include $f"
  else
    fail=1
  fi
done

for key in name email; do
  [ -n "$(git config --global "user.$key")" ] && continue
  value=
  if [ "${SETUP_YES:-}" != 1 ] && [ -t 0 ]; then
    read -r -p "git user.$key: " value
  fi
  if [ -n "$value" ]; then
    git config --global "user.$key" "$value" || fail=1
  else
    echo "git user.$key is not set; to set it: git config --global user.$key \"<$key>\""
  fi
done

exit "$fail"
