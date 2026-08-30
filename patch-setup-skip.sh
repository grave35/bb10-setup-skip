#!/usr/bin/env bash
# BB10 / Dev Alpha setup-wizard skip patch.
# Flips the firstlaunch triggers in the OS .ufs (QNX6) image:
#   deactivate_mode::1 <-> ::0   and   autorun::1 <-> ::0
# Same-length byte edit (0x31<->0x30), safe: no offset shift, no FS corruption.
# Both duplicate copies are handled automatically.
#
# Usage:
#   ./patch-setup-skip.sh          <path-to-*.3.ufs>     # apply  (::1 -> ::0)
#   ./patch-setup-skip.sh --revert <path-to-*.3.ufs>     # revert (::0 -> ::1)
set -euo pipefail

FROM=1; TO=0; MODE="apply"
if [[ "${1:-}" == "--revert" ]]; then FROM=0; TO=1; MODE="revert"; shift; fi
UFS="${1:-}"
[[ -f "$UFS" ]] || { echo "usage: $0 [--revert] <path-to-.3.ufs>"; exit 1; }

patch_key() {
  local key="$1" changed=0
  # find every "<key>::<FROM>" and flip its digit to <TO>
  while IFS= read -r line; do
    [[ -z "$line" ]] && continue
    local start="${line%%:*}"                 # byte offset of match start
    local digit=$(( start + ${#key} + 2 ))    # skip "key" + "::"
    printf '%s' "$TO" | dd of="$UFS" bs=1 seek="$digit" count=1 conv=notrunc status=none
    changed=$((changed+1))
  done < <(LC_ALL=C grep -aboE "${key}::${FROM}" "$UFS" || true)
  echo "  $key: $changed occurrence(s) -> ::$TO"
}

echo "[$MODE] $UFS"
patch_key "deactivate_mode"
patch_key "autorun"

echo "verify:"
LC_ALL=C grep -aboE "deactivate_mode::[0-9]|autorun::[0-9]" "$UFS" | sed 's/^/  /'
left=$(LC_ALL=C grep -acoE "deactivate_mode::${FROM}|autorun::${FROM}" "$UFS" || true)
echo "  remaining ::$FROM = $left"
[[ "$left" -eq 0 ]] && echo "OK" || echo "WARN: some entries unchanged"
