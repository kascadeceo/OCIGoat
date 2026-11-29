#!/usr/bin/env bash
# Sourced by operator helpers; no cloud changes occur here.
: "${OCIGOAT_LAB_NAME:?Set a unique alphanumeric lab name for private before-state}"
[[ "$OCIGOAT_LAB_NAME" =~ ^[A-Za-z0-9_-]+$ ]] || { echo 'Invalid lab name' >&2; exit 2; }
export OCIGOAT_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/ocigoat/$OCIGOAT_LAB_NAME"
mkdir -p "$OCIGOAT_CACHE"
chmod 700 "$OCIGOAT_CACHE"
umask 077
python3 - "$OCIGOAT_CACHE/scope.json" <<'PY'
import json,os,sys
from pathlib import Path
p=Path(sys.argv[1]);keys=['OCIGOAT_TENANCY_ID','OCIGOAT_COMPARTMENT_ID','OCIGOAT_AWS_ACCOUNT_ID','OCI_CLI_PROFILE','OCI_CLI_REGION','AWS_PROFILE']
scope={k:os.environ.get(k,'') for k in keys}
if p.exists() and json.loads(p.read_text())!=scope:sys.exit('Lab scope differs from saved before-state. Use the original scope or a different lab name.')
if not p.exists():p.write_text(json.dumps(scope))
PY
