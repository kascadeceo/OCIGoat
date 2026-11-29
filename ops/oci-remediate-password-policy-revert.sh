#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
[ "${OCIGOAT_ALLOW_TENANCY_POLICY:-no}" = "yes" ] || { echo "This changes account-wide settings. Use a dedicated lab account and set OCIGOAT_ALLOW_TENANCY_POLICY=yes deliberately." >&2; exit 2; }; F=$OCIGOAT_CACHE/oci-authpolicy-before.json
[ -f "$F" ] || { echo "ERROR: no before-file"; exit 1; }
P=$(python3 -c "
import json
p=json.load(open('$F'))['data']['password-policy']
def g(k,d=None): return p.get(k,d)
m={'minimumPasswordLength':'minimum-password-length','isSpecialCharactersRequired':'is-special-characters-required','isNumericCharactersRequired':'is-numeric-characters-required','isLowercaseCharactersRequired':'is-lowercase-characters-required','isUppercaseCharactersRequired':'is-uppercase-characters-required','isUsernameContainmentAllowed':'is-username-containment-allowed'}
print(json.dumps({k:p[v] for k,v in m.items() if v in p}))
")
timeout 30 oci iam authentication-policy update --compartment-id ${OCIGOAT_TENANCY_ID:?Set lab tenancy ID} --password-policy "$P" --force >/dev/null
AFTER=$(timeout 30 oci iam authentication-policy get --compartment-id ${OCIGOAT_TENANCY_ID:?Set lab tenancy ID} --query 'data."password-policy"."minimum-password-length"' --raw-output 2>/dev/null)
EXP=$(python3 -c "import json; print(json.load(open('$F'))['data']['password-policy']['minimum-password-length'])")
echo "AFTER : minimum_password_length=$AFTER (expected $EXP)"
[ "$AFTER" = "$EXP" ] || { echo "FAIL: AFTER != saved"; exit 1; }
