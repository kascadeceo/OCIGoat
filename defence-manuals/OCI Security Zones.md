---
type: reference
title: OCI Security Zones — Defence Manual
created: 2026-05-27
tags:
  - defence
  - security-zones
  - hardening
  - prevention
  - oci
related:
  - '[[OCI Cloud Guard]]'
  - '[[OCI Vault and Encryption]]'
  - '[[OCI IAM Analyzer]]'
---

# OCI Security Zones — Defence Manual

## Overview

OCI Security Zones enforce security policies on compartments to prevent the creation of misconfigured resources. Unlike Cloud Guard (which detects problems after creation), Security Zones **prevent** insecure resources from being created in the first place. A Security Zone applies a **Security Recipe** — a collection of mandatory security policies.

This manual shows how to create a Security Zone for the OCIGoat compartments and demonstrates how each OCIGoat vulnerability would have been blocked at deployment time.

---

## Setup Steps

### Step 1: Understand Security Zone Components

| Component | Description |
|---|---|
| **Security Zone** | A compartment-level enforcement boundary |
| **Security Recipe** | A collection of security policies (predefined or custom) |
| **Security Policy** | A single rule (e.g., "block public buckets") |

OCI provides a predefined **Maximum Security Recipe** that blocks all common misconfigurations.

### Step 2: Create a Security Recipe

**Via OCI Console:**

1. Navigate to **Identity & Security → Security Zones → Security Recipes**
2. Click **Create Security Recipe**
3. Name it: `ocigoat-security-recipe`
4. Enable the following policies:

**Via OCI CLI:**

```bash
# List available security recipes
oci cloud-guard security-recipe list \
  --compartment-id $TENANCY_OCID

# Create a custom security recipe
oci cloud-guard security-recipe create \
  --compartment-id $TENANCY_OCID \
  --display-name "ocigoat-security-recipe" \
  --description "Security recipe for OCIGoat compartments"
```

### Step 3: Enable Required Security Policies

The following policies must be enabled in the recipe:

| Policy | What It Prevents |
|---|---|
| `BLOCK_PUBLIC_BUCKET_ACCESS` | Object Storage buckets with public access |
| `ENFORCE_BUCKET_ENCRYPTION` | Buckets without OCI Vault encryption keys |
| `BLOCK_OVERLY_PERMISSIVE_POLICIES` | IAM policies with `manage all-resources` |
| `ENFORCE_RESOURCE_ENCRYPTION` | Resources (compute, volumes) without encryption |
| `BLOCK_PUBLIC_COMPUTE` | Compute instances with public IPs without network security groups |
| `BLOCK_PUBLIC_PAR` | Pre-Authenticated Requests with overly permissive access |

### Step 4: Create the Security Zone

**Via OCI Console:**

1. Navigate to **Identity & Security → Security Zones → Security Zones**
2. Click **Create Security Zone**
3. Select the `ocigoat-security-recipe`
4. Choose the OCIGoat compartment as the target
5. Click **Create**

**Via OCI CLI:**

```bash
# Create a Security Zone for Module 1 compartment
oci cloud-guard security-zone create \
  --compartment-id $TENANCY_OCID \
  --display-name "ocigoat-m1-security-zone" \
  --description "Security Zone for OCIGoat Module 1" \
  --security-recipe-id <recipe-id> \
  --target-compartment-id "REPLACE_WITH_YOUR_COMPARTMENT_OCID"

# Create a Security Zone for Module 2 compartment
oci cloud-guard security-zone create \
  --compartment-id $TENANCY_OCID \
  --display-name "ocigoat-m2-security-zone" \
  --description "Security Zone for OCIGoat Module 2" \
  --security-recipe-id <recipe-id> \
  --target-compartment-id "REPLACE_WITH_YOUR_COMPARTMENT_OCID"
```

---

## Prevention Demo — Module 1

### How Security Zone Policies Would Block Module 1 Vulnerabilities

#### 1. Public Object Storage Buckets → BLOCKED

**Vulnerability:** Three buckets with public access (`ObjectRead`, `ObjectReadWithoutList`)

**Security Zone policy:** `BLOCK_PUBLIC_BUCKET_ACCESS`

**What happens when Terraform runs:**

