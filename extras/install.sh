#!/usr/bin/env bash
# Installs the CEC extras next to steamos-cec-bt-wake.
# Usage: sudo ./install.sh [--install|--verify|--uninstall]
# DESTDIR=/some/dir writes the files there and leaves systemd and udev alone.
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DESTDIR="${DESTDIR:-}"
DESKTOP_UID="${SUDO_UID:-1000}"

LIB=/var/lib/steamos-cec-extras
UNITS=/etc/systemd/system
RULE=/etc/udev/rules.d/92-cec-controller.rules
KEEP=/etc/atomic-update.conf.d/steamos-cec-extras.conf
FILES=("$LIB/cec-extras" "$UNITS/cec-power.service" "$UNITS/cec-controller.service" "$RULE" "$KEEP")

put() { # source file, destination, mode
  sed -e "s/^DESKTOP_UID=1000$/DESKTOP_UID=$DESKTOP_UID/" \
      -e "s/user@1000\.service/user@$DESKTOP_UID.service/" "$SRC/$1" |
    install -D -m "$3" /dev/stdin "$DESTDIR$2"
}

reload() {
  [[ -z "$DESTDIR" ]] || return 0
  systemctl daemon-reload
  udevadm control --reload
}

do_install() {
  put cec-extras "$LIB/cec-extras" 0755
  put cec-power.service "$UNITS/cec-power.service" 0644
  put cec-controller.service "$UNITS/cec-controller.service" 0644
  put 92-cec-controller.rules "$RULE" 0644
  put steamos-cec-extras.conf "$KEEP" 0644
  reload
  # Enabled but not started: it takes effect at the next boot.
  [[ -n "$DESTDIR" ]] || systemctl enable cec-power.service
  echo "Installed. Reboot to finish."
}

do_verify() {
  local f bad=0
  for f in "${FILES[@]}"; do
    if [[ -e "$DESTDIR$f" ]]; then echo "OK   $f"; else echo "FAIL $f missing"; bad=1; fi
  done
  if [[ -z "$DESTDIR" ]]; then
    if systemctl is-enabled --quiet cec-power.service; then echo "OK   cec-power enabled"; else echo "FAIL cec-power not enabled"; bad=1; fi
    "$LIB/cec-extras" status || bad=1
  fi
  return "$bad"
}

do_uninstall() {
  local f
  [[ -n "$DESTDIR" ]] || systemctl disable cec-power.service || true
  for f in "${FILES[@]}"; do rm -f "$DESTDIR$f"; done
  rmdir "$DESTDIR$LIB" 2>/dev/null || true
  reload
  echo "Removed."
}

case "${1:---install}" in
  --install|--verify|--uninstall) ;;
  *) echo "Usage: sudo $0 [--install|--verify|--uninstall]" >&2; exit 2 ;;
esac
[[ -n "$DESTDIR" || $EUID -eq 0 ]] || { echo "Run this with sudo." >&2; exit 1; }
action="${1:---install}"
"do_${action#--}"
