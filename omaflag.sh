#!/bin/bash
# omaflag: a waving flag inside the Omarchy wordmark on the Plymouth unlock
# (disk password) screen.
#
#   omaflag.sh list                  id, Turkish and English name of every flag
#   omaflag.sh current               id of the active flag, or "none"
#   omaflag.sh render <id> <dir>     write the 30 animation frames (no root)
#   omaflag.sh preview <id> <file>   write a still preview of a flag (no root)
#   omaflag.sh apply <id>            render, then install with sudo
#   omaflag.sh reset                 restore the stock Omarchy unlock screen
#   omaflag.sh menu                  image picker with every flag
#
# Frames are rendered from the bundled SVG and from the wordmark of the
# installed Omarchy, so the shape always matches the running version. Only
# `apply` and `reset` use sudo, and they do so in the terminal they run in.
set -euo pipefail
# Turkish collation puts "i" outside [a-z]; ids are ASCII.
export LC_COLLATE=C

HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
FLAGS="$HERE/flags"
TABLE="$FLAGS/flags.tsv"
FRAMES=30
THEME=omaflag
THEME_DIR=/usr/share/plymouth/themes/$THEME
STOCK_DIR=/usr/share/plymouth/themes/omarchy
PLYMOUTH_CONF=/etc/plymouth/plymouthd.conf

die() {
  echo "omaflag: $*" >&2
  exit 1
}

need() {
  local tool
  for tool in "$@"; do
    command -v "$tool" >/dev/null 2>&1 || die "missing dependency: $tool"
  done
}

# Rows of the flag table without comments:
# id<TAB>tr<TAB>en<TAB>keepL<TAB>keepR[<TAB>zoom]
rows() {
  grep -v -e '^#' -e '^[[:space:]]*$' "$TABLE"
}

row_for() {
  local id=$1
  [[ $id =~ ^[a-z]{2}(-[a-z]{3})?$ ]] || die "invalid flag id '$id'"
  awk -F'\t' -v id="$id" '$1 == id { print; found = 1; exit } END { exit !found }' \
    <(rows) || die "unknown flag '$id' (see: omaflag.sh list)"
}

language() {
  local lang
  lang=$(tr -d '[:space:]' 2>/dev/null <"${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/language" || true)
  [[ -n $lang ]] || lang=${LANG%%_*}
  echo "${lang:-en}"
}

label_for() {
  local tr en
  IFS=$'\t' read -r _ tr en _ _ <<<"$(row_for "$1")"
  if [[ $(language) == tr ]]; then echo "$tr"; else echo "$en"; fi
}

# The stock wordmark is the stencil. A theme may have replaced logo.png in the
# installed Plymouth theme with its own picture, so prefer Omarchy's default.
wordmark() {
  local candidate
  for candidate in "${OMARCHY_PATH:-/usr/share/omarchy}/default/plymouth/logo.png" \
                   /usr/share/omarchy/default/plymouth/logo.png \
                   "$STOCK_DIR/logo.png"; do
    if [[ -f $candidate ]]; then
      echo "$candidate"
      return
    fi
  done
  die "Omarchy wordmark not found (is this Omarchy?)"
}

current() {
  local theme
  theme=$(awk -F= '/^[[:space:]]*Theme[[:space:]]*=/ { gsub(/[[:space:]]/, "", $2); print $2; exit }' \
    "$PLYMOUTH_CONF" 2>/dev/null || true)
  if [[ $theme == "$THEME" && -f $THEME_DIR/flag ]]; then
    head -n1 "$THEME_DIR/flag"
  else
    echo none
  fi
}

