#!/usr/bin/env bash
# Install build dependencies on RHEL 8 / Rocky Linux 8 / AlmaLinux 8 (CI and local containers).
#
# Avoid preemptively `dnf update`ing libgcc/libstdc++: on rockylinux:8 GH runners that
# step can sit ~30m resolving metadata before a tiny upgrade. Prefer --nobest install,
# and only bump runtime libs if the toolchain install fails on skew.
set -euo pipefail

log() { printf '[rocky8-deps] %s\n' "$*"; }

log "install dnf-plugins-core"
dnf install -y dnf-plugins-core

log "enable powertools/crb"
dnf config-manager --set-enabled powertools 2>/dev/null \
  || dnf config-manager --set-enabled crb 2>/dev/null \
  || true

# EPEL optional (some images already include needed packages)
log "install epel-release (optional)"
dnf install -y epel-release 2>/dev/null || true

PKGS=(
  gcc gcc-c++ make cmake git pkgconfig
  autoconf automake libtool zlib-devel
  flex bison gawk
  tcl tcl-devel tk tk-devel
  cairo-devel libXpm-devel libXrender-devel libxcb-devel libX11-devel
  libjpeg-turbo-devel patchelf
)

DNF_OPTS=(-y --setopt=install_weak_deps=False --setopt=tsflags=)

install_pkgs() {
  local extra=("$@")
  log "dnf install ${extra[*]} (${#PKGS[@]} packages)"
  dnf install "${DNF_OPTS[@]}" "${extra[@]}" "${PKGS[@]}"
}

bump_runtime_libs() {
  # Narrow upgrade only when gcc install fails on BaseOS/AppStream skew.
  log "bump libgcc/libstdc++/libgomp after toolchain skew"
  dnf -y --setopt=install_weak_deps=False update libgcc libstdc++ libgomp || true
}

if ! install_pkgs --nobest; then
  log "WARNING: dnf install --nobest failed; bumping runtime libs and retrying" >&2
  bump_runtime_libs
  install_pkgs --nobest
fi

log "done"
command -v gcc >/dev/null
command -v tclsh >/dev/null
