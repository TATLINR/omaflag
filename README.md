<p align="center">
  <img src="preview.png" alt="omaflag" width="720">
</p>

<p align="center">
  <a href="https://omarchy.org"><img src="https://raw.githubusercontent.com/tcballard/omarchy-badges/3ee85c9ea63c83845b992f8acb086c4a69cca12a/badges/v1/built-for-omarchy.svg" alt="Built for Omarchy"></a>
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#install">Install</a> ·
  <a href="#usage">Usage</a> ·
  <a href="#flags">Flags</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#removal">Removal</a> ·
  <a href="#license">License</a>
</p>

omaflag is an [Omarchy](https://omarchy.org) shell plugin that puts a waving
flag inside the **OMARCHY** wordmark on the unlock screen, the Plymouth screen
where you type your disk password at boot. Pick a flag from the bar and it
waves the next time you boot.

<p align="center">
  <img src="assets/demo.gif" alt="omaflag demo" width="640">
</p>

<p align="center"><a href="assets/demo.mp4">Watch the full video (34 s)</a></p>

## Features

- 48 flags: Türkiye first, then the countries where Omarchy is used most
- The flag waves inside the wordmark at the unlock screen's own frame rate
- Emblems keep their shape: stars, crescents, coats of arms and cantons are
  never stretched; only plain stripes and fields are widened to fit
- Frames are drawn from your installed Omarchy's own wordmark, so the letters
  always match your version
- Everything else stays stock: colors, password box and messages
- One click back to the stock Omarchy unlock screen
- Panel in English or Turkish, following your Omarchy language

## Install

```bash
omarchy plugin add https://github.com/TATLINR/omaflag.git --enable
```

The flag icon appears next to the clock. To place it elsewhere, use
`--section left`, `--section tray` or `--section right` instead of `--enable`.

You can also bind the panel to a key, for example in
`~/.config/hypr/bindings.conf`:

```
bindd = SUPER ALT, F, Unlock flag, exec, omarchy-shell io.github.tatlinr.omaflag toggle
```

> [!NOTE]
> With a Turkish system locale (`tr_TR`), Omarchy 4.5's plugin commands reject
> any plugin id containing an `i` with `invalid plugin id`. This is an Omarchy
> bug: bash ranges such as `[a-z]` skip `i` under Turkish collation. Until it is
> fixed, prefix the command with `LC_ALL=C.UTF-8`:
>
> ```bash
> LC_ALL=C.UTF-8 omarchy plugin add https://github.com/TATLINR/omaflag.git --enable
> ```

### Dependencies

Everything ships with Omarchy; there is nothing extra to install.

- `imagemagick` and `librsvg` (`rsvg-convert`) draw the frames
- `plymouth` and `limine-mkinitcpio` (or `mkinitcpio`) show the unlock screen
- `sudo` installs the theme

Tested on Omarchy 4.5 with full-disk encryption.

## Usage

1. Click the flag icon in the bar (arrow keys and Enter work too).
2. Pick a flag. A terminal opens and asks for your `sudo` password.
3. Reboot. The flag waves on the unlock screen.

To go back to the default screen, right-click the icon or pick
**Stock Omarchy unlock** at the end of the list. Choosing a theme under
**Appearance › Unlock** in the Omarchy menu also replaces omaflag.

The same actions work from a terminal:

```bash
cd ~/.config/omarchy/plugins/io.github.tatlinr.omaflag
./omaflag.sh list           # every flag: id, Turkish and English name
./omaflag.sh apply us       # install a flag
./omaflag.sh current        # the active flag, or "none"
./omaflag.sh reset          # back to the stock Omarchy unlock screen
./omaflag.sh render tr out/ # only draw the 30 frames, no sudo
```

## Flags

Türkiye comes first. The rest are roughly ordered by Omarchy usage: the United
States brings about 28% of ISO downloads, Brazil and Russia follow in site
traffic, and Iceland, Norway and Denmark lead per person.

![All 48 flags](assets/flags.jpg)

Türkiye, United States, Brazil, Russia, Germany, India, United Kingdom,
France, Canada, Poland, Netherlands, Spain, Italy, Ukraine, Japan,
South Korea, Sweden, Norway, Denmark, Finland, Iceland, Australia, Czechia,
Portugal, Belgium, Switzerland, Austria, Romania, Ireland, Greece, Hungary,
New Zealand, China, Indonesia, Argentina, Mexico, Chile, Colombia, Peru,
South Africa, Pakistan, Malaysia, Vietnam, Philippines, Venezuela, Cuba, Iran,
England.

To add a flag, put its SVG in `flags/<id>.svg` and add a row to
`flags/flags.tsv`; the comments at the top of that file explain the columns.

## How it works

omaflag installs its own Plymouth theme, `omaflag`, and leaves the stock
`omarchy` theme untouched.

1. **Frames, as your user.** The flag SVG is rendered and widened to the
   wordmark while the emblem keeps its proportions. Thirty frames of a
   travelling wave are then cut to the shape of
   `$OMARCHY_PATH/default/plymouth/logo.png`. No root is needed.
2. **Theme, with sudo.** In the terminal it opened, omaflag copies the stock
   `omarchy.script`, replaces the static logo with the 30 frames and adds a
   frame step to its refresh loop. It installs the result to
   `/usr/share/plymouth/themes/omaflag`, selects it in
   `/etc/plymouth/plymouthd.conf` and rebuilds the initramfs. Plymouth runs
   before your disk is unlocked, so the theme has to live in the initramfs,
   and writing there needs root.

`sudo` only ever runs in a visible terminal, after you pick a flag or reset.
Frames are checked (size, PNG header, no symlinks) before they are installed.
If the stock script lacks the lines omaflag expects, for example after a large
Omarchy update, it stops and changes nothing.

## Removal

```bash
~/.config/omarchy/plugins/io.github.tatlinr.omaflag/omaflag.sh reset
omarchy plugin remove io.github.tatlinr.omaflag
```

`reset` switches Plymouth back to the `omarchy` theme, deletes
`/usr/share/plymouth/themes/omaflag` and rebuilds the initramfs. Run it before
removing the plugin, or the last flag stays on your unlock screen.

## Development

```bash
bash tests/test.sh
```

The tests validate the manifest, run the marketplace security checks, patch
the stock Plymouth script, render a flag and lint the QML. Steps that need
Omarchy are skipped elsewhere.

## Credits

Made by İlknur Tatlı and Melih Emik. Flag artwork from
[flag-icons](https://github.com/lipis/flag-icons) (MIT).

## License

[MIT](LICENSE)
