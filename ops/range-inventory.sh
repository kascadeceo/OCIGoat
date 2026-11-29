#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -uo pipefail
PROFILE="${AWS_PROFILE:?Set isolated AWS profile}"; REGION="us-east-1"
ACCT=$(aws sts get-caller-identity --profile $PROFILE --query Account --output text 2>/dev/null)
[ "$ACCT" = "${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account}" ] || { echo "GATE FAIL: ****${ACCT:-none}"; exit 1; }
echo "== AWS (sandbox ****6805) =="
echo "tf state managed: $(cd ~/Documents/vibecodes/AWSGoat/modules/module-1 2>/dev/null && terraform state list 2>/dev/null | grep -vc '^data\.')"
echo "ec2 running: $(aws ec2 describe-instances --profile $PROFILE --region $REGION --filters Name=instance-state-name,Values=running --query 'length(Reservations[].Instances[])' --output text)"
echo "range buckets (masked):"; aws s3api list-buckets --profile $PROFILE --query 'Buckets[].Name' --output text 2>/dev/null | tr '\t' '\n' | grep ${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account} | sed -E 's/^([a-z-]+)[a-z0-9-]*/\1…/' 
echo "cloudtrail trails: $(aws cloudtrail list-trails --profile $PROFILE --region $REGION --query 'length(trails)' --output text)"
echo "== OCI (ocigoat_range-compartment) =="
RC=${OCIGOAT_COMPARTMENT_ID:?Set lab compartment ID}
timeout 30 oci os bucket list --compartment-id $RC --profile ${OCI_CLI_PROFILE:-DEFAULT} 2>/dev/null | python3 -c "import json,sys; [print(' bucket:', b['name']) for b in json.load(sys.stdin)['data']]"
timeout 30 oci compute instance list --compartment-id $RC --profile ${OCI_CLI_PROFILE:-DEFAULT} 2>/dev/null | python3 -c "import json,sys; [print(' instance:', i['display-name'], i['lifecycle-state']) for i in json.load(sys.stdin)['data']]"
