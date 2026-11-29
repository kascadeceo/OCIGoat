#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
RC="${OCIGOAT_COMPARTMENT_ID:?Set lab compartment ID}"
RULE="ocigoat_range_cloudguard_events"; TOPIC="ocigoat_range_cloudguard_topic"
RID=$(cat $OCIGOAT_CACHE/oci-events-rule-id.txt 2>/dev/null)
TID=$(cat $OCIGOAT_CACHE/oci-events-topic-id.txt 2>/dev/null)
[ -n "$RID" ] && timeout 30 oci events rule delete --rule-id "$RID" --force 2>/dev/null && echo "rule deleted" || echo "no cached rule id — checking by name"
for r in $(timeout 30 oci events rule list --compartment-id $RC --display-name "$RULE" --all 2>/dev/null | python3 -c 'import json,sys; [print(x["id"]) for x in json.load(sys.stdin)["data"]]' 2>/dev/null); do timeout 30 oci events rule delete --rule-id "$r" --force 2>/dev/null && echo "rule $r deleted"; done
[ -n "$TID" ] && timeout 30 oci ons topic delete --topic-id "$TID" --force 2>/dev/null && echo "topic deleted" || true
for t in $(timeout 30 oci ons topic list --compartment-id $RC 2>/dev/null | python3 -c "import json,sys; [print(x['topic-id']) for x in json.load(sys.stdin)['data'] if x['name']=='$TOPIC']" 2>/dev/null); do timeout 30 oci ons topic delete --topic-id "$t" --force 2>/dev/null && echo "topic $t deleted"; done
N_R=$(timeout 30 oci events rule list --compartment-id $RC --all 2>/dev/null | python3 -c 'import json,sys; print(sum(1 for r in json.load(sys.stdin)["data"] if r["lifecycle-state"]=="ACTIVE" and r["display-name"]=="ocigoat_range_cloudguard_events"))' 2>/dev/null || echo 0)
N_T=$(timeout 30 oci ons topic list --compartment-id $RC 2>/dev/null | python3 -c "import json,sys; print(sum(1 for x in json.load(sys.stdin)['data'] if x['name']=='$TOPIC' and x['lifecycle-state'] not in ('DELETING','DELETED')))" 2>/dev/null || echo 0)
echo "AFTER : ACTIVE rules=$N_R live topics=$N_T"
[ "$N_R" = "0" ] && [ "$N_T" = "0" ] || { echo "FAIL: residue remains (soft-deleted states may lag; rerun to confirm)"; exit 1; }
