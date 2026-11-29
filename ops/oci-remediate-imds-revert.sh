#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail; RC=${OCIGOAT_COMPARTMENT_ID:?Set lab compartment ID}
CACHE="$OCIGOAT_CACHE"
mkdir -p "$CACHE"; chmod 700 "$CACHE"; umask 077
F="$CACHE/oci-imds-before.txt"; [ -f "$F" ] || { echo "ERROR: no before-file"; exit 1; }
V=$(cat "$F")
{ [ "$V" = "true" ] || [ "$V" = "false" ]; } || { echo "FAIL: saved IMDS state is not a boolean"; exit 1; }

LIST_JSON=$(mktemp "$CACHE/.oci-imds-revert-instances.XXXXXX.json")
trap 'rm -f "$LIST_JSON"' EXIT
LIST_LOG="$CACHE/oci-imds-revert-list.stderr.log"; LIST_RC_FILE="$CACHE/oci-imds-revert-list.rc"
UPDATE_LOG="$CACHE/oci-imds-revert-update.stderr.log"; UPDATE_RC_FILE="$CACHE/oci-imds-revert-update.rc"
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

READ_LOG="$CACHE/oci-imds-revert-read.stderr.log"; : > "$READ_LOG"; chmod 600 "$READ_LOG"
CUR=$(timeout 30 oci compute instance get --instance-id "$IID" --query 'data."instance-options"."are-legacy-imds-endpoints-disabled"' --raw-output 2>> "$READ_LOG")
[ "$CUR" = "$V" ] && { echo "already at saved state ($V)"; exit 0; }
set +e
timeout 60 oci compute instance update --instance-id "$IID" --force --instance-options "{\"areLegacyImdsEndpointsDisabled\": $V}" >/dev/null 2> "$UPDATE_LOG"
UPDATE_RC=$?
set -e
printf '%s\n' "$UPDATE_RC" > "$UPDATE_RC_FILE"; chmod 600 "$UPDATE_RC_FILE" "$UPDATE_LOG"
[ "$UPDATE_RC" -eq 0 ] || { echo "FAIL: OCI update exited $UPDATE_RC; details saved privately"; exit "$UPDATE_RC"; }
sleep 15
AFTER=$(timeout 30 oci compute instance get --instance-id "$IID" --query 'data."instance-options"."are-legacy-imds-endpoints-disabled"' --raw-output 2>> "$READ_LOG")
echo "AFTER : legacy-imds-disabled=$AFTER (restored $V)"
[ "$AFTER" = "$V" ] || { echo "FAIL: AFTER != saved state"; exit 1; }