```
Error: Security Zone policy violation
  on main.tf line 217, in resource "oci_objectstorage_bucket" "production_blog":
   217: resource "oci_objectstorage_bucket" "production_blog" {
   
   access_type = "ObjectRead" is not allowed in Security Zone "ocigoat-m1-security-zone".
   Only "NoPublicAccess" is permitted.
```

**Result:** The `terraform apply` fails. The public buckets are never created. The entire [[04-Sensitive Data Exposure]] attack path is prevented at the infrastructure level — no SSH config leak, no PAR exploitation.

#### 2. Over-Privileged IAM Policies → BLOCKED

**Vulnerability:** Instance policy grants `manage policies` and `manage dynamic-groups`

**Security Zone policy:** `BLOCK_OVERLY_PERMISSIVE_POLICIES`

**What happens when Terraform runs:**

```
Error: Security Zone policy violation
  on main.tf line 205, in resource "oci_identity_policy" "OCIGOAT_instance_policy":
   205: "Allow dynamic-group ... to manage policies in compartment id ..."
   
   Policy statement "manage policies" is not allowed in Security Zone.
   This permission enables privilege escalation.
```

**Result:** The over-privileged instance policy is never created. The [[07-IAM Privilege Escalation]] attack chain is broken at its root.

#### 3. Unencrypted Buckets → BLOCKED

**Vulnerability:** No encryption keys configured on any bucket

**Security Zone policy:** `ENFORCE_BUCKET_ENCRYPTION`

**What happens when Terraform runs:**

```
Error: Security Zone policy violation
  on main.tf line 217, in resource "oci_objectstorage_bucket" "production_blog":
   217: resource "oci_objectstorage_bucket" "production_blog" {
   
   Bucket must be encrypted with a customer-managed key from OCI Vault.
   No kms_key_id specified.
```

**Result:** The buckets cannot be created without referencing an OCI Vault encryption key.

#### 4. Public Compute Instance Without Bastion → FLAGGED

**Vulnerability:** Dev instance with public IP and SSH open to `0.0.0.0/0`

**Security Zone policy:** `BLOCK_PUBLIC_COMPUTE`

**What happens when Terraform runs:**

```
Error: Security Zone policy violation
  on main.tf line 649, in resource "oci_core_instance" "OCIGOAT_DEV_INSTANCE":
   649: resource "oci_core_instance" "OCIGOAT_DEV_INSTANCE" {
   
   Compute instance with public IP must be in a subnet with a network security group
   and must not have SSH open to 0.0.0.0/0.
```

**Result:** The instance cannot be created with public SSH access. You must use OCI Bastion for access instead.

#### 5. Overly Permissive PAR → BLOCKED

**Vulnerability:** `AnyObjectReadWrite` PAR valid until 2035

**Security Zone policy:** `BLOCK_PUBLIC_PAR`

**What happens when Terraform runs:**

```
Error: Security Zone policy violation
  on main.tf line 271, in resource "oci_objectstorage_preauthrequest" "dev_blog_par":
   271: resource "oci_objectstorage_preauthrequest" "dev_blog_par" {
   
   PAR with access_type "AnyObjectReadWrite" is not allowed in Security Zone.
   Only "ObjectRead" with expiry <= 7 days is permitted.
```

**Result:** The PAR is never created. The data exposure path via PAR is eliminated.

---

## Prevention Demo — Module 2

### How Security Zone Policies Would Block Module 2 Vulnerabilities

#### 1. Wildcard `manage all-resources` Policy → BLOCKED

**Vulnerability:** `OCIGOAT_oke_policy` grants `manage all-resources` to all OKE worker nodes

```
Error: Security Zone policy violation
  on main.tf line 372:
   372: "Allow dynamic-group ... to manage all-resources in compartment id ..."
   
   "manage all-resources" is not allowed in Security Zone.
   Specify individual verb+resource combinations instead.
```

**Result:** The most dangerous policy in the entire lab environment is never created. The [[04-IAM Privilege Escalation — Module 2]] chain is prevented.

#### 2. Public Container Repository → BLOCKED

**Vulnerability:** `hr_payroll` container repository is publicly accessible

```
Error: Security Zone policy violation
  on main.tf line 397:
   397: is_public = true
   
   Public container repositories are not allowed in Security Zone.
```

#### 3. Overly Permissive Bastion Policy → BLOCKED

