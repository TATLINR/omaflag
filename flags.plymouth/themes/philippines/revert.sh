#!/bin/bash
set -euo pipefail
if (( EUID != 0 )); then echo "Run with sudo: sudo bash $0" >&2; exit 1; fi
THEME_DIR=/usr/share/plymouth/themes/omarchy-philippines
SDDM_LOGO=/usr/share/sddm/themes/omarchy/logo.png
SDDM_BACKUP=/usr/share/sddm/themes/omarchy/logo.png.omarchy-backup
rm -rf -- "$THEME_DIR"
plymouth-set-default-theme omarchy
if [[ -f $SDDM_BACKUP ]]; then install -o root -g root -m 0644 "$SDDM_BACKUP" "$SDDM_LOGO"; rm -f -- "$SDDM_BACKUP"; fi
if command -v limine-mkinitcpio >/dev/null 2>&1; then limine-mkinitcpio; else mkinitcpio -P; fi
echo "Restored stock Omarchy."
[[ -t 0 ]] && read -r -p "Press Enter..." _
