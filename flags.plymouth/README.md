# flags.plymouth

Omarchy shell bar widget for the animated flag wordmarks on the Plymouth
(unlock/boot) screen.

- Click the bar icon to open the panel, then pick a flag.
- Right-click the icon (or the last row) restores the stock Omarchy unlock
  screen.
- Applying a flag opens a floating terminal and runs `sudo` there, so the
  password prompt is visible. The shell process itself never runs `sudo`.
- `themes/<country>/` contains the full, self-contained Plymouth theme
  (30 animation frames, script, metadata, installer, remover). No symlinks.

Countries: Türkiye, Hindistan, Almanya, Fransa, ABD, Ukrayna, Rusya, İtalya.