# Widen the flag to the wordmark: the keep range stays in proportion, the
# rest is stretched, and anything still missing repeats the edge colours.
build_base() {
  local id=$1 out=$2 width=$3 height=$4 work=$5
  local keep_l keep_r zoom fw kl kr cw lw0 rw0 rem lw rw final_height=$4
  IFS=$'\t' read -r _ _ _ keep_l keep_r zoom <<<"$(row_for "$id")"

  # zoom > 1 enlarges a small emblem; the flag is then cut to the wordmark
  # height around its middle.
  height=$(awk -v h="$height" -v z="${zoom:-1}" 'BEGIN { printf "%d", h * z + 0.5 }')
  rsvg-convert -h "$height" "$FLAGS/$id.svg" -o "$work/flag.png"
  fw=$(magick identify -format '%w' "$work/flag.png")

  kl=$(awk -v w="$fw" -v f="$keep_l" 'BEGIN { printf "%d", w * f + 0.5 }')
  kr=$(awk -v w="$fw" -v f="$keep_r" 'BEGIN { printf "%d", w * f + 0.5 }')
  cw=$((kr - kl)) lw0=$kl rw0=$((fw - kr)) rem=$((width - cw))

  if (( cw <= 0 || rem < 0 )); then
    magick "$work/flag.png" -resize "${width}x${height}!" \
      -gravity center -crop "${width}x${final_height}+0+0" +repage "$out"
    return
  fi

  local parts=()
  if (( lw0 + rw0 > 0 )); then
    lw=$((rem * lw0 / (lw0 + rw0)))
    rw=$((rem - lw))
    if (( lw0 > 0 && lw > 0 )); then
      magick "$work/flag.png" -crop "${lw0}x${height}+0+0" +repage -resize "${lw}x${height}!" "$work/l.png"
      parts+=("$work/l.png")
    fi
  fi
  magick "$work/flag.png" -crop "${cw}x${height}+${kl}+0" +repage "$work/c.png"
  parts+=("$work/c.png")
  if (( lw0 + rw0 > 0 && rw0 > 0 && rw > 0 )); then
    magick "$work/flag.png" -crop "${rw0}x${height}+${kr}+0" +repage -resize "${rw}x${height}!" "$work/r.png"
    parts+=("$work/r.png")
  fi

  local joined_w offset
  magick "${parts[@]}" +append +repage "$work/joined.png"
  joined_w=$(magick identify -format '%w' "$work/joined.png")
  offset=$(((width - joined_w) / 2))
  magick "$work/joined.png" -virtual-pixel edge \
    -set option:distort:viewport "${width}x${height}-${offset}+0" \
    -distort SRT 0 +repage \
    -gravity center -crop "${width}x${final_height}+0+0" +repage "$out"
}

# One frame: a travelling wave that grows toward the fly end, light/shadow
# following the folds, cut out by the wordmark's alpha channel.
render_frame() {
  local base=$1 mask=$2 number=$3 out=$4 phase
  phase=$(awk -v n="$number" -v f="$FRAMES" 'BEGIN { printf "%.6f", 2 * 3.14159265358979 * n / f }')
  magick "$base" -interpolate bilinear -virtual-pixel edge \
    -fx "xx=i/(w-1); th=2*pi*i/360-$phase; wv=(3+10*xx)*sin(th)+1.5*xx*sin(2*th); sh=0.90+0.08*cos(th)+0.02*cos(2*th+1.1); p{i,j-wv}*sh" \
    \( "$mask" -alpha extract \) -alpha off -compose CopyOpacity -composite \
    "PNG32:$out"
}

