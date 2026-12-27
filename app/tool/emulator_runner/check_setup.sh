#!/usr/bin/env bash
# Checks that this machine can run the emulator integration tests, so that a
# broken setup fails loudly instead of every test skipping itself.
# Used by .github/workflows/emulator.yml; can also be run by hand.
#
# Nothing of the emulators or firmware is part of this repository. This
# script only looks at the local folders named by the environment:
#   OPEN_DSP_EMULATOR_DIR, OPEN_DSP_EMULATOR_FIRMWARE, OPEN_DSP_EMULATOR_SNAPSHOT,
#   OPEN_DSP_V119_EMULATOR_DIR, OPEN_DSP_EMULATOR_PYTHON
# RUN_V118 / RUN_V119 ("true"/"false", default true) select what is checked.
#
# One side effect: the v118 emulator reads some of its files from the fixed
# path /tmp/emu. If /tmp/emu does not exist (macOS clears /tmp on reboot) or
# is a symlink, it is pointed at OPEN_DSP_EMULATOR_DIR.
set -u

fail=0
err() { echo "::error::$*"; fail=1; }
ok() { echo "ok: $*"; }

run_v118="${RUN_V118:-true}"
run_v119="${RUN_V119:-true}"
py="${OPEN_DSP_EMULATOR_PYTHON:-python3}"

if "$py" -I -c "import unicorn, capstone" 2>/dev/null; then
  ok "Python $("$py" -I -c 'import sys, unicorn, capstone; print(sys.version.split()[0], "unicorn", unicorn.__version__, "capstone", capstone.__version__)')"
else
  err "Python '$py' cannot import unicorn and capstone (set OPEN_DSP_EMULATOR_PYTHON to the venv's python3)"
fi

# subosito/flutter-action needs jq (not preinstalled on older macOS).
if command -v jq >/dev/null 2>&1; then
  ok "jq $(jq --version)"
else
  err "jq not found on the runner's PATH (macOS: brew install jq, then restart the runner service)"
fi

aliases=()
if [ "$run_v118" = "true" ]; then
  dir="${OPEN_DSP_EMULATOR_DIR:-}"
  if [ -z "$dir" ] || [ ! -f "$dir/harness.py" ]; then
    err "OPEN_DSP_EMULATOR_DIR is not set or has no harness.py (v118 emulator)"
  else
    dir="$(cd "$dir" && pwd -P)"
    for f in emu3.py ram_after_scatter.bin; do
      [ -f "$dir/$f" ] || err "v118 emulator: $dir/$f missing"
    done
    snap="${OPEN_DSP_EMULATOR_SNAPSHOT:-$dir/boot.snap}"
    [ -f "$snap" ] || err "v118 boot snapshot not found: $snap"
    fw="${OPEN_DSP_EMULATOR_FIRMWARE:-/tmp/crv/fw118.bin}"
    [ -f "$fw" ] || err "v118 firmware image not found: $fw (set OPEN_DSP_EMULATOR_FIRMWARE)"
    # The emulator hard-codes /tmp/emu for some files and puts it first on
    # its module path, so /tmp/emu must be this emulator.
    if [ -L /tmp/emu ] || [ ! -e /tmp/emu ]; then
      ln -sfn "$dir" /tmp/emu && ok "/tmp/emu -> $dir"
    elif [ "$(cd /tmp/emu && pwd -P)" != "$dir" ]; then
      err "/tmp/emu is a different folder than OPEN_DSP_EMULATOR_DIR ($dir); remove or rename /tmp/emu"
    fi
    [ "$fail" = 0 ] && ok "v118 emulator in $dir, firmware $fw"
  fi
  aliases+=(2 3 4 5 20 21 22 23)
fi

if [ "$run_v119" = "true" ]; then
  dir119="${OPEN_DSP_V119_EMULATOR_DIR:-}"
  if [ -z "$dir119" ] || [ ! -f "$dir119/roundtrip/net.py" ]; then
    err "OPEN_DSP_V119_EMULATOR_DIR is not set or has no roundtrip/net.py (v119 emulator)"
  elif ! ls "$dir119"/fw/*.bin >/dev/null 2>&1 && [ -z "${V119_FW:-}" ]; then
    err "v119 emulator: no firmware image in $dir119/fw/"
  else
    ok "v119 emulator in $dir119"
  fi
  aliases+=(30)
fi

# Linux answers on every 127.x.y.z address; macOS only on configured ones.
if [ "$(uname -s)" = "Darwin" ]; then
  missing=()
  for i in "${aliases[@]}"; do
    ifconfig lo0 | grep -q "inet 127\.0\.0\.$i " || missing+=("$i")
  done
  if [ "${#missing[@]}" -gt 0 ]; then
    err "loopback aliases missing: ${missing[*]/#/127.0.0.}. Run tool/emulator_runner/setup_macos.sh --aliases (or: sudo ifconfig lo0 alias 127.0.0.N up)"
  else
    ok "loopback aliases 127.0.0.{${aliases[*]}}"
  fi
fi

exit "$fail"
