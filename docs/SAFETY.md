# Isolation, costs and cleanup

This range intentionally exposes applications, data and cloud permissions. Use a dedicated lab tenancy/account with no production connectivity, customer records or real secrets. Synthetic passwords, unsafe queries, public storage, broad IAM and executable uploads are teaching examples. Never treat the range as a secure application template.

OCI can bill for NoSQL provisioned capacity even when you are not sending requests. Compute/OKE workers, volumes, load balancers, API Gateway, Functions, object storage, requests and egress may also incur charges. Free-tier eligibility varies by tenancy, shape, region, capacity and limits; this lab does not guarantee a zero bill. Check current OCI pricing before deployment. Budget alerts are notifications, not spending caps.

Keep state, plans, API keys, registry tokens, kubeconfigs and Terraform outputs private. They can contain passwords and pre-authenticated URLs. Do not commit them or upload them as public CI artifacts.

Use the original module state for teardown and inspect the destroy plan. Remove Module 2 workloads before its cluster so the Kubernetes provider can still reach the API. Run the documented destroy helpers, then inspect every region you used for surviving compute, NoSQL, storage/PARs, volumes and load balancers. Terraform cannot remove resources that were created outside its state or retained through a failed deletion. Review usage afterward; delayed billing is possible.

Account-wide remediation/revert helpers affect settings beyond a single compartment. Run them only against a dedicated account after inspecting the exact operation and preserving its original setting privately. Never run a revert without matching before-state.