render() {
  local id=$1 out=$2 mask width height work
  need rsvg-convert magick
  row_for "$id" >/dev/null
  [[ -f $FLAGS/$id.svg ]] || die "missing flags/$id.svg"
  mask=$(wordmark)
  read -r width height < <(magick identify -format '%w %h\n' "$mask")
  mkdir -p -- "$out"
  work=$(mktemp -d)

  build_base "$id" "$work/base.png" "$width" "$height" "$work"

  local number pids=() jobs
  jobs=$(nproc 2>/dev/null || echo 4)
  for ((number = 0; number < FRAMES; number++)); do
    render_frame "$work/base.png" "$mask" "$number" "$out/logo-$(printf %02d "$number").png" &
    pids+=($!)
    if (( ${#pids[@]} >= jobs )); then
      wait "${pids[0]}"
      pids=("${pids[@]:1}")
    fi
  done
  for number in "${pids[@]}"; do wait "$number"; done

  cp -- "$out/logo-00.png" "$out/logo.png"
  rm -rf -- "$work"
}

font_file() {
  fc-match -f '%{file}' 'sans:bold' 2>/dev/null || true
}

# 1600x900 picker card with the label drawn in, so Turkish names keep their
# exact spelling (the picker's own labels title-case with an ASCII regex).
card() {
  local source=$1 label=$2 out=$3 font args=()
  font=$(font_file)
  [[ -n $font ]] && args=(-font "$font")
  magick -size 1600x900 xc:'#0b0c16' \
    \( "$source" -resize 1300x520 \) -gravity center -geometry +0-60 -composite \
    -fill '#0b0c16' -draw 'rectangle 0,715 1600,815' \
    -fill '#78beff' -draw 'rectangle 0,715 1600,717' \
    "${args[@]}" -pointsize 44 -fill '#f4f4f8' -gravity north -annotate +0+735 "$label" \
    "$out"
}

preview() {
  local id=$1 out=$2 work mask
  work=$(mktemp -d)
  mask=$(wordmark)
  read -r width height < <(magick identify -format '%w %h\n' "$mask")
  build_base "$id" "$work/base.png" "$width" "$height" "$work"
  render_frame "$work/base.png" "$mask" 7 "$work/frame.png"
  card "$work/frame.png" "$(label_for "$id")" "$out"
  rm -rf -- "$work"
}

# Turns the stock omarchy.script into the omaflag one. Fails (exit 3) unless
# both anchors are found exactly once, so an unexpected Omarchy version is
# left untouched.
patch_awk='
/^logo\.image = Image\("logo\.png"\);[[:space:]]*$/ {
  print "global.omaflag_frames = [];"
  for (n = 0; n < frames; n++) printf "global.omaflag_frames[%d] = Image(\"logo-%02d.png\");\n", n, n
  print "global.omaflag_count = " frames ";"
  print "global.omaflag_index = 0;"
  print "global.omaflag_tick = 0;"
  print "logo.image = global.omaflag_frames[0];"
  replaced++
  next
}
/^fun refresh_callback\(\)[[:space:]]*\{[[:space:]]*$/ {
  print
  print "  # omaflag: next flag frame every third 50 Hz tick (about 16.7 fps)."
  print "  global.omaflag_tick++;"
  print "  if (global.omaflag_tick >= 3) {"
  print "    global.omaflag_tick = 0;"
  print "    global.omaflag_index++;"
  print "    if (global.omaflag_index >= global.omaflag_count) global.omaflag_index = 0;"
  print "    logo.sprite.SetImage(global.omaflag_frames[global.omaflag_index]);"
  print "  }"
  hooked++
  next
}
{ print }
END { if (replaced != 1 || hooked != 1) exit 3 }
'

# plymouth-set-default-theme cannot add the key to a plymouthd.conf without a
# [Daemon] section (an empty file after a crash, say) and then says nothing.
# Select the theme, repair that case, and check the result.
select_theme='
  select_theme() {
    local want=$1 conf=/etc/plymouth/plymouthd.conf
    plymouth-set-default-theme "$want"
    if [[ $(plymouth-set-default-theme) != "$want" ]] && ! grep -q "^\[Daemon\]" "$conf" 2>/dev/null; then
      printf "[Daemon]\nTheme=%s\n" "$want" >>"$conf"
    fi
    [[ $(plymouth-set-default-theme) == "$want" ]] || { echo "omaflag: could not select Plymouth theme $want" >&2; exit 1; }
  }
'

rebuild_initramfs='
  if command -v limine-mkinitcpio >/dev/null 2>&1; then
    limine-mkinitcpio
  else
    mkinitcpio -P
  fi
  # Flush the theme, plymouthd.conf and the new image before a reboot.
  sync
'

# Runs as root. Copies only the expected frame files out of the user's
# staging directory, checks each one, and builds the theme from the colours
# and assets of the installed Omarchy theme.
root_install='
  set -euo pipefail
  PATH=/usr/bin:/bin
  export LC_ALL=C
  stage=$1 id=$2 frames=$3 theme=$4 theme_dir=$5 stock_dir=$6 patch_awk=$7
'"$select_theme"'
  fail() { echo "omaflag: $*" >&2; exit 1; }

  [[ $id =~ ^[a-z]{2}(-[a-z]{3})?$ ]] || fail "invalid flag id"
  [[ -d $stage && ! -L $stage ]] || fail "staging directory missing"
  [[ -f $stock_dir/omarchy.script ]] || fail "stock Omarchy Plymouth theme not found in $stock_dir"

  new=$(mktemp -d "${theme_dir}.new.XXXXXX")
  trap "rm -rf -- \"$new\"" EXIT
  chmod 0755 "$new"

  for ((n = 0; n < frames; n++)); do
    name=$(printf "logo-%02d.png" "$n")
    src=$stage/$name
    [[ -f $src && ! -L $src ]] || fail "missing frame $name"
    size=$(stat -c %s -- "$src")
    (( size > 0 && size <= 4194304 )) || fail "frame $name has an unexpected size"
    [[ $(head -c 8 -- "$src" | od -An -tx1 | tr -d " \n") == 89504e470d0a1a0a ]] || fail "frame $name is not a PNG"
    install -o root -g root -m 0644 -- "$src" "$new/$name"
  done
  install -o root -g root -m 0644 -- "$new/logo-00.png" "$new/logo.png"

  for asset in bullet.png entry.png lock.png progress_bar.png progress_box.png; do
    [[ -f $stock_dir/$asset ]] || fail "stock asset $asset missing"
    install -o root -g root -m 0644 -- "$stock_dir/$asset" "$new/$asset"
  done

  # The stock script with two additions: the frames instead of logo.png, and
  # a frame step at the top of the refresh callback.
  awk -v frames="$frames" "$patch_awk" "$stock_dir/omarchy.script" >"$new/$theme.script" \
    || fail "this Omarchy version has an unexpected omarchy.script; nothing was changed"
  chmod 0644 "$new/$theme.script"

  console_bg=$(awk -F= "/^ConsoleLogBackgroundColor=/ { print \$2; exit }" "$stock_dir/omarchy.plymouth" 2>/dev/null || true)
  [[ $console_bg =~ ^0x[0-9a-fA-F]{6}$ ]] || console_bg=0x1a1b26
  cat >"$new/$theme.plymouth" <<PLY
[Plymouth Theme]
Name=Omarchy Flag
Description=Omarchy unlock screen with a waving flag in the wordmark (omaflag).
ModuleName=script

[script]
ImageDir=$theme_dir
ScriptFile=$theme_dir/$theme.script
ConsoleLogBackgroundColor=$console_bg
MonospaceFont=Cantarell 11
Font=Cantarell 11
PLY
  echo "$id" >"$new/flag"
  chmod 0644 "$new/$theme.plymouth" "$new/flag"

  rm -rf -- "$theme_dir"
  mv -T -- "$new" "$theme_dir"
  trap - EXIT

  echo "==> Selecting Plymouth theme $theme"
  select_theme "$theme"
  echo "==> Rebuilding initramfs"
'"$rebuild_initramfs"

root_reset='
  set -euo pipefail
  PATH=/usr/bin:/bin
  export LC_ALL=C
  theme_dir=$1
'"$select_theme"'
  echo "==> Selecting Plymouth theme omarchy"
  select_theme omarchy
  rm -rf -- "$theme_dir"
  echo "==> Rebuilding initramfs"
'"$rebuild_initramfs"

STAGE=""
apply() {
  local id=$1 label
  (( EUID != 0 )) || die "run as your user; omaflag asks for sudo itself"
  need sudo plymouth-set-default-theme
  label=$(label_for "$id")
  STAGE=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/omaflag.XXXXXX")
  trap 'rm -rf -- "$STAGE"' EXIT

  echo "==> Rendering $label ($FRAMES frames)"
  render "$id" "$STAGE"
  sudo /bin/bash -c "$root_install" bash "$STAGE" "$id" "$FRAMES" "$THEME" "$THEME_DIR" "$STOCK_DIR" "$patch_awk"
  echo
  echo "Done: $label waves on the next boot's unlock screen."
}

reset() {
  (( EUID != 0 )) || die "run as your user; omaflag asks for sudo itself"
  need sudo plymouth-set-default-theme
  sudo /bin/bash -c "$root_reset" bash "$THEME_DIR"
  echo
  echo "Done: the stock Omarchy unlock screen is back."
}

terminal() {
  local command
  printf -v command '%q ' "$HERE/omaflag.sh" "$@"
  if command -v omarchy-launch-floating-terminal-with-presentation >/dev/null 2>&1; then
    omarchy-launch-floating-terminal-with-presentation "$command"
  else
    bash -c "$command"
  fi
}

menu() {
  need omarchy-menu-images magick rsvg-convert
  local cache lang stamp id tr en choice selected active
  lang=$(language)
  # Omarchy's own unlock themes stay selectable when this picker replaces
  # Appearance > Unlock.
  local themes=()
  if command -v omarchy-plymouth-list >/dev/null 2>&1; then
    mapfile -t themes < <(omarchy-plymouth-list 2>/dev/null)
  fi
  stamp="$( { sha256sum "$TABLE" "$(wordmark)" "$HERE/omaflag.sh"; printf '%s\n' "${themes[@]}"; } | sha256sum | cut -c1-16)-$lang"
  cache="${XDG_CACHE_HOME:-$HOME/.cache}/omaflag/picker-$stamp"

  if [[ ! -f $cache/.complete ]]; then
    rm -rf -- "${XDG_CACHE_HOME:-$HOME/.cache}/omaflag"
    mkdir -p -- "$cache"
    local n=0 pids=() jobs
    jobs=$(nproc 2>/dev/null || echo 4)
    while IFS=$'\t' read -r id _ _ _ _; do
      n=$((n + 1))
      preview "$id" "$cache/$(printf %02d "$n")-$id.png" &
      pids+=($!)
      if (( ${#pids[@]} >= jobs )); then wait "${pids[0]}"; pids=("${pids[@]:1}"); fi
    done < <(rows)
    for id in "${pids[@]}"; do wait "$id"; done
    if [[ -f ${OMARCHY_PATH:-/usr/share/omarchy}/default/plymouth/preview-unlock.png ]]; then
      card "${OMARCHY_PATH:-/usr/share/omarchy}/default/plymouth/preview-unlock.png" \
        "$([[ $lang == tr ]] && echo 'Varsayılan Omarchy' || echo 'Stock Omarchy')" "$cache/99-default.png"
    fi
    local name src
    for name in "${themes[@]}"; do
      [[ $name =~ ^[A-Za-z0-9._-]+$ ]] || continue
      src="$(omarchy-theme-dir "$name" 2>/dev/null)/preview-unlock.png"
      [[ -f $src ]] || continue
      card "$src" "$([[ $lang == tr ]] && echo 'Tema' || echo 'Theme'): $name" "$cache/98-theme-$name.png"
    done
    touch "$cache/.complete"
  fi

  active=$(current)
  selected=$(find "$cache" -maxdepth 1 -name "*-$active.png" -print -quit)
  [[ -n $selected ]] || selected=$cache/99-default.png
  local args=(--print-name)
  [[ -f $selected ]] && args+=(--selected "$selected")

  choice=$(omarchy-menu-images "${args[@]}" "$cache") || exit 0
  choice=${choice##*/}
  choice=${choice%.png}
  [[ -n $choice ]] || exit 0
  choice=${choice#*-}
  if [[ $choice == default ]]; then
    terminal reset
  elif [[ $choice == theme-* ]]; then
    local command
    printf -v command 'omarchy-plymouth-set-by-theme %q' "${choice#theme-}"
    omarchy-launch-floating-terminal-with-presentation "$command"
  else
    terminal apply "$choice"
  fi
}

case "${1:-}" in
  list)
    rows | cut -f1-3
    ;;
  current)
    current
    ;;
  render)
    (( $# == 3 )) || die "usage: omaflag.sh render <id> <dir>"
    render "$2" "$3"
    ;;
  preview)
    (( $# == 3 )) || die "usage: omaflag.sh preview <id> <file.png>"
    preview "$2" "$3"
    ;;
  apply)
    (( $# == 2 )) || die "usage: omaflag.sh apply <id>"
    apply "$2"
    ;;
  reset)
    reset
    ;;
  menu)
    menu
    ;;
  patch-script)
    (( $# == 2 )) || die "usage: omaflag.sh patch-script <omarchy.script>"
    awk -v frames="$FRAMES" "$patch_awk" "$2"
    ;;
  terminal)
    shift
    terminal "$@"
    ;;
  *)
    sed -n '2,13s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"
    exit 2
    ;;
esac
