#!/usr/bin/env bash
# Adds more self-hosted GitHub Actions runners on the same Mac, next to the
# existing emulator runner in ~/actions-runner, so Apple builds, UI tests and
# emulator tests can run side by side. See doc/emulator_integration.md,
# "The other CI jobs" (extra runners no longer used since Dec 2026).
#
# Usage (in Terminal, on the Mac, as the user that runs ~/actions-runner):
#   bash add_runners.sh
#
# It asks for a registration token: GitHub > repository Settings > Actions >
# Runners > New self-hosted runner > macOS; copy the value after --token
# (valid for one hour, one token is enough for all runners).
#
# What it does, per new runner N (default N = 2 and 3):
#   ~/actions-runner-N        runner "marvin-mac-N", own work folder
#   labels                    self-hosted, macOS, ARM64 (+ open-dsp-ui on N=2)
#   .env / .path              copied from ~/actions-runner (emulator settings,
#                             PATH with Homebrew), plus its own PUB_CACHE
#   Flutter SDK               cloned from ~/actions-runner's tool cache
#   LaunchAgent service       ./svc.sh install + start (starts at login)
# Runners that already exist are left alone, so it is safe to run again.
#
# Exactly one runner may carry open-dsp-ui and exactly one open-dsp-emulator
# (the existing ~/actions-runner). Do not add these labels to other runners.
set -euo pipefail

REPO_URL="https://github.com/mlh-audio/open-dsp-controller"
NUMBERS="${RUNNER_NUMBERS:-2 3}"
BASE="$HOME/actions-runner"

[ "$(uname -s)" = "Darwin" ] || { echo "Run this on the Mac."; exit 1; }
[ "$(uname -m)" = "arm64" ] || { echo "Expected an Apple Silicon Mac (arm64)."; exit 1; }
[ -d "$BASE" ] || echo "Note: $BASE (the emulator runner) not found; .env/.path are not copied."

todo=()
for n in $NUMBERS; do
  if [ -f "$HOME/actions-runner-$n/.runner" ]; then
    echo "~/actions-runner-$n is already configured, skipped."
  else
    todo+=("$n")
  fi
done
[ "${#todo[@]}" -gt 0 ] || { echo "Nothing to do."; exit 0; }

printf "Registration token (from GitHub, input hidden): "
read -rs TOKEN; echo
[ -n "$TOKEN" ] || { echo "No token given."; exit 1; }

# Same runner version as GitHub's latest release.
VERSION="$(curl -fsSL https://api.github.com/repos/actions/runner/releases/latest \
  | sed -n 's/.*"tag_name": *"v\([0-9.]*\)".*/\1/p' | head -1)"
[ -n "$VERSION" ] || { echo "Could not read the latest runner version from GitHub."; exit 1; }
TARBALL="$HOME/.cache/actions-runner-osx-arm64-$VERSION.tar.gz"
mkdir -p "$HOME/.cache"
if [ ! -f "$TARBALL" ]; then
  echo "Downloading runner $VERSION ..."
  curl -fsSL -o "$TARBALL.part" \
    "https://github.com/actions/runner/releases/download/v$VERSION/actions-runner-osx-arm64-$VERSION.tar.gz"
  mv "$TARBALL.part" "$TARBALL"
fi

for n in "${todo[@]}"; do
  dir="$HOME/actions-runner-$n"
  name="marvin-mac-$n"
  labels=""
  [ "$n" = "2" ] && labels="open-dsp-ui"
  echo
  echo "== $name in $dir (extra labels: ${labels:-none}) =="
  mkdir -p "$dir"
  tar -xzf "$TARBALL" -C "$dir"
  cd "$dir"
  args=(--unattended --url "$REPO_URL" --token "$TOKEN" --name "$name" --work _work --replace)
  [ -n "$labels" ] && args+=(--labels "$labels")
  ./config.sh "${args[@]}"
  # Same environment as the emulator runner, but its own pub cache, so two
  # jobs never write into the same package cache at once.
  if [ -f "$BASE/.env" ]; then grep -v '^PUB_CACHE=' "$BASE/.env" > .env || true; fi
  echo "PUB_CACHE=$dir/_pub-cache" >> .env
  [ -f "$BASE/.path" ] && cp "$BASE/.path" .path
  # Start with a copy of the emulator runner's Flutter SDK instead of a fresh
  # ~10 minute download on the first job (APFS clone: instant, no extra disk
  # until files change). Each runner keeps its own SDK afterwards.
  if [ -d "$BASE/_work/_tool/flutter" ] && [ ! -d "$dir/_work/_tool/flutter" ]; then
    mkdir -p "$dir/_work/_tool"
    cp -Rc "$BASE/_work/_tool/flutter" "$dir/_work/_tool/" 2>/dev/null \
      || cp -R "$BASE/_work/_tool/flutter" "$dir/_work/_tool/"
  fi
  ./svc.sh install
  ./svc.sh start
done

echo
echo "Done. Check: GitHub > Settings > Actions > Runners should list"
for n in "${todo[@]}"; do echo "  marvin-mac-$n  (Idle)"; done
echo "next to marvin-mac-emulator."
