#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
REQUIRED_ACCOUNT="${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account}"
BUCKET="do-not-delete-awsgoat-state-files-${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account}"
ACCT=$(aws sts --profile ${AWS_PROFILE:?Set isolated AWS profile} get-caller-identity --query Account --output text)
[ "$ACCT" = "$REQUIRED_ACCOUNT" ] || { echo "GATE FAIL: account $ACCT != $REQUIRED_ACCOUNT — abort"; exit 1; }
ARN="arn:aws:s3:::$BUCKET"
CUR=$(aws s3api --profile ${AWS_PROFILE:?Set isolated AWS profile} get-public-access-block --bucket "$BUCKET" --query 'PublicAccessBlockConfiguration' --output json 2>/dev/null | python3 -c "import json,sys; d=json.load(sys.stdin); print('ALL-ON' if all(d.values()) else 'not-baseline')" 2>/dev/null || echo "absent")
if [ "$CUR" = "ALL-ON" ]; then
  echo "IDEMPOTENT NO-OP: already ALL-ON"
else
  aws s3api --profile ${AWS_PROFILE:?Set isolated AWS profile} put-public-access-block --bucket "$BUCKET" --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"
  echo "REVERTED : public-access block restored (all four flags True)"
fi
aws s3api --profile ${AWS_PROFILE:?Set isolated AWS profile} get-public-access-block --bucket "$BUCKET" --query 'PublicAccessBlockConfiguration' --output json | python3 -c "import json,sys; d=json.load(sys.stdin); assert all(d.values()), 'not baseline'; print('STATE    : baseline restored')"
echo "TOUCHED  : $ARN"
