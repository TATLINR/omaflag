#!/bin/bash
# Restore the stock Omarchy Plymouth/SDDM unlock screen.
set -euo pipefail

fail() {
  echo "flags.plymouth: $*" >&2
  exit 1
}

if (( EUID != 0 )); then
  fail "run with sudo: sudo bash $0"
fi

HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
CONF=/etc/plymouth/plymouthd.conf
current=$(awk -F= '/^[[:space:]]*Theme[[:space:]]*=/ { gsub(/[[:space:]]/, "", $2); print $2; exit }' "$CONF" 2>/dev/null || true)

case "$current" in
  omarchy-tr)
    exec bash "$HERE/themes/turkey/revert.sh"
    ;;
  omarchy-germany|omarchy-france|omarchy-italy|omarchy-ukraine|omarchy-russia|omarchy-india|omarchy-usa)
    country=${current#omarchy-}
    exec bash "$HERE/themes/$country/revert.sh"
    ;;
esac

# Nothing from this plugin is active; leave Plymouth alone apart from making
# sure the stock theme is selected.
plymouth-set-default-theme omarchy
if command -v limine-mkinitcpio >/dev/null 2>&1; then
  limine-mkinitcpio
else
  mkinitcpio -P
fi
echo "Stock Omarchy Plymouth theme selected."
[[ -t 0 ]] && read -r -p "Press Enter to close this window..." _
