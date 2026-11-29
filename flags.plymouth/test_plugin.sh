#!/bin/bash
# Local checks for the flags.plymouth shell plugin.
set -uo pipefail

PLUGIN=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
fail=0

ok()   { echo "  OK: $*"; }
bad()  { echo "  FAIL: $*"; fail=1; }

echo "== manifest =="
if omarchy plugin validate "$PLUGIN"; then ok "omarchy plugin validate"; else bad "omarchy plugin validate"; fi

echo "== layout =="
for f in manifest.json Panel.qml apply-flag.sh reset-flag.sh unlock-menu.sh make_selector_previews.py README.md; do
  [[ -f $PLUGIN/$f ]] && ok "$f" || bad "missing $f"
done
link=$(find "$PLUGIN" -name .git -prune -o -type l -print -quit)
[[ -z $link ]] && ok "no symlinks" || bad "symlink: $link"

for c in turkey india germany france usa ukraine russia italy \
  china spain brazil venezuela cuba northkorea indonesia argentina iran \
  denmark austria netherlands england southafrica pakistan switzerland \
  malaysia vietnam philippines mexico chile colombia peru; do
  d="$PLUGIN/themes/$c"
  [[ -d $d ]] || { bad "missing themes/$c"; continue; }
  missing=0
  for f in install.sh revert.sh logo.png preview-static.png unlock-preview.png "$([[ $c == turkey ]] && echo omarchy-tr || echo omarchy-$c).script" "$([[ $c == turkey ]] && echo omarchy-tr || echo omarchy-$c).plymouth"; do
    [[ -f $d/$f ]] || { bad "themes/$c missing $f"; missing=1; }
  done
  frames=0
  for n in $(seq -w 0 29); do [[ -f $d/logo-$n.png ]] && frames=$((frames + 1)); done
  [[ $frames -eq 30 ]] && ok "themes/$c: 30 frames" || bad "themes/$c: only $frames frames"
  [[ $missing -eq 0 ]] && ok "themes/$c: files"
done

echo "== scripts =="
for s in "$PLUGIN"/apply-flag.sh "$PLUGIN"/reset-flag.sh "$PLUGIN"/unlock-menu.sh \
         "$PLUGIN"/themes/*/install.sh "$PLUGIN"/themes/*/revert.sh; do
  if bash -n "$s"; then :; else bad "syntax: $s"; fi
done
ok "bash syntax checked"

echo "== QML =="
if command -v qmllint >/dev/null 2>&1; then
  if QML2_IMPORT_PATH=/usr/share/omarchy/shell qmllint "$PLUGIN/Panel.qml" 2>/tmp/flags-qmllint.err; then
    ok "qmllint"
  else
    bad "qmllint:"; cat /tmp/flags-qmllint.err
  fi
else
  bad "qmllint not available"
fi

echo "== menu integration =="
MENU="$HOME/.config/omarchy/extensions/omarchy-menu.jsonc"
if [[ -f $MENU ]] && grep -q '"appearance.unlock"' "$MENU" && grep -q 'unlock-menu.sh' "$MENU"; then
  ok "Görünüm > Kilit aç uses unlock-menu.sh"
else
  bad "Görünüm > Kilit aç menu override missing"
fi
if python3 - "$MENU" <<'PY'
import json, re, sys
text = open(sys.argv[1]).read()
text = re.sub(r'^\s*//.*$', '', text, flags=re.M)
json.loads(text)
PY
then
  ok "omarchy-menu.jsonc parses"
else
  bad "omarchy-menu.jsonc parse error"
fi

echo "== picker labels =="
label_bad=0
for label in "Türkiye" "Hindistan" "İtalya" "Çin" "İspanya" "Küba" "Kuzey Kore" \
             "İran" "İngiltere" "Güney Afrika" "İsviçre" "Şili"; do
  grep -qF "$label" "$PLUGIN/unlock-menu.sh" || { bad "missing exact label: $label"; label_bad=1; }
done
[[ $label_bad -eq 0 ]] && ok "Turkish labels are exact (İspanya, not İSpanya)"
if grep -qF 'selector_args=(--print-name --show-labels' "$PLUGIN/unlock-menu.sh"; then
  bad "picker shows ASCII title-cased labels"
else
  ok "picker uses baked labels (no --show-labels by default)"
fi
if python3 - "$PLUGIN" <<'PY'
import subprocess, sys, tempfile
from pathlib import Path
plugin = Path(sys.argv[1])
with tempfile.TemporaryDirectory() as tmp:
    manifest = Path(tmp) / "manifest.tsv"
    manifest.write_text("spain\tİspanya\t" + str(plugin / "themes/spain/unlock-preview.png") + "\n", encoding="utf-8")
    out = Path(tmp) / "out"
    subprocess.run([sys.executable, str(plugin / "make_selector_previews.py"), str(manifest), str(out)], check=True)
    assert (out / "spain.png").is_file()
PY
then
  ok "selector preview generator"
else
  bad "selector preview generator"
fi

echo "== registry =="
if omarchy plugin list --json 2>/dev/null | jq -e '.[] | select(.id == "flags.plymouth")' >/dev/null; then
  ok "flags.plymouth is registered"
  omarchy plugin list --json 2>/dev/null | jq '.[] | select(.id == "flags.plymouth")'
else
  bad "flags.plymouth is not registered (run: omarchy-shell shell rescanPlugins)"
fi

echo "== SUMMARY =="
if [[ $fail -eq 0 ]]; then echo "PLUGIN TESTS PASSED"; else echo "PLUGIN TESTS FAILED"; exit 1; fi
