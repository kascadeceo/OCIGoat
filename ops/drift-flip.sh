#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
RC="${OCIGOAT_COMPARTMENT_ID:?Set lab compartment ID}"
BUCKET="${OCIGOAT_BUCKET:?Set lab bucket name}"
TARGET="ObjectRead"
BEFORE=$(oci os bucket get --bucket-name "$BUCKET" --query 'data."public-access-type"' --raw-output)
if [ "$BEFORE" = "$TARGET" ]; then
  echo "IDEMPOTENT NO-OP: already $TARGET"
else
  oci os bucket update --bucket-name "$BUCKET" --public-access-type "$TARGET" >/dev/null
fi
AFTER=$(oci os bucket get --bucket-name "$BUCKET" --query 'data."public-access-type"' --raw-output)
echo "FLIPPED  : public-access $BEFORE -> $AFTER"
echo "TOUCHED  : compartment $RC"
echo "TOUCHED  : bucket $BUCKET (OCI buckets carry no OCID; name+namespace is the identifier)"
[ "$AFTER" = "$TARGET" ] && echo "STATE    : drifted (expect NEW_FAILURE on rescan)"
