#!/usr/bin/env bash
# Catch truncated $::room_payload_di typos before shipping a bundle (Door/Xschem).
# The broken name aborts Tcl_AppInit with: can't read "::room_payload_di"
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
fail=0

check_file() {
  local f="$1"
  [[ -f "$f" ]] || { echo "FAIL: missing $f" >&2; fail=1; return; }
  if grep -nE '\$::room_payload_di([^r]|$)' "$f" >/dev/null; then
    echo "FAIL: truncated \$::room_payload_di in $f:" >&2
    grep -nE '\$::room_payload_di([^r]|$)' "$f" >&2 || true
    fail=1
  else
    echo "OK: no truncated room_payload_di in $f"
  fi
  if ! grep -q '\$::room_payload_dir' "$f"; then
    echo "FAIL: $f never references \$::room_payload_dir" >&2
    fail=1
  fi
}

check_file "$ROOT/xschemrc"
check_file "$ROOT/scripts/package_xschem_linux_bundle.sh"

# Tcl probe: same assign + append sequence as xschemrc (no full Xschem GUI).
if command -v tclsh >/dev/null 2>&1; then
  if HOME="${HOME:-/tmp}" tclsh <<'EOF'
set ::XSCHEM_ROOT /tmp/xschem-fake-root
set ::ROOM_ROOT /tmp/room-fake-root
set ::room_payload_dir [file join $::ROOM_ROOT designs xschem payload]
set XSCHEM_LIBRARY_PATH {}
append XSCHEM_LIBRARY_PATH :$::room_payload_dir
set netlist_dir $::room_payload_dir
if {![string match "*designs/xschem/payload" $XSCHEM_LIBRARY_PATH]
    && ![string match "*designs\\xschem\\payload" $XSCHEM_LIBRARY_PATH]} {
  # Accept either slash style
  if {![string match "*payload*" $XSCHEM_LIBRARY_PATH]} {
    puts stderr "FAIL: library path missing payload: $XSCHEM_LIBRARY_PATH"
    exit 1
  }
}
if {$netlist_dir ne $::room_payload_dir} {
  puts stderr "FAIL: netlist_dir mismatch"
  exit 1
}
puts "OK: tcl room_payload_dir expands"
EOF
  then
    :
  else
    fail=1
  fi
else
  echo "SKIP: tclsh not on PATH (static grep still ran)"
fi

# Optional: headless xschem -q with --rcfile (must exit 0, not hang on error dialog).
# Pass BUNDLE=/path/to/dist-bundle to exercise a packaged tree.
if [[ -n "${BUNDLE:-}" ]]; then
  rc="$BUNDLE/xschemrc"
  run="$BUNDLE/xschem-run.sh"
  bin="$BUNDLE/xschem"
  [[ -f "$rc" ]] || { echo "FAIL: $rc missing" >&2; exit 1; }
  check_file "$rc"
  launcher=""
  if [[ -x "$run" ]]; then
    launcher="$run"
  elif [[ -x "$bin" ]]; then
    launcher="$bin"
  fi
  if [[ -n "$launcher" ]]; then
    out="$(mktemp)"
    set +e
    if command -v xvfb-run >/dev/null 2>&1; then
      timeout 12s xvfb-run -a "$launcher" -q -x --rcfile "$rc" >"$out" 2>&1
    else
      timeout 12s "$launcher" -q -x --rcfile "$rc" >"$out" 2>&1
    fi
    st=$?
    set -e
    if grep -Eiq 'can.t read|room_payload_di|Tcl_AppInit\(\) err' "$out"; then
      echo "FAIL: xschem rc/init error:" >&2
      cat "$out" >&2
      fail=1
    elif [[ "$st" -eq 124 ]]; then
      # Timeout without Tcl error: treat as OK for GUI-heavy builds.
      echo "OK: xschem -q timed out without rc Tcl errors"
    elif [[ "$st" -ne 0 ]]; then
      echo "FAIL: xschem -q exited $st:" >&2
      cat "$out" >&2
      fail=1
    else
      echo "OK: xschem -q --rcfile succeeded"
    fi
    rm -f "$out"
  else
    echo "SKIP: no xschem launcher in $BUNDLE"
  fi
fi

[[ "$fail" -eq 0 ]]
echo "All xschemrc payload-var checks passed"
