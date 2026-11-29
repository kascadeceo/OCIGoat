#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
REQUIRED_ACCOUNT="${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account}"
BUCKET="do-not-delete-awsgoat-state-files-${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account}"
ACCT=$(aws sts --profile ${AWS_PROFILE:?Set isolated AWS profile} get-caller-identity --query Account --output text)
[ "$ACCT" = "$REQUIRED_ACCOUNT" ] || { echo "GATE FAIL: account $ACCT != $REQUIRED_ACCOUNT — abort"; exit 1; }
ARN="arn:aws:s3:::$BUCKET"
if aws s3api --profile ${AWS_PROFILE:?Set isolated AWS profile} get-public-access-block --bucket "$BUCKET" >/dev/null 2>&1; then
  aws s3api --profile ${AWS_PROFILE:?Set isolated AWS profile} delete-public-access-block --bucket "$BUCKET"
  echo "FLIPPED  : public-access block REMOVED"
else
  echo "IDEMPOTENT NO-OP: block already absent"
fi
aws s3api --profile ${AWS_PROFILE:?Set isolated AWS profile} get-public-access-block --bucket "$BUCKET" >/dev/null 2>&1 && { echo "UNEXPECTED: block still present"; exit 1; }
echo "TOUCHED  : $ARN"
echo "STATE    : drifted (expect NEW_FAILURE on rescan)"
