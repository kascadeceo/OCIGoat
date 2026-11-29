#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
CHECK_ONLY=0; [ "${1:-}" = "--check" ] && CHECK_ONLY=1
T=${OCIGOAT_TENANCY_ID:?Set lab tenancy ID}
RC=${OCIGOAT_COMPARTMENT_ID:?Set lab compartment ID}
read -r -d '' STATEMENTS <<'JSON' || true
["Allow group ocigoat-readonly to read all-resources in compartment id RC_PLACEHOLDER",
 "Allow group ocigoat-readonly to inspect all-resources in compartment id RC_PLACEHOLDER",
 "Allow group ocigoat-readonly to read audit-events in compartment id RC_PLACEHOLDER",
 "Allow group ocigoat-readonly to read log-groups in compartment id RC_PLACEHOLDER",
 "Allow group ocigoat-readonly to read logs in compartment id RC_PLACEHOLDER",
 "Allow group ocigoat-readonly to read log-content in compartment id RC_PLACEHOLDER",
 "Allow group ocigoat-readonly to read objectstorage-namespaces in tenancy",
 "Allow group ocigoat-readonly to inspect compartments in tenancy",
 "Allow group ocigoat-readonly to read authentication-policies in tenancy"]
JSON
S="${STATEMENTS//RC_PLACEHOLDER/$RC}"
PID=$(oci iam policy list --compartment-id "$T" --all 2>/dev/null | python3 -c "import json,sys; ps=[p for p in json.load(sys.stdin)['data'] if p['name']=='ocigoat-readonly-scan']; print(ps[0]['id'] if ps else '')")
[ -n "$PID" ] || { echo "no existing policy"; [ "$CHECK_ONLY" = "1" ] && exit 1; }
if [ -n "$PID" ]; then
  if WANT_JSON="$S" POLICY_ID="$PID" python3 -c "
import json, os, subprocess, sys
out = subprocess.run(['oci','iam','policy','get','--policy-id',os.environ['POLICY_ID']], capture_output=True, text=True).stdout
cur = json.loads(out)['data']['statements']
want = json.loads(os.environ['WANT_JSON'])
sys.exit(0 if sorted(cur)==sorted(want) else 1)
"; then
    echo "MATCH: policy already at source of truth (9 statements)"; exit 0
  fi
  if [ "$CHECK_ONLY" = "1" ]; then echo "DIFF: policy differs from source of truth"; exit 1; fi
  oci iam policy delete --policy-id "$PID" --force && echo "recreating (update API unreliable for this policy)"
fi
[ "$CHECK_ONLY" = "1" ] && { echo "DIFF: policy absent"; exit 1; }
oci iam policy create --compartment-id "$T" --name ocigoat-readonly-scan \
  --description "Read-only scanning permissions for the lab — inspect/read verbs only, scoped to ocigoat compartment + tenancy reads" \
  --statements "$S" >/dev/null && echo "policy applied: 9 statements (incl. read authentication-policies in tenancy)"
