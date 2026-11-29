#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
[ "${OCIGOAT_ALLOW_TENANCY_POLICY:-no}" = "yes" ] || { echo "This changes account-wide settings. Use a dedicated lab account and set OCIGOAT_ALLOW_TENANCY_POLICY=yes deliberately." >&2; exit 2; }; P=${AWS_PROFILE:?Set isolated AWS profile}; F=$OCIGOAT_CACHE/aws-pw-before.json
A=$(aws sts get-caller-identity --profile $P --query Account --output text); [ "$A" = "${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account}" ] || { echo "GATE FAIL"; exit 1; }
[ -f "$F" ] || { echo "ERROR: no before-file at $F — refusing (nothing recorded to revert to)"; exit 1; }
chmod 600 "$F"
if python3 -c "import json,sys; sys.exit(0 if json.load(open('$F')).get('absent') else 1)"; then
  aws iam delete-account-password-policy --profile $P
  if aws iam get-account-password-policy --profile $P >/dev/null 2>&1; then echo "FAIL: policy still present after delete"; exit 1; fi
  echo "REVERTED: policy deleted (none existed before) — confirmed NoSuchEntity"
else
  ARGS=$(python3 -c "
import json
d=json.load(open('$F'))
def flag(k, t, f): return (t if d[k] else f)
parts=[]
if 'MinimumPasswordLength' in d: parts.append('--minimum-password-length %d' % d['MinimumPasswordLength'])
if 'PasswordReusePrevention' in d: parts.append('--password-reuse-prevention %d' % d['PasswordReusePrevention'])
if 'MaxPasswordAge' in d: parts.append('--max-password-age %d' % d['MaxPasswordAge'])
if 'MinimumPasswordAge' in d: parts.append('--minimum-password-age %d' % d['MinimumPasswordAge'])
for k,t,f in [('RequireUppercaseCharacters','--require-uppercase-characters','--no-require-uppercase-characters'),('RequireLowercaseCharacters','--require-lowercase-characters','--no-require-lowercase-characters'),('RequireNumbers','--require-numbers','--no-require-numbers'),('RequireSymbols','--require-symbols','--no-require-symbols'),('HardExpiry','--hard-expiry','--no-hard-expiry'),('AllowUsersToChangePassword','--allow-users-to-change-password','--no-allow-users-to-change-password')]:
    if k in d: parts.append(flag(k,t,f))
print(' '.join(parts))
")
  aws iam update-account-password-policy --profile $P $ARGS >/dev/null
  AFTER=$(aws iam get-account-password-policy --profile $P --query 'PasswordPolicy.MinimumPasswordLength' --output text)
  EXP=$(python3 -c "import json; print(json.load(open('$F')).get('MinimumPasswordLength'))")
  echo "AFTER : min length $AFTER (expected $EXP)"
  [ "$AFTER" = "$EXP" ] || { echo "FAIL: AFTER != saved BEFORE"; exit 1; }
fi
