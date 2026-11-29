#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -uo pipefail
FAIL=0
ok(){ echo "PASS: $1"; }; bad(){ echo "FAIL: $1"; FAIL=1; }

AWS_PROFILE="${AWS_PROFILE:-${AWS_PROFILE:?Set isolated AWS profile}}"
AWS_REGION="${AWS_REGION:-us-east-1}"
AWS_BUCKET="do-not-delete-awsgoat-state-files-${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account}"
OCI_BUCKET="ocigoat_range-do-not-delete-state-files"
SANDBOX="${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account}"

ACCT=$(aws sts --profile "$AWS_PROFILE" get-caller-identity --query Account --output text 2>/dev/null)
if [ -z "${ACCT:-}" ] || [ "$ACCT" = "None" ]; then
  bad "AWS unreachable (network or credentials) — resolve before flipping"
elif [ "$ACCT" != "$SANDBOX" ]; then
  bad "WRONG ACCOUNT: ****${ACCT: -4} is not the sandbox — hard stop"
else
  ok "AWS identity is sandbox (****${ACCT: -4})"
fi

aws s3api --profile "$AWS_PROFILE" get-public-access-block --bucket "$AWS_BUCKET" --region "$AWS_REGION" \
  --query 'PublicAccessBlockConfiguration' --output json 2>/dev/null \
  | python3 -c "import json,sys; d=json.load(sys.stdin); raise SystemExit(0 if all(d.values()) else 1)" \
  && ok "AWS bucket at baseline (public-access block ALL-ON)" || bad "AWS bucket DRIFTED (block not ALL-ON) — run aws-drift-revert.sh"

T=$(oci os bucket get --bucket-name "$OCI_BUCKET" 2>/dev/null | python3 -c "import json,sys; print(json.load(sys.stdin)['data']['public-access-type'])") \
  && [ "$T" = "NoPublicAccess" ] && ok "OCI bucket at baseline (NoPublicAccess)" \
  || bad "OCI bucket DRIFTED ($T) — run drift-revert.sh"


APP_URL=$(cd ~/Documents/vibecodes/AWSGoat/modules/module-1 2>/dev/null && terraform output -raw app_url 2>/dev/null || echo "")
if curl -s -o /dev/null --max-time 10 "$APP_URL"; then
  ok "range app answers from this IP"
else
  bad "range app unreachable from this IP"
  echo "  -> running range-allow-my-ip.sh"
  "$(dirname "$0")/range-allow-my-ip.sh" || bad "relock failed"
fi

[ "$FAIL" = 0 ] && echo "PREFLIGHT GREEN — safe to flip" || echo "PREFLIGHT RED — revert before flipping"
exit $FAIL
