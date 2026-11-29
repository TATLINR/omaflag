#!/bin/bash
# Backs the "Appearance > Unlock" menu row with the native Omarchy image
# picker, listing every bundled waving flag plus the stock unlock screen.
set -uo pipefail

HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
PREVIEW_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/omarchy/flags-unlock-selector"

# id|Turkish label| Plymouth theme name (turkey is special)
ENTRIES=(
  "turkey|Türkiye|omarchy-tr"
  "india|Hindistan|omarchy-india"
  "germany|Almanya|omarchy-germany"
  "france|Fransa|omarchy-france"
  "usa|ABD|omarchy-usa"
  "ukraine|Ukrayna|omarchy-ukraine"
  "russia|Rusya|omarchy-russia"
  "italy|İtalya|omarchy-italy"
  "china|Çin|omarchy-china"
  "spain|İspanya|omarchy-spain"
  "brazil|Brezilya|omarchy-brazil"
  "venezuela|Venezuela|omarchy-venezuela"
  "cuba|Küba|omarchy-cuba"
  "northkorea|Kuzey Kore|omarchy-northkorea"
  "indonesia|Endonezya|omarchy-indonesia"
  "argentina|Arjantin|omarchy-argentina"
  "iran|İran|omarchy-iran"
  "denmark|Danimarka|omarchy-denmark"
  "austria|Avusturya|omarchy-austria"
  "netherlands|Hollanda|omarchy-netherlands"
  "england|İngiltere|omarchy-england"
  "southafrica|Güney Afrika|omarchy-southafrica"
  "pakistan|Pakistan|omarchy-pakistan"
  "switzerland|İsviçre|omarchy-switzerland"
  "malaysia|Malezya|omarchy-malaysia"
  "vietnam|Vietnam|omarchy-vietnam"
  "philippines|Filipinler|omarchy-philippines"
  "mexico|Meksika|omarchy-mexico"
  "chile|Şili|omarchy-chile"
  "colombia|Kolombiya|omarchy-colombia"
  "peru|Peru|omarchy-peru"
)

rm -rf -- "$PREVIEW_DIR"
mkdir -p "$PREVIEW_DIR"

stock_preview=/usr/share/omarchy/default/plymouth/preview-unlock.png
if [[ -f $stock_preview ]]; then
  ln -s "$stock_preview" "$PREVIEW_DIR/Varsayılan.png"
fi

for entry in "${ENTRIES[@]}"; do
  id=${entry%%|*}
  rest=${entry#*|}
  label=${rest%%|*}
  preview="$HERE/themes/$id/preview-static.png"
  [[ -f $preview ]] && ln -s "$preview" "$PREVIEW_DIR/$label.png"
done

# Keep the stock Omarchy unlock themes available alongside the flags.
while read -r name; do
  [[ -n $name ]] || continue
  src="$(omarchy-theme-dir "$name")/preview-unlock.png"
  [[ -f $src ]] && ln -s "$src" "$PREVIEW_DIR/Tema: $name.png"
done < <(omarchy-plymouth-list 2>/dev/null)

current=$(awk -F= '/^[[:space:]]*Theme[[:space:]]*=/ {
  gsub(/[[:space:]]/, "", $2); print $2; exit
}' /etc/plymouth/plymouthd.conf 2>/dev/null || true)

selected=""
for entry in "${ENTRIES[@]}"; do
  id=${entry%%|*}
  rest=${entry#*|}
  label=${rest%%|*}
  theme=${rest#*|}
  if [[ -n $current && $current == "$theme" ]]; then
    selected="$PREVIEW_DIR/$label.png"
    break
  fi
done

if [[ -z $selected ]]; then
  stock_current=$(omarchy-plymouth-current 2>/dev/null || true)
  if [[ -n $stock_current && $stock_current != default ]]; then
    selected="$PREVIEW_DIR/Tema: $stock_current.png"
  else
    selected="$PREVIEW_DIR/Varsayılan.png"
  fi
fi

selector_args=(--print-name --show-labels)
[[ -n $selected && -e $selected ]] && selector_args+=(--selected "$selected")

choice=$(omarchy-menu-images "${selector_args[@]}" "$PREVIEW_DIR") || exit 0
[[ -n $choice ]] || exit 0

if [[ $choice == "Varsayılan" ]]; then
  omarchy-launch-floating-terminal-with-presentation \
    "sudo bash $(printf %q "$HERE/reset-flag.sh")"
  exit 0
fi

if [[ $choice == "Tema: "* ]]; then
  theme_name=${choice#"Tema: "}
  omarchy-launch-floating-terminal-with-presentation \
    "omarchy-plymouth-set-by-theme $(printf %q "$theme_name")"
  exit 0
fi

country=""
for entry in "${ENTRIES[@]}"; do
  id=${entry%%|*}
  rest=${entry#*|}
  label=${rest%%|*}
  if [[ $choice == "$label" ]]; then
    country=$id
    break
  fi
done

[[ -n $country ]] || exit 0
omarchy-launch-floating-terminal-with-presentation \
  "sudo bash $(printf %q "$HERE/apply-flag.sh") $(printf %q "$country")"
