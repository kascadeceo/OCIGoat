#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/_scope.sh"
set -euo pipefail
PROFILE="${AWS_PROFILE:?Set isolated AWS profile}"; REGION="us-east-1"; SG="${OCIGOAT_AWS_SECURITY_GROUP_ID:?Set lab security group}"
ACCT=$(aws sts get-caller-identity --profile $PROFILE --query Account --output text)
[ "$ACCT" = "${OCIGOAT_AWS_ACCOUNT_ID:?Set expected isolated AWS account}" ] || { echo "GATE FAIL: account ****${ACCT: -4} — abort"; exit 1; }
MYIP=$(curl -s --max-time 10 https://checkip.amazonaws.com); [ -n "$MYIP" ] || { echo "no IP"; exit 1; }
echo "BEFORE:"; aws ec2 describe-security-group-rules --profile $PROFILE --region $REGION --filter Name="group-id",Values=$SG --output json 2>/dev/null | python3 -c "import json,sys; [print(' ', r.get('CidrIpv4','?'), 'port', r['IpProtocol']+'/'+str(r.get('FromPort'))) for r in json.load(sys.stdin)['SecurityGroupRules'] if not r['IsEgress']]"
for cidr in $(aws ec2 describe-security-groups --profile $PROFILE --region $REGION --group-ids $SG --output json | python3 -c "import json,sys; g=json.load(sys.stdin)['SecurityGroups'][0]; print(' '.join(c['CidrIp'] for p in g['IpPermissions'] if p.get('FromPort')==22 for c in p.get('IpRanges',[])))"); do
  aws ec2 revoke-security-group-ingress --profile $PROFILE --region $REGION --group-id $SG --protocol tcp --port 22 --cidr "$cidr" >/dev/null && echo "removed $cidr"
done
aws ec2 authorize-security-group-ingress --profile $PROFILE --region $REGION --group-id $SG --protocol tcp --port 22 --cidr "${MYIP}/32" >/dev/null && echo "added ${MYIP}/32"
echo "AFTER:"; aws ec2 describe-security-groups --profile $PROFILE --region $REGION --group-ids $SG --output json | python3 -c "import json,sys; g=json.load(sys.stdin)['SecurityGroups'][0]; print(' ', [(p['FromPort'],c['CidrIp']) for p in g['IpPermissions'] for c in p.get('IpRanges',[])])"
