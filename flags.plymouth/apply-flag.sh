#!/bin/bash
# Apply one bundled waving-flag Plymouth theme. Called by the bar plugin in a
# visible terminal so sudo can prompt normally.
set -euo pipefail

fail() {
  echo "flags.plymouth: $*" >&2
  exit 1
}

if (( EUID != 0 )); then
  fail "run with sudo: sudo bash $0 <country>"
fi

country="${1:-}"
[[ $country =~ ^[a-z]+$ ]] || fail "invalid flag id '$country'"

HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
installer="$HERE/themes/$country/install.sh"
[[ -f $installer ]] || fail "unknown flag '$country'"

exec bash "$installer"
