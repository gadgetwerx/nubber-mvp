#!/bin/zsh
set -euo pipefail

info(){ print -P "%F{cyan}▶%f $*"; }
ok(){ print -P "%F{green}✔%f $*"; }
warn(){ print -P "%F{yellow}▲%f $*"; }

info "Quitting heavy apps (Chrome, VS Code, Safari tabs)…"
osascript -e 'tell application "Google Chrome" to quit' >/dev/null 2>&1 || true
osascript -e 'tell application "Brave Browser" to quit' >/dev/null 2>&1 || true
osascript -e 'tell application "Microsoft Edge" to quit' >/dev/null 2>&1 || true
osascript -e 'tell application "Safari" to close (every window whose name contains "ChatGPT" or name contains "Claude")' >/dev/null 2>&1 || true
osascript -e 'tell application "Visual Studio Code" to quit' >/dev/null 2>&1 || true

info "Cleaning user caches (safe paths only)…"
rm -rf ~/Library/Caches/* 2>/dev/null || true

# Browser caches (only in user Library)
for p in \
  "$HOME/Library/Caches/Google/Chrome" \
  "$HOME/Library/Application Support/Google/Chrome/Default/Code Cache" \
  "$HOME/Library/Application Support/Google/Chrome/Default/Service Worker/CacheStorage" \
  "$HOME/Library/Caches/BraveSoftware" \
  "$HOME/Library/Caches/Microsoft Edge" \
  "$HOME/Library/Caches/Firefox/Profiles" \
  "$HOME/Library/Safari/Favicon Cache" \
  "$HOME/Library/Containers/com.apple.Safari/Data/Library/Caches"; do
  [ -d "$p" ] && rm -rf "$p"/* 2>/dev/null || true
done

info "Emptying Trash…"
rm -rf ~/.Trash/* 2>/dev/null || true

info "Cleaning Node caches…"
command -v npm >/dev/null && npm cache clean --force || true
command -v pnpm >/dev/null && pnpm store prune || true
command -v yarn >/dev/null && yarn cache clean || true

# Optional: Xcode simulator clean (comment out if you use iOS sims often)
if [ -d "$HOME/Library/Developer/CoreSimulator/Devices" ]; then
  warn "Removing iOS Simulators (can re-download later)…"
  rm -rf "$HOME/Library/Developer/CoreSimulator/Devices"/* 2>/dev/null || true
fi

info "Rebuilding Spotlight index (optional; speeds search after big clean)…"
sudo mdutil -E / >/dev/null 2>&1 || true

ok "Done."
echo
df -h /
