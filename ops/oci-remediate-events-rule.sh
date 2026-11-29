#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
RC="${OCIGOAT_COMPARTMENT_ID:?Set lab compartment ID}"
RULE="ocigoat_range_cloudguard_events"; TOPIC="ocigoat_range_cloudguard_topic"

_ocilist() { local out; out=$(eval "$1" 2>/dev/null); [ -n "$out" ] && printf '%s' "$out" || printf '{"data": []}'; }
mkdir -p $OCIGOAT_CACHE
echo "BEFORE: rules matching pattern: $(_ocilist "timeout 30 oci events rule list --compartment-id $RC --display-name '$RULE' --all" | python3 -c 'import json,sys; print(len(json.load(sys.stdin)["data"]))')"
if _ocilist "timeout 30 oci events rule list --compartment-id $RC --display-name '$RULE' --all" | grep -q '"id"'; then
  echo "rule exists (idempotent no-op)"
else
  TID=$(_ocilist "timeout 30 oci ons topic list --compartment-id $RC" | python3 -c "import json,sys; ts=[t for t in json.load(sys.stdin)['data'] if t['name']=='$TOPIC']; print(ts[0]['topic-id'] if ts else '')")
  if [ -z "$TID" ]; then
    timeout 30 oci ons topic create --name "$TOPIC" --compartment-id $RC >/tmp/ons-create.json 2>/dev/null
    TID=$(python3 -c "import json; print(json.load(open('/tmp/ons-create.json'))['data']['topic-id'])" 2>/dev/null) || TID=""
    [ -n "$TID" ] && echo "topic created" || { echo "FAIL: topic create error:"; cat /tmp/ons-create.json 2>/dev/null | grep -m2 '"code"\|"message"'; exit 1; }
  else
    echo "topic exists — reusing"
  fi
  echo "$TID" > $OCIGOAT_CACHE/oci-events-topic-id.txt; chmod 600 $OCIGOAT_CACHE/oci-events-topic-id.txt
  printf '{"actions":[{"actionType":"ONS","topicId":"%s","isEnabled":true}]}' "$TID" > /tmp/cg-actions.json
  timeout 30 oci events rule create --display-name "$RULE" --compartment-id $RC --is-enabled true \
    --condition '{"eventType": ["com.oraclecloud.cloudguard.problemdetected","com.oraclecloud.cloudguard.problemdismissed","com.oraclecloud.cloudguard.problemremediated"]}' \
    --actions file:///tmp/cg-actions.json >/dev/null 2>&1 || true
  RID=$(timeout 30 oci events rule list --compartment-id $RC --display-name "$RULE" --all 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin)["data"]; print(d[0]["id"] if d else "")')
  [ -n "$RID" ] && echo "rule created (id cached, …${RID: -8})" || { echo "FAIL: rule not present after create"; exit 1; }
  echo "$RID" > $OCIGOAT_CACHE/oci-events-rule-id.txt; chmod 600 $OCIGOAT_CACHE/oci-events-rule-id.txt
fi
echo "AFTER : rules matching: $(timeout 30 oci events rule list --compartment-id $RC --display-name "$RULE" --all 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin)["data"]; print(len(d)); [print("  state:", r["lifecycle-state"]) for r in d]')"
N=$(timeout 30 oci events rule list --compartment-id $RC --display-name "$RULE" --all 2>/dev/null | python3 -c 'import json,sys; print(len(json.load(sys.stdin)["data"]))')
[ "$N" -ge 1 ] || { echo "FAIL: rule not present after create"; exit 1; }
