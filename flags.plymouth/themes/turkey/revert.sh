#!/bin/bash
# Remove the custom Omarchy TR Plymouth theme and restore the stock Omarchy
# unlock screen and SDDM logo.  Run with: sudo bash revert.sh

set -euo pipefail

if (( EUID != 0 )); then
  echo "Run this script with sudo: sudo bash $0" >&2
  exit 1
fi

THEME_DIR=/usr/share/plymouth/themes/omarchy-tr
SDDM_LOGO=/usr/share/sddm/themes/omarchy/logo.png
SDDM_BACKUP=/usr/share/sddm/themes/omarchy/logo.png.omarchy-backup

echo "==> Removing $THEME_DIR"
rm -rf -- "$THEME_DIR"

echo "==> Restoring Plymouth theme omarchy"
plymouth-set-default-theme omarchy

if [[ -f $SDDM_BACKUP ]]; then
  echo "==> Restoring SDDM logo"
  install -o root -g root -m 0644 "$SDDM_BACKUP" "$SDDM_LOGO"
  rm -f -- "$SDDM_BACKUP"
else
  echo "==> No SDDM logo backup found; leaving $SDDM_LOGO unchanged"
fi

echo "==> Rebuilding initramfs"
if command -v limine-mkinitcpio >/dev/null 2>&1; then
  limine-mkinitcpio
else
  mkinitcpio -P
fi

echo
echo "Done. The stock Omarchy unlock screen is restored."
if [[ -t 0 ]]; then
  read -r -p "Press Enter to close this window..." _
fi
