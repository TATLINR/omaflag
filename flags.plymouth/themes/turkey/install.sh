#!/bin/bash
# Install the animated Omarchy TR Plymouth unlock theme and matching SDDM logo.
# Run with: sudo bash install.sh

set -euo pipefail

if (( EUID != 0 )); then
  echo "Run this script with sudo: sudo bash $0" >&2
  exit 1
fi

HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
THEME=omarchy-tr
THEME_DIR=/usr/share/plymouth/themes/$THEME
SDDM_LOGO=/usr/share/sddm/themes/omarchy/logo.png
SDDM_BACKUP=/usr/share/sddm/themes/omarchy/logo.png.omarchy-backup

echo "==> Installing Plymouth theme to $THEME_DIR"
install -d -o root -g root -m 0755 "$THEME_DIR"

for file in bullet.png entry.png lock.png progress_bar.png progress_box.png \
            omarchy-tr.script omarchy-tr.plymouth logo.png; do
  install -o root -g root -m 0644 "$HERE/$file" "$THEME_DIR/$file"
done

for number in $(seq -w 0 29); do
  install -o root -g root -m 0644 "$HERE/logo-$number.png" "$THEME_DIR/logo-$number.png"
done

echo "==> Selecting Plymouth theme $THEME"
plymouth-set-default-theme "$THEME"

# Keep the (usually auto-login) SDDM screen's static wordmark in the same style.
if [[ -d /usr/share/sddm/themes/omarchy ]]; then
  echo "==> Updating SDDM logo"
  if [[ -f $SDDM_LOGO && ! -f $SDDM_BACKUP ]]; then
    cp -a -- "$SDDM_LOGO" "$SDDM_BACKUP"
  fi
  install -o root -g root -m 0644 "$HERE/logo-00.png" "$SDDM_LOGO"
fi

echo "==> Rebuilding initramfs"
if command -v limine-mkinitcpio >/dev/null 2>&1; then
  limine-mkinitcpio
else
  mkinitcpio -P
fi

echo
echo "Done. The waving Turkish flag will appear on the next boot's unlock screen."
echo "Undo with: sudo bash $HERE/revert.sh"
if [[ -t 0 ]]; then
  read -r -p "Press Enter to close this window..." _
fi
