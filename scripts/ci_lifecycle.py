#!/usr/bin/env python3
"""Manual CI runner; cloud output stays in private runner storage, never artifacts."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('action',choices=['deploy','destroy']);p.add_argument('module',choices=['module-1','module-2']);a=p.parse_args()
if os.environ.get('OCIGOAT_CONFIRM')!=a.action+' '+a.module:sys.exit('Confirmation does not match requested operation.')
private=Path(os.environ['OCIGOAT_CI_PRIVATE_DIR']).expanduser().resolve()
if not private.is_dir() or private.stat().st_mode & 0o077:sys.exit('Private runner log directory must already exist with mode 0700.')
values=json.loads(os.environ['OCIGOAT_TFVARS_JSON'])
env=dict(os.environ,TF_IN_AUTOMATION='1')
for k,v in values.items():env['TF_VAR_'+k]=v if isinstance(v,str) else json.dumps(v)
root=Path(__file__).resolve().parents[1]/'modules'/a.module
(root/'ci-backend.tf').write_text('terraform { backend "http" {} }\n')
# TF_HTTP_* environment variables identify a private state backend and credentials.
for key in ['TF_HTTP_ADDRESS','TF_HTTP_USERNAME','TF_HTTP_PASSWORD']:
 if not env.get(key):sys.exit('Missing required private backend configuration: '+key)
os.umask(0o077)
with (private/(a.module+'-'+a.action+'.log')).open('w') as log:
 def run(*args):subprocess.run(args,cwd=root,env=env,stdout=log,stderr=subprocess.STDOUT,check=True)
 try:
  if a.module=='module-1':run('bash','src/frontend/build-for-oci.sh')
  run('terraform','init','-reconfigure','-input=false')
  if a.module=='module-2' and a.action=='deploy':
   run('terraform','plan','-input=false','-out=bootstrap.tfplan','-target=oci_containerengine_node_pool.OCIGOAT_nodepool','-target=oci_core_instance.OCIGOAT_bastion')
   run('terraform','apply','-input=false','bootstrap.tfplan')
  args=['terraform','plan','-input=false','-out=ci.tfplan']
  if a.action=='destroy':args.append('-destroy')
  run(*args);run('terraform','apply','-input=false','ci.tfplan')
 except subprocess.CalledProcessError:sys.exit('Operation failed. Inspect private runner logs; no cloud output was published.')
print('Requested lab operation completed. Inspect private state, logs and cloud inventory.')
