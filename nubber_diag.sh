#!/usr/bin/env bash
set -euo pipefail

OUTDIR="nubber_diag"
REPORT="$OUTDIR/report.txt"
ARTIFACTS="$OUTDIR/artifacts"
TARBALL="$OUTDIR/artifacts.tar.gz"

mkdir -p "$OUTDIR" "$ARTIFACTS"
exec > >(tee "$REPORT") 2>&1

timestamp() { date +"%Y-%m-%d %H:%M:%S %z"; }
hr(){ printf "\n%s\n" "------------------------------------------------------------"; }

echo "Nubber Diagnostics"
echo "Timestamp: $(timestamp)"
echo "Project dir: $PWD"
hr

echo "# 1) macOS / Hardware"
sw_vers || true
sysctl -n machdep.cpu.brand_string 2>/dev/null | sed 's/^/CPU: /' || true
system_profiler SPHardwareDataType 2>/dev/null | sed 's/^/HW: /' || true
echo "Disk usage:"
df -h | sed 's/^/DF: /'
echo "Top 10 memory processes:"
ps aux | sort -nrk 4 | head -n 10 | sed 's/^/PS: /'
hr

echo "# 2) Developer toolchain"
echo "Xcode CLT:"
xcode-select -p 2>/dev/null || echo "Not installed"
echo "Homebrew:"
command -v brew >/dev/null && brew --version || echo "brew not found"
echo "Git:"
git --version || true
echo "Docker:"
command -v docker >/dev/null && docker --version || echo "docker not found"
echo "Rosetta note: Not applicable on Intel (only on Apple Silicon)."
hr

echo "# 3) Node & package managers"
for cmd in node npm npx pnpm yarn bun corepack nvm fnm volta; do
  printf "%-8s: " "$cmd"
  if command -v "$cmd" >/dev/null; then "$cmd" --version 2>/dev/null || "$cmd" -v 2>/dev/null || echo "ok"; else echo "not found"; fi
done
echo "Node env:"
echo "  NODE_VERSION: $(node -v 2>/dev/null || echo n/a)"
echo "  npm prefix -g: $(npm config get prefix 2>/dev/null || echo n/a)"
echo "  NODE_OPTIONS: ${NODE_OPTIONS:-<unset>}"
hr

echo "# 4) Project signals"
# lockfiles & package manager hints
ls -1 2>/dev/null | grep -E 'package\.json|package-lock\.json|pnpm-lock\.yaml|yarn\.lock|bun\.lockb|.nvmrc|.node-version' || true
echo "Package manager guard (package.json->packageManager):"
node -e "console.log(require('./package.json').packageManager||'none')" 2>/dev/null || echo "package.json missing or unreadable"

echo "Engines (package.json->engines):"
node -e "console.log(require('./package.json').engines||{})" 2>/dev/null || echo "{}"

echo "Scripts (package.json->scripts keys):"
node -e "const p=require('./package.json');console.log(p.scripts?Object.keys(p.scripts):[])" 2>/dev/null || echo "[]"

echo "Framework versions (best-effort):"
node -e "try{const p=require('./package.json');const d=p.dependencies||{};const dev=p.devDependencies||{};const v=k=>d[k]||dev[k]||'n/a';console.log({next:v('next'),vite:v('vite'),react:v('react'),'react-dom':v('react-dom'),'@angular/core':v('@angular/core'),'@nestjs/core':v('@nestjs/core'),'typescript':v('typescript'),'eslint':v('eslint')})}catch(e){console.log('n/a')}" 2>/dev/null || true
hr

echo "# 5) Quick health checks"
# conflicting lockfiles
conflicts=0
[ -f package-lock.json ] && [ -f pnpm-lock.yaml ] && conflicts=1
[ -f package-lock.json ] && [ -f yarn.lock ] && conflicts=1
[ -f pnpm-lock.yaml ] && [ -f yarn.lock ] && conflicts=1
if [ $conflicts -eq 1 ]; then
  echo "⚠ Conflicting lockfiles detected (choose one package manager)."
else
  echo "✓ No conflicting lockfiles found."
fi

# engines vs node
ENG_NODE=$(node -e "try{console.log((require('./package.json').engines||{}).node||'') }catch(e){console.log('')}" 2>/dev/null || true)
if [ -n "$ENG_NODE" ]; then
  echo "Engines.node in package.json: $ENG_NODE"
  echo "Current node: $(node -v 2>/dev/null || echo n/a)"
fi

# disk headroom
ROOT_FREE=$(df -Pk . | awk 'NR==2{print $4}')
if [ -n "$ROOT_FREE" ] && [ "$ROOT_FREE" -lt 20971520 ]; then
  echo "⚠ Low free disk on project volume (<20GB)."
else
  echo "✓ Disk headroom OK."
fi

# check for giant node_modules
if [ -d node_modules ]; then
  echo "node_modules size (du -sh):"
  du -sh node_modules 2>/dev/null || true
fi
hr

echo "# 6) Collect non-sensitive config artifacts"
add() { [ -f "$1" ] && cp "$1" "$ARTIFACTS/$(basename "$1")"; }
add package.json
add package-lock.json
add pnpm-lock.yaml
add yarn.lock
add bun.lockb
add .nvmrc
add .node-version
add .npmrc
add .yarnrc
add .npmrc.cjs
add turbo.json
add nx.json
add next.config.js
add next.config.mjs
add vite.config.ts
add vite.config.js
add tsconfig.json
add jsconfig.json
add .eslintrc
add .eslintrc.js
add .eslintrc.cjs
add .eslint.json
add .prettierrc
add .prettierrc.js
add .prettierrc.cjs
add .browserslistrc
add Dockerfile
add docker-compose.yml
add devcontainer.json
add .devcontainer/devcontainer.json

# sanitize .env -> only keys, no values
if [ -f .env ]; then
  echo "# from .env (keys only, values redacted)" > "$ARTIFACTS/env.keys.txt"
  sed -n 's/^\s*\([A-Za-z_][A-Za-z0-9_]*\)\s*=.*/\1/p' .env | sort -u >> "$ARTIFACTS/env.keys.txt"
fi

tar -czf "$TARBALL" -C "$ARTIFACTS" . || true
echo "Artifacts archived to: $TARBALL"
hr

echo "# 7) Optional quick commands (not executed automatically)"
cat <<'HINTS'
- Reinstall clean (pnpm):
  rm -rf node_modules .pnpm-store .turbo .next dist build && rm -f package-lock.json yarn.lock bun.lockb && pnpm install --frozen-lockfile
- Give Node more memory (temporary):
  export NODE_OPTIONS="--max-old-space-size=4096"
- Type-check separately (Next/Vite):
  # in another terminal: tsc --noEmit -w
HINTS

echo
echo "Done. Share $REPORT and $TARBALL (only if you’re comfortable)."
