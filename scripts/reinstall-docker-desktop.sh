#!/usr/bin/env bash
# Finish Docker Desktop uninstall on macOS, then reinstall via Homebrew.
# Run this in Terminal.app (not Cursor) so sudo can prompt for your password:
#   bash ~/Personal/portfolio-combined/portfolio-data/scripts/reinstall-docker-desktop.sh
set -euo pipefail

echo "== Quit any Docker leftovers =="
osascript -e 'quit app "Docker"' 2>/dev/null || true
osascript -e 'quit app "Docker Desktop"' 2>/dev/null || true
pkill -f 'Docker Desktop' 2>/dev/null || true
pkill -f 'com.docker' 2>/dev/null || true
sleep 2

echo "== Remove app if still present =="
sudo rm -rf /Applications/Docker.app

echo "== Remove CLI symlinks =="
sudo rm -f \
  /usr/local/bin/docker \
  /usr/local/bin/docker-compose \
  /usr/local/bin/docker-credential-desktop \
  /usr/local/bin/docker-credential-osxkeychain \
  /usr/local/bin/docker-index \
  /usr/local/bin/hub-tool \
  /usr/local/bin/kubectl.docker \
  /usr/local/bin/com.docker.cli \
  /usr/local/bin/kubectl

echo "== Remove privileged helpers =="
sudo launchctl bootout system/com.docker.vmnetd 2>/dev/null || true
sudo launchctl bootout system/com.docker.socket 2>/dev/null || true
sudo rm -f /Library/LaunchDaemons/com.docker.vmnetd.plist
sudo rm -f /Library/LaunchDaemons/com.docker.socket.plist
sudo rm -f /Library/PrivilegedHelperTools/com.docker.vmnetd
sudo rm -f /Library/PrivilegedHelperTools/com.docker.socket

echo "== Remove protected container leftover =="
# TCC often blocks this from IDEs; Terminal with Full Disk Access usually works.
rm -rf "$HOME/Library/Containers/com.docker.docker" 2>/dev/null || true
if [[ -d "$HOME/Library/Containers/com.docker.docker" ]]; then
  echo "Still blocked. Try:"
  echo "  System Settings → Privacy & Security → Full Disk Access → enable Terminal"
  echo "  then re-run this script."
  echo "Or reboot, then: rm -rf ~/Library/Containers/com.docker.docker"
fi

echo "== Remove remaining user data =="
rm -rf \
  "$HOME/.docker" \
  "$HOME/Library/Group Containers/group.com.docker" \
  "$HOME/Library/Application Support/Docker Desktop" \
  "$HOME/Library/Caches/com.docker.docker" \
  "$HOME/Library/Caches/com.electron.docker-frontend" \
  "$HOME/Library/Logs/Docker Desktop" \
  "$HOME/Library/Preferences/com.docker.docker.plist" \
  "$HOME/Library/Preferences/com.electron.docker-frontend.plist" \
  "$HOME/Library/Saved Application State/com.electron.docker-frontend.savedState"

echo "== Reinstall Docker Desktop via Homebrew =="
if ! command -v brew >/dev/null; then
  echo "Homebrew not found. Install from https://brew.sh then re-run."
  exit 1
fi
brew install --cask docker

echo
echo "== Launch Docker Desktop =="
open -a Docker

echo
echo "Wait until the whale icon says Docker is running, then:"
echo "  docker version"
echo "  cd ~/Personal/portfolio-combined/portfolio-data/compose"
echo "  docker compose --env-file ../.env up -d"
echo "  ../scripts/smoke-compose.sh"
