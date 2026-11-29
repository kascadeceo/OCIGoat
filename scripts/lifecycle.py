#!/usr/bin/env python3
"""Local Terraform wrapper. Cloud mutations require explicit confirmation."""
import argparse
from pathlib import Path
import subprocess
import json
import sys
ROOT=Path(__file__).resolve().parents[1]
TARGETS={'module-1':ROOT/'modules/module-1','module-2':ROOT/'modules/module-2','module-1-object-storage-par':ROOT/'terraform/environments/module-1-object-storage-par'}
def run(*args,cwd):return subprocess.run(list(args),cwd=cwd,check=True)
def main():
 p=argparse.ArgumentParser(description=__doc__)
 p.add_argument('action',choices=['plan','deploy','destroy','cost'])
 p.add_argument('module',choices=TARGETS)
 p.add_argument('--bootstrap',action='store_true',help='First Module 2 deployment: create OKE/worker infrastructure before planning Kubernetes workloads')
 a=p.parse_args();target=TARGETS[a.module]
 if a.bootstrap and (a.module!='module-2' or a.action not in ['deploy','plan']):sys.exit('--bootstrap is only for Module 2 deployment/planning.')
 if a.action=='cost':
  print('OCI may charge for compute, NoSQL provisioned throughput, API Gateway, Functions, OKE nodes/load balancers, volumes, object storage, requests and egress. Budgets alert; they do not stop charges. Inspect your own region pricing, planned sizes and console usage. This tool does not estimate or cap your bill.');return
 if a.module=='module-1' and a.action in ['plan','deploy'] and not (target/'resources/s3/production/index.html').is_file():sys.exit('Build the frontend first: bash modules/module-1/src/frontend/build-for-oci.sh')
 if not (target/'terraform.tfvars').is_file():sys.exit('Copy terraform.tfvars.example to terraform.tfvars and configure ONLY an isolated lab tenancy first.')
 run('terraform','init',cwd=target)
 plan='destroy.tfplan' if a.action=='destroy' else 'deploy.tfplan'
 cmd=['terraform','plan','-out='+plan]
 if a.action=='destroy':cmd.append('-destroy')
 if a.bootstrap:cmd.extend(['-target=oci_containerengine_node_pool.OCIGOAT_nodepool','-target=oci_core_instance.OCIGOAT_bastion'])
 run(*cmd,cwd=target)
 if a.action=='plan':return
 print('Review the plan above, including tenancy-wide IAM changes. This can create charges or destroy lab data.')
 expected='DESTROY '+a.module if a.action=='destroy' else 'DEPLOY '+a.module
 if input('Type '+expected+' to continue: ')!=expected:sys.exit('Cancelled.')
 run('terraform','apply',plan,cwd=target)
if __name__=='__main__':main()
