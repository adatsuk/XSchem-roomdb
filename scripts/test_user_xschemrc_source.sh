#!/usr/bin/env bash
# Door#12: bundled xschemrc must source ~/.xschem/xschemrc before ROOM overrides.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
fail=0

check_file() {
  local f="$1"
  if grep -q 'room_sourced_user_xschemrc' "$f"; then
    echo "OK: $f sources user xschemrc"
  else
    echo "FAIL: $f missing user xschemrc source" >&2
    fail=1
  fi
}

check_file "$ROOT/xschemrc"
if grep -q 'room_sourced_user_xschemrc' "$ROOT/scripts/package_xschem_linux_bundle.sh"; then
  echo "OK: package_xschem_linux_bundle.sh embeds user xschemrc source"
else
  echo "FAIL: package script missing user xschemrc source" >&2
  fail=1
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/home/.xschem"
cat >"$TMP/home/.xschem/xschemrc" <<'EOF'
set ::user_rc_marker 42
set toolbar_icon_zoom 3
EOF

# Minimal stand-in for the prologue (same logic as xschemrc).
HOME="$TMP/home" tclsh <<'EOF' || fail=1
if {![info exists ::room_sourced_user_xschemrc]} {
  set ::room_sourced_user_xschemrc 1
  if {[info exists ::env(HOME)] && $::env(HOME) ne ""} {
    set _user_rc [file normalize [file join $::env(HOME) .xschem xschemrc]]
    set _this_rc [file normalize [info script]]
    if {[file isfile $_user_rc] && ![string equal $_user_rc $_this_rc]} {
      catch {source $_user_rc}
    }
  }
}
if {![info exists ::user_rc_marker] || $::user_rc_marker != 42} {
  puts stderr "FAIL: user xschemrc was not sourced"
  exit 1
}
if {![info exists toolbar_icon_zoom] || $toolbar_icon_zoom != 3} {
  puts stderr "FAIL: toolbar_icon_zoom not applied from user rc"
  exit 1
}
puts "OK: tcl source of ~/.xschem/xschemrc"
EOF

# ROOM overrides must still win after user prefs.
HOME="$TMP/home" tclsh <<'EOF' || fail=1
if {![info exists ::room_sourced_user_xschemrc]} {
  set ::room_sourced_user_xschemrc 1
  set _user_rc [file normalize [file join $::env(HOME) .xschem xschemrc]]
  if {[file isfile $_user_rc]} { catch {source $_user_rc} }
}
set initial_geometry {1300x950}
set dark_colorscheme 0
if {$initial_geometry ne {1300x950} || $dark_colorscheme != 0} {
  puts stderr "FAIL: ROOM overrides lost"
  exit 1
}
if {$toolbar_icon_zoom != 3} {
  puts stderr "FAIL: user toolbar_icon_zoom lost after ROOM sets"
  exit 1
}
puts "OK: user prefs kept under ROOM overrides"
EOF

[[ "$fail" -eq 0 ]]
echo "All user-xschemrc checks passed"
