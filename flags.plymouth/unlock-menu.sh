#!/bin/bash
# Görünüm > Kilit aç: all waving flags plus the stock Omarchy unlock themes.
#
# Omarchy's image picker title-cases labels with an ASCII-only regex, which
# breaks Turkish names (İspanya -> İSpanya, Çin -> ÇIn). The real labels are
# therefore drawn into the preview images by make_selector_previews.py and the
# picker is opened without --show-labels. File names stay ASCII slugs and are
# only used to map the selection back to a flag/theme.
set -uo pipefail

HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
PREVIEW_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/omarchy/flags-unlock-selector"
MANIFEST="$PREVIEW_DIR/manifest.tsv"

# id|slug|Turkish label|English label|Plymouth theme
ENTRIES=(
  "turkey|turkey|Türkiye|Turkey|omarchy-tr"
  "india|india|Hindistan|India|omarchy-india"
  "germany|germany|Almanya|Germany|omarchy-germany"
  "france|france|Fransa|France|omarchy-france"
  "usa|usa|ABD|USA|omarchy-usa"
  "ukraine|ukraine|Ukrayna|Ukraine|omarchy-ukraine"
  "russia|russia|Rusya|Russia|omarchy-russia"
  "italy|italy|İtalya|Italy|omarchy-italy"
  "china|china|Çin|China|omarchy-china"
  "spain|spain|İspanya|Spain|omarchy-spain"
  "brazil|brazil|Brezilya|Brazil|omarchy-brazil"
  "venezuela|venezuela|Venezuela|Venezuela|omarchy-venezuela"
  "cuba|cuba|Küba|Cuba|omarchy-cuba"
  "northkorea|northkorea|Kuzey Kore|North Korea|omarchy-northkorea"
  "indonesia|indonesia|Endonezya|Indonesia|omarchy-indonesia"
  "argentina|argentina|Arjantin|Argentina|omarchy-argentina"
  "iran|iran|İran|Iran|omarchy-iran"
  "denmark|denmark|Danimarka|Denmark|omarchy-denmark"
  "austria|austria|Avusturya|Austria|omarchy-austria"
  "netherlands|netherlands|Hollanda|Netherlands|omarchy-netherlands"
  "england|england|İngiltere|England|omarchy-england"
  "southafrica|southafrica|Güney Afrika|South Africa|omarchy-southafrica"
  "pakistan|pakistan|Pakistan|Pakistan|omarchy-pakistan"
  "switzerland|switzerland|İsviçre|Switzerland|omarchy-switzerland"
  "malaysia|malaysia|Malezya|Malaysia|omarchy-malaysia"
  "vietnam|vietnam|Vietnam|Vietnam|omarchy-vietnam"
  "philippines|philippines|Filipinler|Philippines|omarchy-philippines"
  "mexico|mexico|Meksika|Mexico|omarchy-mexico"
  "chile|chile|Şili|Chile|omarchy-chile"
  "colombia|colombia|Kolombiya|Colombia|omarchy-colombia"
  "peru|peru|Peru|Peru|omarchy-peru"
)

language=$(tr -d '[:space:]' <"$HOME/.config/omarchy/language" 2>/dev/null || true)
if [[ -z $language ]]; then
  language=${LANG%%_*}
fi
default_slug=default
theme_prefix="Tema: "
if [[ $language != tr ]]; then
  label_column=5
  default_slug=default
  theme_prefix="Theme: "
fi

rm -rf -- "$PREVIEW_DIR"
mkdir -p "$PREVIEW_DIR"

# Manifest rows: slug<TAB>visible label<TAB>source image
manifest_tmp=$(mktemp)
trap 'rm -f "$manifest_tmp"' EXIT

stock_preview=/usr/share/omarchy/default/plymouth/preview-unlock.png
{
  if [[ -f $stock_preview ]]; then
    printf 'default\t%s\t%s\n' \
      "$(if [[ $language == tr ]]; then echo Varsayılan; else echo Default; fi)" "$stock_preview"
  fi

  for entry in "${ENTRIES[@]}"; do
    IFS='|' read -r id slug label_tr label_en theme <<<"$entry"
    if [[ $language == tr ]]; then label=$label_tr; else label=$label_en; fi
    preview="$HERE/themes/$id/unlock-preview.png"
    [[ -f $preview ]] || preview="$HERE/themes/$id/preview-static.png"
    [[ -f $preview ]] && printf '%s\t%s\t%s\n' "$slug" "$label" "$preview"
  done

  while read -r name; do
    [[ -n $name ]] || continue
    src="$(omarchy-theme-dir "$name" 2>/dev/null)/preview-unlock.png"
    [[ -f $src ]] && printf 'tema-%s\t%s%s\t%s\n' "$name" "$theme_prefix" "$name" "$src"
  done < <(omarchy-plymouth-list 2>/dev/null)
} >"$manifest_tmp"
cp -- "$manifest_tmp" "$MANIFEST"

selector_args=(--print-name)
if python3 "$HERE/make_selector_previews.py" "$MANIFEST" "$PREVIEW_DIR"; then
  :
else
  # Fallback if Pillow is unavailable: raw thumbnails, ASCII labels only.
  while IFS=$'\t' read -r slug label source; do
    [[ -f $source ]] && ln -s "$source" "$PREVIEW_DIR/$slug.png"
  done <"$MANIFEST"
  selector_args+=(--show-labels)
fi

# Preselect the active flag/theme.
current=$(awk -F= '/^[[:space:]]*Theme[[:space:]]*=/ {
  gsub(/[[:space:]]/, "", $2); print $2; exit
}' /etc/plymouth/plymouthd.conf 2>/dev/null || true)

selected=""
for entry in "${ENTRIES[@]}"; do
  IFS='|' read -r id slug label_tr label_en theme <<<"$entry"
  if [[ -n $current && $current == "$theme" ]]; then
    selected="$slug"
    break
  fi
done

if [[ -z $selected ]]; then
  stock_current=$(omarchy-plymouth-current 2>/dev/null || true)
  if [[ -n $stock_current && $stock_current != default ]] &&
     [[ -e $PREVIEW_DIR/tema-$stock_current.png ]]; then
    selected="tema-$stock_current"
  else
    selected=$default_slug
  fi
fi

[[ -e $PREVIEW_DIR/$selected.png ]] && selector_args+=(--selected "$PREVIEW_DIR/$selected.png")

choice=$(omarchy-menu-images "${selector_args[@]}" "$PREVIEW_DIR") || exit 0
[[ -n $choice ]] || exit 0

if [[ $choice == "$default_slug" ]]; then
  omarchy-launch-floating-terminal-with-presentation \
    "sudo bash $(printf %q "$HERE/reset-flag.sh")"
  exit 0
fi

if [[ $choice == tema-* ]]; then
  theme_name=${choice#tema-}
  omarchy-launch-floating-terminal-with-presentation \
    "omarchy-plymouth-set-by-theme $(printf %q "$theme_name")"
  exit 0
fi

country=""
for entry in "${ENTRIES[@]}"; do
  IFS='|' read -r id slug label_tr label_en theme <<<"$entry"
  if [[ $choice == "$slug" ]]; then
    country=$id
    break
  fi
done

[[ -n $country ]] || exit 0
omarchy-launch-floating-terminal-with-presentation \
  "sudo bash $(printf %q "$HERE/apply-flag.sh") $(printf %q "$country")"
