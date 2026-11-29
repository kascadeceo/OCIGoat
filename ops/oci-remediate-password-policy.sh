#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
[ "${OCIGOAT_ALLOW_TENANCY_POLICY:-no}" = "yes" ] || { echo "This changes account-wide settings. Use a dedicated lab account and set OCIGOAT_ALLOW_TENANCY_POLICY=yes deliberately." >&2; exit 2; }
T=${OCIGOAT_TENANCY_ID:?Set lab tenancy ID}
mkdir -p $OCIGOAT_CACHE; F=$OCIGOAT_CACHE/oci-authpolicy-before.json
[ -f "$F" ] || timeout 30 oci iam authentication-policy get --compartment-id "$T" --output json > "$F" 2>/dev/null || { echo "ERROR: get failed"; exit 1; }
chmod 600 "$F"
CUR=$(python3 -c "import json; print(json.load(open('$F'))['data']['password-policy']['minimum-password-length'])")
echo "BEFORE: minimum_password_length=$CUR"
[ "$CUR" -ge 14 ] && { echo "already >=14 (idempotent)"; exit 0; }
timeout 30 oci iam authentication-policy update --compartment-id "$T" --password-policy '{"minimumPasswordLength": 14,"isSpecialCharactersRequired":true,"isNumericCharactersRequired":true,"isLowercaseCharactersRequired":true,"isUppercaseCharactersRequired":true}' --force >/dev/null
AFTER=$(timeout 30 oci iam authentication-policy get --compartment-id "$T" --query 'data."password-policy"."minimum-password-length"' --raw-output 2>/dev/null)
echo "AFTER : minimum_password_length=$AFTER"
[ "$AFTER" = "14" ] || { echo "FAIL: AFTER != 14"; exit 1; }
