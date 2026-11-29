#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
[ "${OCIGOAT_ALLOW_TENANCY_POLICY:-no}" = "yes" ] || { echo "This changes account-wide settings. Use a dedicated lab account and set OCIGOAT_ALLOW_TENANCY_POLICY=yes deliberately." >&2; exit 2; }; P=${AWS_PROFILE:?Set isolated AWS profile}
A=$(aws sts get-caller-identity --profile $P --query Account --output text); [ "$A" = "${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account}" ] || { echo "GATE FAIL"; exit 1; }
mkdir -p $OCIGOAT_CACHE; F=$OCIGOAT_CACHE/aws-pw-before.json
if OUT=$(aws iam get-account-password-policy --profile $P --output json 2>&1); then
  echo "$OUT" | python3 -c "import json,sys; json.dump(json.load(sys.stdin)['PasswordPolicy'], open('$F','w'), indent=1)"
  echo "BEFORE: policy exists — $(python3 -c "import json; print('min length', json.load(open('$F')).get('MinimumPasswordLength'))")"
else
  echo '{"absent": true}' > "$F"
  echo "BEFORE: NO policy existed (NoSuchEntity) — will apply fresh"
fi
chmod 600 "$F"
CUR=$(aws iam get-account-password-policy --profile $P --query 'PasswordPolicy.MinimumPasswordLength' --output text 2>/dev/null || echo none)
[ "$CUR" = "14" ] && { echo "already remediated (min length 14)"; exit 0; }
aws iam update-account-password-policy --profile $P --minimum-password-length 14 --require-uppercase-characters --require-lowercase-characters --require-numbers --require-symbols --password-reuse-prevention 24 --max-password-age 90 >/dev/null
AFTER=$(aws iam get-account-password-policy --profile $P --query 'PasswordPolicy.MinimumPasswordLength' --output text)
echo "AFTER : min length $AFTER"
[ "$AFTER" = "14" ] || { echo "FAIL: AFTER does not read 14"; exit 1; }
