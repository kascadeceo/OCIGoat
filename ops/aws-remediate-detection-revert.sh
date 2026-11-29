#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
[ "${OCIGOAT_ALLOW_TENANCY_POLICY:-no}" = "yes" ] || { echo "This changes account-wide settings. Use a dedicated lab account and set OCIGOAT_ALLOW_TENANCY_POLICY=yes deliberately." >&2; exit 2; }; P=${AWS_PROFILE:?Set isolated AWS profile}; R=us-east-1
A=$(aws sts get-caller-identity --profile $P --query Account --output text); [ "$A" = "${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account}" ] || { echo "GATE FAIL"; exit 1; }
for D in $(aws guardduty list-detectors --profile $P --region $R --query 'DetectorIds' --output text); do aws guardduty delete-detector --profile $P --region $R --detector-id $D >/dev/null && echo "guardduty detector $D deleted"; done
aws securityhub describe-hub --profile $P --region $R >/dev/null 2>&1 && { aws securityhub disable-security-hub --profile $P --region $R >/dev/null && echo "securityhub disabled"; } || echo "securityhub already disabled (idempotent)"
echo "AFTER : detectors=$(aws guardduty list-detectors --profile $P --region $R --query 'length(DetectorIds)' --output text); hub=$(aws securityhub describe-hub --profile $P --region $R >/dev/null 2>&1 && echo ENABLED || echo disabled)"
D_N=$(aws guardduty list-detectors --profile $P --region $R --query 'length(DetectorIds)' --output text)
H_OK=$(aws securityhub describe-hub --profile $P --region $R >/dev/null 2>&1 && echo 1 || echo 0)
[ "$D_N" = "0" ] && [ "$H_OK" = "0" ] || { echo "FAIL: AFTER state not reached (detectors=$D_N hub=$H_OK)"; exit 1; }