**Vulnerability:** Bastion policy grants `manage dynamic-groups` and `manage policies`

```
Error: Security Zone policy violation
   387: "Allow dynamic-group ... to manage dynamic-groups in compartment id ..."
   388: "Allow dynamic-group ... to manage policies in compartment id ..."
   
   These policy statements enable privilege escalation and are not allowed.
```

---

## Security Recipe Configuration

### Complete Recipe Policy Set

The following policies should be enabled in the `ocigoat-security-recipe`:

```bash
# List all available security policies
oci cloud-guard security-policy list \
  --compartment-id $TENANCY_OCID

# Key policies to enable:
# - BLOCK_PUBLIC_BUCKET_ACCESS
# - BLOCK_PUBLIC_PAR
# - ENFORCE_BUCKET_ENCRYPTION
# - ENFORCE_VOLUME_ENCRYPTION
# - BLOCK_OVERLY_PERMISSIVE_POLICIES
# - BLOCK_PUBLIC_COMPUTE
# - BLOCK_PUBLIC_CONTAINER_REPOSITORY
```

### Verifying the Security Zone

```bash
# List Security Zones
oci cloud-guard security-zone list \
  --compartment-id $TENANCY_OCID

# Get Security Zone details
oci cloud-guard security-zone get \
  --security-zone-id <security-zone-id>

# List violations (resources that existed before the zone was applied)
oci cloud-guard security-zone get \
  --security-zone-id <security-zone-id> \
  --query 'data."lifecycle-details"'
# Violations are shown in the lifecycle-details when resources are non-compliant
```

---

## Mitigation

### What to Do If Resources Pre-Exist the Security Zone

If the OCIGoat infrastructure was deployed before the Security Zone was created:

1. **List violations:** The Security Zone will flag all existing non-compliant resources
2. **Remediate manually:** Fix each violation (change bucket access, tighten policies, enable encryption)
3. **Prevent recurrence:** The Security Zone prevents any future `terraform apply` from re-introducing the vulnerability

### Migrating Existing Infrastructure

```bash
# Step 1: Apply the Security Zone (non-destructive — flags violations but doesn't delete resources)
oci cloud-guard security-zone create \
  --compartment-id $TENANCY_OCID \
  --display-name "ocigoat-remediation-zone" \
  --security-recipe-id <recipe-id> \
  --target-compartment-id $COMPARTMENT_OCID

# Step 2: Fix the Terraform code to comply
# - Change all bucket access_type to "NoPublicAccess"
# - Add kms_key_id references
# - Remove "manage all-resources" and "manage policies" from policy statements
# - Remove "AnyObjectReadWrite" PARs

# Step 3: Run terraform apply again
terraform apply
```

---

## Verification

### Verify the Security Zone Is Enforcing

```bash
# Check Security Zone status
oci cloud-guard security-zone get \
  --security-zone-id <zone-id>

# Expected: "lifecycle-state": "ACTIVE"

# Attempt to create a non-compliant resource (should fail)
oci os bucket create \
  --compartment-id $COMPARTMENT_OCID \
  --name "test-public-bucket" \
  --access-type ObjectRead

# Expected error: "Security Zone policy violation"
```

### Verify All Module 1 Violations Would Be Blocked

| Vulnerability | Security Zone Policy | Blocked? |
|---|---|---|
| Public production bucket (`ObjectRead`) | `BLOCK_PUBLIC_BUCKET_ACCESS` | Yes |
| Public dev bucket (`ObjectReadWithoutList`) | `BLOCK_PUBLIC_BUCKET_ACCESS` | Yes |
| Public compute-temp bucket (`ObjectRead`) | `BLOCK_PUBLIC_BUCKET_ACCESS` | Yes |
| PAR with `AnyObjectReadWrite` | `BLOCK_PUBLIC_PAR` | Yes |
| Instance policy with `manage policies` | `BLOCK_OVERLY_PERMISSIVE_POLICIES` | Yes |
| Instance policy with `manage dynamic-groups` | `BLOCK_OVERLY_PERMISSIVE_POLICIES` | Yes |
| Unencrypted buckets | `ENFORCE_BUCKET_ENCRYPTION` | Yes |
| SSH open to `0.0.0.0/0` | `BLOCK_PUBLIC_COMPUTE` | Yes |
