# Setup

Use a dedicated OCI training tenancy, synthetic data and a separate browser profile. A compartment alone does not contain the deliberately broad IAM exercises. Read [safety](SAFETY.md) first. You need Python 3.11+, bun, Node.js 22.12+, Docker, Terraform 1.5+ and OCI CLI authentication. Module 2 also needs kubectl and an OKE-compatible image/version available in your region. Do not run any apply/destroy command while just reviewing the code.

## Local checks — no OCI resources

Run from the repository root:

```bash
python3 -m venv .venv
.venv/bin/pip install -r modules/module-1/resources/requirements.txt
.venv/bin/python -m unittest discover -s tests -v
bash modules/module-1/src/frontend/build-for-oci.sh
docker build -t ocigoat-blog-api:local modules/module-1/src/backend
docker build -t ocigoat-blog-front:local modules/module-1/src/frontend-function
docker build -t ocigoat-restoration-m2:local modules/module-2/src
python3 modules/module-2/tests/smoke_local.py
terraform -chdir=modules/module-1 init -backend=false
terraform -chdir=modules/module-1 validate
terraform -chdir=modules/module-2 init -backend=false
terraform -chdir=modules/module-2 validate
```

The smoke test pulls MySQL if absent, creates uniquely named temporary Docker containers/network, binds the app to loopback, tests synthetic records and removes only those temporary containers/network. It does not touch OCI or existing containers. Dependencies/images require Internet downloads; Terraform init downloads providers but does not provision resources. Frontend build uses the committed bun lockfile.

## Module 1 — OCI deployment

1. Configure OCI CLI and Terraform API-key authentication for your **lab tenancy**. Keep the private key outside this repository. Verify your configured tenancy, region and parent compartment before proceeding.
2. Build the frontend using the command above. Its generated assets are uploaded by Terraform; the frontend uses the same API Gateway origin and `/react` path, so no gateway URL is needed before building.
3. Build the two Function images for **linux/amd64**, tag them with distinct versioned image names in your own OCIR registry in the lab's region, and push them using your own registry credentials. Example names: `REGION.ocir.io/YOUR_NAMESPACE/ocigoat-blog-api:v1` and `REGION.ocir.io/YOUR_NAMESPACE/ocigoat-blog-front:v1`. Use your own namespace and a registry your Functions service can pull from. Configure OCI's required registry/Functions policies; this repository cannot supply your credentials. The API image is built from `src/backend`; the frontend-serving image from `src/frontend-function`. They must not point to the same placeholder image.
4. Copy `modules/module-1/terraform.tfvars.example` to `modules/module-1/terraform.tfvars`. Set your tenancy, user, fingerprint, private key path, parent lab compartment, region, SSH public key, unique prefix and the two image URIs. Examples are placeholders. Your OCI user needs permission to create the compartment, IAM policies/dynamic groups, networking, compute, storage, NoSQL, Functions and gateway resources shown in the plan.
5. Run `scripts/deploy.sh module-1`. It initializes Terraform, shows a saved plan and requires typed confirmation. This creates billable cloud resources. Keep the module state privately and never commit outputs or state.
6. Seed the tables using the names of the resources actually deployed:

```bash
.venv/bin/python modules/module-1/resources/populate-tables.py \
  --compartment-id "$(terraform -chdir=modules/module-1 output -raw lab_compartment_id)" \
  --users-table "$(terraform -chdir=modules/module-1 output -raw blog_users_table)" \
  --posts-table "$(terraform -chdir=modules/module-1 output -raw blog_posts_table)" \
  --profile DEFAULT --region YOUR_LAB_REGION
```

7. Open the private `frontend_url` output. Synthetic login: `admin@ocigoat.local` / `admin123`; other seed accounts are in the seeder. Verify login, posts, dashboard and each intended training path against the manuals. Store evidence privately. Reading a Terraform plan does not establish that an attack works.

The production bucket contains the real compiled React files, not placeholder HTML. When rebuilding, use a fresh checkout/build directory so removed asset files are not accidentally retained. Apply an updated plan intentionally to upload changed assets.

## Module 2 — OCI deployment

1. Build `modules/module-2/src` for **linux/amd64**, push it to a registry your OKE workers can pull from, and set `hr_app_image` to that exact tag/digest. For a private registry, configure the cluster's registry access before application deployment; do not embed a password in the image URL.
2. Copy `modules/module-2/terraform.tfvars.example` to `terraform.tfvars` in the same directory. Fill your lab authentication, SSH public key, parent compartment and region. Choose `oke_kubernetes_version` from your region's available OKE versions and a matching OKE worker `oke_node_image_id` for the selected shape. A generic bastion Linux image is not a worker image. Review node count, Flex CPU/memory and load balancer costs.
3. On a new lab, run `scripts/deploy.sh module-2 --bootstrap` first to create OKE/workers before the Kubernetes provider needs a reachable API. Review and confirm that infrastructure plan. Then run `scripts/deploy.sh module-2` to plan and deploy all remaining resources, including the applications. Both stages create billable resources. Creating the cluster, nodes and Kubernetes workloads may take time. The Kubernetes provider invokes OCI CLI for OKE authentication; OCI CLI must authenticate to the same tenancy/region as Terraform. Cluster/API networking must allow your operator to reach it.
4. Open the `hr_app_url` output. Initialization waits for MySQL and seeds the synthetic database once. Test logins `admin` / `admin123`, `hr_user` / `hr123456`, or `jsmith` / `password1`. Confirm normal payroll/HR forms before following the Module 2 walkthroughs. The database and uploads use lab storage, not production backups; preserve only synthetic data.

## Remediation, revert and cleanup

Read each script in `ops/` before running it. Set a unique `OCIGOAT_LAB_NAME` and the explicit `OCIGOAT_*` lab identifiers required by that script; no account IDs are provided. OCI CLI uses your selected profile/region. The optional `aws-*` scripts are separate helpers for a separately managed AWS lab; they are not an OCIGoat OCI deployment prerequisite.

Tenancy/account-wide password or detection-policy helpers require `OCIGOAT_ALLOW_TENANCY_POLICY=yes` in addition to their explicit account inputs. Use them only in a dedicated lab tenancy. Revert helpers must use private before-state files from their matching operation, not invented defaults.

Destroy from the same module checkout and state: `scripts/destroy.sh module-2`, then `scripts/destroy.sh module-1`. Inspect each destroy plan before typing confirmation. Remove objects/PARs, non-Terraform resources or retained volumes only after confirming ownership and intent in your lab. Verify each region's inventory and usage after teardown. No script promises that billing has stopped.

## Optional GitHub workflows

The four workflows are manual only. They require a dedicated self-hosted runner labelled `ocigoat-lab`, a protected `ocigoat-lab` environment, installed tools and a private HTTP Terraform backend with locking. Do not expose a self-hosted runner to untrusted pull requests. Configure environment secrets `MODULE1_TFVARS_JSON` / `MODULE2_TFVARS_JSON`, the matching `MODULE1_TF_HTTP_ADDRESS`, `MODULE1_TF_HTTP_LOCK_ADDRESS`, `MODULE1_TF_HTTP_UNLOCK_ADDRESS` (and MODULE2 variants), and `TF_HTTP_USERNAME` / `TF_HTTP_PASSWORD`. Set `OCIGOAT_CI_PRIVATE_DIR` to an existing mode-0700 directory on that runner. Never put credentials in backend URLs.

These workflows preserve state in your configured backend, keep Terraform output in private runner logs and upload no state or log artifacts. Build and push your own versioned images first. Each operation requires an exact typed action/module confirmation and environment approval. Remote CI/cloud execution was not performed during this release check.
