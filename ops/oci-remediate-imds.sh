#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail; RC=${OCIGOAT_COMPARTMENT_ID:?Set lab compartment ID}
CACHE="$OCIGOAT_CACHE"
mkdir -p "$CACHE"; chmod 700 "$CACHE"; umask 077
LIST_JSON=$(mktemp "$CACHE/.oci-imds-instances.XXXXXX.json")
trap 'rm -f "$LIST_JSON"' EXIT
LIST_LOG="$CACHE/oci-imds-list.stderr.log"; LIST_RC_FILE="$CACHE/oci-imds-list.rc"
UPDATE_LOG="$CACHE/oci-imds-update.stderr.log"; UPDATE_RC_FILE="$CACHE/oci-imds-update.rc"
: > "$LIST_LOG"; : > "$UPDATE_LOG"; printf '%s\n' not-run > "$UPDATE_RC_FILE"
chmod 600 "$LIST_LOG" "$UPDATE_LOG" "$UPDATE_RC_FILE" "$LIST_JSON"

set +e
timeout 30 oci compute instance list --compartment-id "$RC" --all --output json > "$LIST_JSON" 2> "$LIST_LOG"
LIST_RC=$?
set -e
printf '%s\n' "$LIST_RC" > "$LIST_RC_FILE"; chmod 600 "$LIST_RC_FILE"
[ "$LIST_RC" -eq 0 ] || { echo "FAIL: instance inventory exited $LIST_RC; details saved privately"; exit "$LIST_RC"; }

if ! RUNNING_COUNT=$(python3 -c 'import json,sys; print(sum(i.get("lifecycle-state") == "RUNNING" for i in json.load(open(sys.argv[1])).get("data", [])))' "$LIST_JSON"); then
  echo "FAIL: could not read instance inventory; details saved privately"; exit 1
fi
[ "$RUNNING_COUNT" -eq 1 ] || { echo "FAIL: expected exactly one RUNNING instance; found $RUNNING_COUNT"; exit 1; }
IID=$(python3 -c 'import json,sys; print(next(i["id"] for i in json.load(open(sys.argv[1])).get("data", []) if i.get("lifecycle-state") == "RUNNING"))' "$LIST_JSON")

READ_LOG="$CACHE/oci-imds-read.stderr.log"; : > "$READ_LOG"; chmod 600 "$READ_LOG"
readstate(){ timeout 30 oci compute instance get --instance-id "$IID" --query 'data."instance-options"."are-legacy-imds-endpoints-disabled"' --raw-output 2>> "$READ_LOG"; }
BEFORE=$(readstate); echo "BEFORE: legacy-imds-disabled=$BEFORE"
[ -f "$CACHE/oci-imds-before.txt" ] || echo "$BEFORE" > "$CACHE/oci-imds-before.txt"; chmod 600 "$CACHE/oci-imds-before.txt"
[ "$BEFORE" = "true" ] && { echo "already remediated"; exit 0; }
set +e
timeout 60 oci compute instance update --instance-id "$IID" --force --instance-options '{"areLegacyImdsEndpointsDisabled": true}' >/dev/null 2> "$UPDATE_LOG"
UPDATE_RC=$?
set -e
printf '%s\n' "$UPDATE_RC" > "$UPDATE_RC_FILE"; chmod 600 "$UPDATE_RC_FILE" "$UPDATE_LOG"
[ "$UPDATE_RC" -eq 0 ] || { echo "FAIL: OCI update exited $UPDATE_RC; details saved privately"; exit "$UPDATE_RC"; }
sleep 15
AFTER=$(readstate); echo "AFTER : legacy-imds-disabled=$AFTER"
[ "$AFTER" = "true" ] || { echo "FAIL: AFTER still $AFTER (update may take up to a minute — rerun to re-check)"; exit 1; }
