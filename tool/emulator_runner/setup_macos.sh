#!/usr/bin/env bash
# Prepares a Mac (or Linux machine) to run the emulator integration tests,
# by hand or as the self-hosted GitHub Actions runner "open-dsp-emulator".
#
# Nothing of the emulators or firmware is part of this repository and none of
# it may ever be committed. This script copies them from YOUR local copy of
# the project documentation into a folder outside the repository.
#
# Usage:
#   tool/emulator_runner/setup_macos.sh [--from <zip|folder>] [--target <dir>] [--aliases]
#
#   --from     emulator bundle zip (open-dsp-emulator-bundle.zip, contains
#              v118/, v119/, firmware/) or the project documentation folder
#              (contains emulator/, v119-emulator/, firmware/fw118.bin).
#              Without --from only the Python environment is (re)built.
#   --target   where the emulators go (default ~/open-dsp-emulator)
#   --aliases  macOS: add the loopback addresses the tests use (needs sudo)
#              and install a LaunchDaemon that adds them again after a reboot.
#
# Afterwards it prints the lines for the runner's .env file and runs
# check_setup.sh.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
from=""
target="$HOME/open-dsp-emulator"
aliases=false
while [ $# -gt 0 ]; do
  case "$1" in
    --from) from="$2"; shift 2 ;;
    --target) target="$2"; shift 2 ;;
    --aliases) aliases=true; shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

mkdir -p "$target"
target="$(cd "$target" && pwd -P)"

# --- 1. Emulator files -------------------------------------------------------
if [ -n "$from" ]; then
  tmp=""
  src="$from"
  if [ -f "$from" ]; then
    tmp="$(mktemp -d)"
    unzip -q "$from" -d "$tmp"
    src="$(dirname "$(find "$tmp" -maxdepth 3 -type d -name v118 | head -n 1)")"
  fi
  rm -rf "$target/v118" "$target/v119" "$target/firmware"
  mkdir -p "$target/v118" "$target/v119" "$target/firmware"
  if [ -d "$src/v118" ]; then
    # Bundle layout.
    cp -R "$src/v118/." "$target/v118/"
    cp -R "$src/v119/." "$target/v119/"
    cp -R "$src/firmware/." "$target/firmware/"
  elif [ -d "$src/emulator" ]; then
    # Project documentation layout (as the emulator's own setup.sh copies it).
    cp "$src"/emulator/*.py "$src"/emulator/*.pkl "$src"/emulator/*.snap "$src"/emulator/*.bin "$target/v118/" 2>/dev/null || true
    for d in gruppen update noisegate; do cp "$src/emulator/$d"/*.py "$target/v118/"; done
    cp -R "$src/v119-emulator/." "$target/v119/"
    cp "$src/firmware/fw118.bin" "$target/firmware/"
  else
    echo "no emulator files found in $from" >&2
    exit 1
  fi
  find "$target" -name __pycache__ -type d -prune -exec rm -rf {} +
  [ -n "$tmp" ] && rm -rf "$tmp"
  echo "Emulators copied to $target"
fi

# --- 2. Python environment ---------------------------------------------------
py="${PYTHON:-python3}"
if [ ! -x "$target/venv/bin/python3" ]; then
  "$py" -m venv "$target/venv"
fi
"$target/venv/bin/python3" -m pip install --quiet --upgrade pip
"$target/venv/bin/python3" -m pip install --quiet "unicorn>=2.1" "capstone>=5"
echo "Python environment: $target/venv"

# subosito/flutter-action in the workflow needs jq.
if ! command -v jq >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    brew install jq
  else
    echo "jq is missing: install it (e.g. Homebrew: brew install jq)" >&2
  fi
fi

# --- 3. Loopback aliases (macOS) ---------------------------------------------
if $aliases && [ "$(uname -s)" = "Darwin" ]; then
  addrs="2 3 4 5 20 21 22 23 30"
  plist=/Library/LaunchDaemons/com.mlhaudio.open-dsp-loopback.plist
  cmd=""
  for i in $addrs; do cmd="$cmd /sbin/ifconfig lo0 alias 127.0.0.$i up;"; done
  sudo tee "$plist" >/dev/null <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.mlhaudio.open-dsp-loopback</string>
  <key>ProgramArguments</key>
  <array><string>/bin/sh</string><string>-c</string><string>$cmd</string></array>
  <key>RunAtLoad</key><true/>
</dict>
</plist>
PLIST
  sudo chown root:wheel "$plist"
  sudo chmod 644 "$plist"
  sudo launchctl bootout system "$plist" 2>/dev/null || true
  sudo launchctl bootstrap system "$plist"
  echo "Loopback aliases 127.0.0.{$addrs} active (also after reboot)"
fi

# --- 4. Settings -------------------------------------------------------------
envfile="$target/runner.env"
cat > "$envfile" <<ENV
OPEN_DSP_EMULATOR_DIR=$target/v118
OPEN_DSP_EMULATOR_FIRMWARE=$target/firmware/fw118.bin
OPEN_DSP_V119_EMULATOR_DIR=$target/v119
OPEN_DSP_EMULATOR_PYTHON=$target/venv/bin/python3
ENV
echo
echo "Settings (also in $envfile). Append them to the runner's .env file:"
cat "$envfile"
echo

# --- 5. Check ----------------------------------------------------------------
set -a
# shellcheck disable=SC1090
. "$envfile"
set +a
"$here/check_setup.sh"
