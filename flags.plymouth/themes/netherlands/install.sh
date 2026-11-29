#!/bin/bash
set -euo pipefail
if (( EUID != 0 )); then echo "Run with sudo: sudo bash $0" >&2; exit 1; fi
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
THEME=omarchy-netherlands
THEME_DIR=/usr/share/plymouth/themes/$THEME
SDDM_LOGO=/usr/share/sddm/themes/omarchy/logo.png
SDDM_BACKUP=/usr/share/sddm/themes/omarchy/logo.png.omarchy-backup
echo "==> Installing $THEME_DIR"
install -d -o root -g root -m 0755 "$THEME_DIR"
for f in bullet.png entry.png lock.png progress_bar.png progress_box.png omarchy-netherlands.script omarchy-netherlands.plymouth logo.png; do
  install -o root -g root -m 0644 "$HERE/$f" "$THEME_DIR/$f"
done
for n in $(seq -w 0 29); do install -o root -g root -m 0644 "$HERE/logo-$n.png" "$THEME_DIR/logo-$n.png"; done
plymouth-set-default-theme "$THEME"
if [[ -d /usr/share/sddm/themes/omarchy ]]; then
  if [[ -f $SDDM_LOGO && ! -f $SDDM_BACKUP ]]; then cp -a -- "$SDDM_LOGO" "$SDDM_BACKUP"; fi
  install -o root -g root -m 0644 "$HERE/logo-00.png" "$SDDM_LOGO"
fi
if command -v limine-mkinitcpio >/dev/null 2>&1; then limine-mkinitcpio; else mkinitcpio -P; fi
echo "Done. Reboot/unlock to see netherlands flag. Undo: sudo bash $HERE/revert.sh"
[[ -t 0 ]] && read -r -p "Press Enter..." _
