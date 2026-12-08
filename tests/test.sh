#!/bin/bash
# Checks for omaflag. Needs no root and changes nothing on the system.
#   bash tests/test.sh
# On a machine without Omarchy, point OMARCHY_PATH at an Omarchy tree
# (…/usr/share/omarchy) to lint against its shell and use its wordmark.
set -uo pipefail
export LC_ALL=C.UTF-8

PLUGIN=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
OMARCHY_PATH=${OMARCHY_PATH:-/usr/share/omarchy}
STOCK_SCRIPT=/usr/share/plymouth/themes/omarchy/omarchy.script
[[ -f $STOCK_SCRIPT ]] || STOCK_SCRIPT=$OMARCHY_PATH/default/plymouth/omarchy.script
fail=0
ok()  { echo "  OK: $*"; }
bad() { echo "  FAIL: $*"; fail=1; }
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

echo "== manifest =="
if command -v omarchy >/dev/null 2>&1; then
  omarchy plugin validate "$PLUGIN" && ok "omarchy plugin validate" || bad "omarchy plugin validate"
elif [[ -x $OMARCHY_PATH/bin/omarchy-plugin-validate || -f /usr/bin/omarchy-plugin-validate ]]; then
  bash "$(command -v omarchy-plugin-validate || echo "$OMARCHY_PATH/bin/omarchy-plugin-validate")" "$PLUGIN" \
    && ok "omarchy-plugin-validate" || bad "omarchy-plugin-validate"
else
  echo "  SKIP: omarchy plugin validate (not on Omarchy)"
fi
jq -e '.schemaVersion == 1 and (.author | length > 0) and (.description | length > 0)
       and (.id | startswith("omarchy.") | not)' "$PLUGIN/manifest.json" >/dev/null \
  && ok "manifest fields" || bad "manifest fields"
for f in manifest.json README.md LICENSE Panel.qml omaflag.sh flags/flags.tsv; do
  [[ -f $PLUGIN/$f ]] || bad "missing $f"
done
link=$(find "$PLUGIN" -name .git -prune -o -type l -print -quit)
[[ -z $link ]] && ok "no symlinks" || bad "symlink: $link"

echo "== security baseline =="
if grep -rnE '(curl|wget)[^|]*\|[[:space:]]*(ba|z)?sh|cargo install --git|NOPASSWD|/tmp/[^ ]*\.pid' \
     --include='*.sh' --include='*.qml' --include='*.json*' "$PLUGIN" | grep -v '^.*tests/test.sh'; then
  bad "forbidden pattern found"
else
  ok "no pipe-to-shell, remote installs, NOPASSWD or /tmp pid files"
fi

echo "== flags =="
count=0
while IFS=$'\t' read -r id tr en kl kr zoom; do
  [[ $id == \#* || -z $id ]] && continue
  count=$((count + 1))
  [[ $id =~ ^[a-z]{2}(-[a-z]{3})?$ ]] || bad "bad id $id"
  [[ -f $PLUGIN/flags/$id.svg ]] || bad "missing flags/$id.svg"
  [[ -n $tr && -n $en ]] || bad "$id: missing label"
  awk -v a="$kl" -v b="$kr" 'BEGIN { exit !(a >= 0 && b <= 1 && a <= b) }' || bad "$id: bad keep range"
  grep -qiE '<script|href="https?:' "$PLUGIN/flags/$id.svg" && bad "$id.svg has scripts or remote refs"
done <"$PLUGIN/flags/flags.tsv"
(( count >= 40 )) && ok "$count flags" || bad "only $count flags"
head -n 20 "$PLUGIN/flags/flags.tsv" | grep -v '^#' | head -n1 | grep -q $'^tr\t' \
  && ok "Türkiye is first" || bad "Türkiye is not first"
for svg in "$PLUGIN"/flags/*.svg; do
  id=${svg##*/}; id=${id%.svg}
  grep -q $'^'"$id"$'\t' "$PLUGIN/flags/flags.tsv" || bad "flags/$id.svg not in flags.tsv"
done

echo "== scripts =="
bash -n "$PLUGIN/omaflag.sh" && bash -n "$0" && ok "bash syntax" || bad "bash syntax"
if command -v shellcheck >/dev/null 2>&1; then
  shellcheck -S warning "$PLUGIN/omaflag.sh" && ok "shellcheck" || bad "shellcheck"
fi
"$PLUGIN/omaflag.sh" list | grep -q $'^tr\tTürkiye' && ok "list" || bad "list"
"$PLUGIN/omaflag.sh" current >/dev/null && ok "current" || bad "current"

echo "== Plymouth script patch =="
if [[ -f $STOCK_SCRIPT ]]; then
  if "$PLUGIN/omaflag.sh" patch-script "$STOCK_SCRIPT" >"$work/omaflag.script"; then
    grep -q 'global.omaflag_frames\[29\] = Image("logo-29.png");' "$work/omaflag.script" \
      && grep -q 'logo.sprite.SetImage(global.omaflag_frames' "$work/omaflag.script" \
      && ok "patched $STOCK_SCRIPT" || bad "patched script incomplete"
  else
    bad "omarchy.script anchors not found"
  fi
else
  echo "  SKIP: no stock omarchy.script"
fi

echo "== render =="
if [[ ! -f $OMARCHY_PATH/default/plymouth/logo.png && ! -f /usr/share/plymouth/themes/omarchy/logo.png ]]; then
  echo "  SKIP: no Omarchy wordmark to render against"
elif "$PLUGIN/omaflag.sh" render tr "$work/tr" >/dev/null; then
  frames=$(find "$work/tr" -name 'logo-??.png' | wc -l)
  size=$(magick identify -format '%wx%h' "$work/tr/logo-00.png")
  want=$(magick identify -format '%wx%h' "$OMARCHY_PATH/default/plymouth/logo.png" 2>/dev/null \
    || magick identify -format '%wx%h' /usr/share/plymouth/themes/omarchy/logo.png)
  [[ $frames -eq 30 ]] && ok "30 frames" || bad "$frames frames"
  [[ $size == "$want" ]] && ok "frame size $size matches the wordmark" || bad "frame size $size, wordmark $want"
  cmp -s "$work/tr/logo-00.png" "$work/tr/logo-15.png" && bad "frames do not move" || ok "frames animate"
else
  bad "render tr"
fi

echo "== QML =="
QMLLINT=$(command -v /usr/lib/qt6/bin/qmllint || command -v qmllint6 || command -v qmllint)
if [[ -n $QMLLINT && -d $OMARCHY_PATH/shell ]]; then
  mkdir -p "$work/qml"
  ln -s "$OMARCHY_PATH/shell" "$work/qml/qs"
  out=$("$QMLLINT" -I "$work/qml" -I "$OMARCHY_PATH/shell" "$PLUGIN"/*.qml 2>&1)
  if [[ -z $out ]]; then ok "qmllint clean"; else bad "qmllint:"; echo "$out"; fi
else
  echo "  SKIP: qmllint or Omarchy shell not found"
fi

echo "== registry =="
if command -v omarchy >/dev/null 2>&1; then
  if omarchy plugin list --json 2>/dev/null | jq -e '.[] | select(.id == "io.github.tatlinr.omaflag")' >/dev/null; then
    ok "registered with omarchy-shell"
  else
    echo "  NOTE: not registered (omarchy-shell shell rescanPlugins)"
  fi
fi

echo
if [[ $fail -eq 0 ]]; then echo "ALL TESTS PASSED"; else echo "TESTS FAILED"; exit 1; fi
