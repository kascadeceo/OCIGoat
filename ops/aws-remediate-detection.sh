#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
[ "${OCIGOAT_ALLOW_TENANCY_POLICY:-no}" = "yes" ] || { echo "This changes account-wide settings. Use a dedicated lab account and set OCIGOAT_ALLOW_TENANCY_POLICY=yes deliberately." >&2; exit 2; }; P=${AWS_PROFILE:?Set isolated AWS profile}; R=us-east-1
A=$(aws sts get-caller-identity --profile $P --query Account --output text); [ "$A" = "${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account}" ] || { echo "GATE FAIL ****${A: -4}"; exit 1; }
echo "BEFORE: guardduty detectors: $(aws guardduty list-detectors --profile $P --region $R --query 'length(DetectorIds)' --output text 2>/dev/null || echo 0)"
aws securityhub describe-hub --profile $P --region $R >/dev/null 2>&1 && echo "BEFORE: securityhub ENABLED" || echo "BEFORE: securityhub disabled"
DID=$(aws guardduty list-detectors --profile $P --region $R --query 'DetectorIds[0]' --output text 2>/dev/null)
[ "$DID" = "None" ] || [ -z "$DID" ] && { aws guardduty create-detector --profile $P --region $R --enable --output text >/dev/null && echo "guardduty: detector created+enabled"; } || echo "guardduty: already enabled (idempotent)"
aws securityhub describe-hub --profile $P --region $R >/dev/null 2>&1 || aws securityhub enable-security-hub --profile $P --region $R >/dev/null
echo "AFTER : guardduty detectors: $(aws guardduty list-detectors --profile $P --region $R --query 'length(DetectorIds)' --output text)"
aws securityhub describe-hub --profile $P --region $R >/dev/null 2>&1 && echo "AFTER : securityhub ENABLED"

D_N=$(aws guardduty list-detectors --profile $P --region $R --query 'length(DetectorIds)' --output text)
H_OK=$(aws securityhub describe-hub --profile $P --region $R >/dev/null 2>&1 && echo 1 || echo 0)
[ "$D_N" -ge 1 ] && [ "$H_OK" = "1" ] || { echo "FAIL: AFTER state not reached (detectors=$D_N hub=$H_OK)"; exit 1; }
