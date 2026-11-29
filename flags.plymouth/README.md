# flags.plymouth

Omarchy shell bar widget for the animated flag wordmarks on the Plymouth
(unlock/boot) screen.

- **Görünüm → Kilit aç** now opens a picker with all 31 flags, the stock
  Omarchy unlock themes and the default screen. Selection is applied through
  `unlock-menu.sh` (wired in `~/.config/omarchy/extensions/omarchy-menu.jsonc`).
- Labels follow `~/.config/omarchy/language` (Turkish or English). Omarchy's
  image picker title-cases file names with an ASCII-only regex, which mangles
  Turkish names (`İspanya` → `İSpanya`). `make_selector_previews.py` therefore
  draws the correct label into each 1600×900 preview and the picker is opened
  without `--show-labels`; file names are ASCII slugs used only for mapping.
- Click the bar icon to open the panel, then pick a flag.
- Right-click the icon (or the last row) restores the stock Omarchy unlock
  screen.
- Applying a flag opens a floating terminal and runs `sudo` there, so the
  password prompt is visible. The shell process itself never runs `sudo`.
- `themes/<country>/` contains the full, self-contained Plymouth theme
  (30 animation frames, script, metadata, installer, remover). No symlinks.

Countries (31): Türkiye, Hindistan, Almanya, Fransa, ABD, Ukrayna, Rusya,
İtalya, Çin, İspanya, Brezilya, Venezuela, Küba, Kuzey Kore, Endonezya,
Arjantin, İran, Danimarka, Avusturya, Hollanda, İngiltere, Güney Afrika,
Pakistan, İsviçre, Malezya, Vietnam, Filipinler, Meksika, Şili, Kolombiya, Peru.
