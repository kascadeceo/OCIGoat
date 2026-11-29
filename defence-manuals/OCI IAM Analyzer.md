---
type: reference
title: OCI IAM Analyzer — Defence Manual
created: 2026-05-27
tags:
  - defence
  - iam
  - policy-analysis
  - least-privilege
  - oci
related:
  - '[[OCI Cloud Guard]]'
  - '[[OCI Security Zones]]'
  - '[[OCI Audit Log]]'
  - '[[07-IAM Privilege Escalation]]'
  - '[[04-IAM Privilege Escalation — Module 2]]'
---

# OCI IAM Analyzer — Defence Manual

## Overview

OCI IAM provides built-in policy analysis capabilities for reviewing dynamic group policies, detecting over-privileged statements, identifying privilege escalation paths, and recommending least-privilege replacements. While OCI does not have a standalone "IAM Access Analyzer" product like AWS, the same analysis is achieved through a combination of the **OCI IAM Policy Simulator**, **Cloud Guard IAM detectors**, and manual policy review techniques.

This manual demonstrates how to analyze the OCIGoat IAM policies, find every privilege escalation path, and replace them with least-privilege alternatives.

---

## Setup Steps

### Step 1: List All Policies in the OCIGoat Compartments

```bash
# List policies in Module 1 compartment
oci iam policy list \
  --compartment-id $M1_COMPARTMENT_OCID

# List policies in Module 2 compartment
oci iam policy list \
  --compartment-id $M2_COMPARTMENT_OCID

# List all dynamic groups (tenancy-level)
oci iam dynamic-group list \
  --compartment-id $TENANCY_OCID
```

### Step 2: Review Each Policy Statement

```bash
# Get full details of a specific policy
oci iam policy get \
  --policy-id <policy-id>

# Get policy statements
oci iam policy get \
  --policy-id <policy-id> \
  --query 'data.statements'
```

### Step 3: List All Dynamic Groups and Their Rules

```bash
# List dynamic groups
oci iam dynamic-group list \
  --compartment-id $TENANCY_OCID

# Get dynamic group details including matching rules
oci iam dynamic-group get \
  --dynamic-group-id <dynamic-group-id>
```

---

## Detection Demo

### Detecting Wildcard `manage all-resources` Statements

The most dangerous pattern in OCIGoat is the wildcard `manage all-resources` permission.

**Module 2 — OKE Worker Policy:**

```bash
oci iam policy get --policy-id <oke-policy-id>
```

```json
{
  "statements": [
    "Allow dynamic-group ocigoat-oke-workers-dg to manage all-resources in compartment id <compartment-id>"
  ]
}
```

**Analysis:** `manage all-resources` includes every OCI verb for every resource type. This single statement grants:
- `manage policies` → can modify IAM policies
- `manage dynamic-groups` → can modify dynamic group membership
- `manage objectstoragebuckets` → full Object Storage control
- `manage clusters` → OKE cluster modification
- `manage instances` → compute instance creation/deletion
- `manage fn-function` → function code modification
- ...and every other resource type

**Severity:** CRITICAL — enables full compartment takeover

### Detecting Privilege Escalation Paths in Policy Chains

**Module 1 — Instance Policy Chain** (relates to [[07-IAM Privilege Escalation]]):

```
Dynamic Group: ocigoat-instance-dg
  Matching Rule: ANY {instance.id = '<dev-instance-id>'}
       │
       ▼
Policy: ocigoat-instance-policy
  Allow ... to manage objects        ← OK for temp bucket
  Allow ... to manage buckets        ← Over-privileged (should be read-only)
  Allow ... to manage fn-function    ← Over-privileged (should be invoke only)
  Allow ... to manage fn-invocation  ← OK
  Allow ... to manage dynamic-groups ← CRITICAL: can add itself to admin group
  Allow ... to manage policies       ← CRITICAL: can create admin policies
  Allow ... to use virtual-network-family ← OK
```

**Privilege Escalation Path** (see [[07-IAM Privilege Escalation]] for full attack walkthrough):

```
1. Instance is in dynamic-group via matching rule
2. Dynamic-group has "manage policies" permission
3. Instance can create a new policy granting itself any permission
4. OR instance can modify the dynamic group matching rule to include other instances
5. Result: Full compartment administrator
```

**Module 2 — OKE Worker Policy Chain** (relates to [[04-IAM Privilege Escalation — Module 2]]):

```
Dynamic Group: ocigoat-oke-workers-dg
  Matching Rule: ALL {instance.compartment.id = '<compartment-id>'}
       │
       ▼  ← Matches EVERY instance in the compartment
Policy: ocigoat-oke-policy
  Allow ... to manage all-resources  ← Full wildcard
```

**Privilege Escalation Path:**

```
1. ANY compute instance in the compartment is automatically in the dynamic group
2. The dynamic group has "manage all-resources"
3. Any compromised instance gets full compartment access
4. OKE worker nodes run user workloads — compromising any pod leads to host access
5. Host access → metadata service → instance principal token → full compartment admin
```

### Detecting Broad Dynamic Group Matching Rules

```bash
# Analyze dynamic group matching rules
oci iam dynamic-group list \
  --compartment-id $TENANCY_OCID \
  --query 'data[*].{name: name, rule: "matching-rule"}'
```

**Findings:**

| Dynamic Group | Matching Rule | Risk |
|---|---|---|
| `ocigoat-functions-dg` | `ALL {resource.type = 'fnfunction', resource.compartment.id = '...'}` | LOW — Matches all functions, but functions are scoped |
| `ocigoat-instance-dg` | `ANY {instance.id = '<specific-id>'}` | MEDIUM — Matches specific instance; OK if policy is least-privilege |
| `ocigoat-oke-workers-dg` | `ALL {instance.compartment.id = '...'}` | CRITICAL — Matches every instance in the compartment |
| `ocigoat-bastion-dg` | `ANY {instance.id = '<specific-id>'}` | MEDIUM — Specific instance, but policy is over-privileged |

---

## Mitigation — Least-Privilege Policy Replacements

### Module 1 — Instance Policy (Before/After)

**BEFORE (vulnerable — from `main.tf:195-213`):**

```hcl
resource "oci_identity_policy" "OCIGOAT_instance_policy" {
  statements = [
    "Allow dynamic-group ${dg} to manage objects in compartment id ${cid}",
    "Allow dynamic-group ${dg} to manage buckets in compartment id ${cid}",
    "Allow dynamic-group ${dg} to manage fn-function in compartment id ${cid}",
    "Allow dynamic-group ${dg} to manage fn-invocation in compartment id ${cid}",
    "Allow dynamic-group ${dg} to manage dynamic-groups in compartment id ${cid}",
    "Allow dynamic-group ${dg} to manage policies in compartment id ${cid}",
    "Allow dynamic-group ${dg} to use virtual-network-family in compartment id ${cid}",
  ]
}
```

**AFTER (least-privilege):**

```hcl
resource "oci_identity_policy" "OCIGOAT_instance_policy_least_privilege" {
  statements = [
    "Allow dynamic-group ${dg} to read objects in compartment id ${cid} where all {target.bucket.name = '${temp_bucket}'}",
    "Allow dynamic-group ${dg} to read buckets in compartment id ${cid} where all {target.bucket.name = '${temp_bucket}'}",
    "Allow dynamic-group ${dg} to use fn-invocation in compartment id ${cid}",
    "Allow dynamic-group ${dg} to use virtual-network-family in compartment id ${cid}",
  ]
}
```

**Changes:**

| Original | Replacement | Why |
|---|---|---|
| `manage objects` | `read objects` on specific bucket | Only needs to read setup files |
| `manage buckets` | `read buckets` on specific bucket | No need to create/delete buckets |
| `manage fn-function` | Removed | Instance does not need to modify function code |
| `manage fn-invocation` | `use fn-invocation` | Only needs to invoke, not manage |
| `manage dynamic-groups` | **REMOVED** | This enabled privilege escalation |
| `manage policies` | **REMOVED** | This enabled privilege escalation |

### Module 1 — Functions Policy (Before/After)

**BEFORE (from `main.tf:180-193`):**

```hcl
resource "oci_identity_policy" "OCIGOAT_functions_policy" {
  statements = [
    "Allow dynamic-group ${dg} to manage nosql-tables in compartment id ${cid}",
    "Allow dynamic-group ${dg} to manage objects in compartment id ${cid}",
    "Allow dynamic-group ${dg} to manage buckets in compartment id ${cid}",
    "Allow dynamic-group ${dg} to manage fn-function in compartment id ${cid}",
    "Allow dynamic-group ${dg} to use virtual-network-family in compartment id ${cid}",
    "Allow dynamic-group ${dg} to manage log-groups in compartment id ${cid}",
  ]
}
```

**AFTER (least-privilege):**

```hcl
resource "oci_identity_policy" "OCIGOAT_functions_policy_least_privilege" {
  statements = [
    "Allow dynamic-group ${dg} to use nosql-tables in compartment id ${cid}",
    "Allow dynamic-group ${dg} to read objects in compartment id ${cid} where all {target.bucket.name = '${production_bucket}'}",
    "Allow dynamic-group ${dg} to write objects in compartment id ${cid} where all {target.bucket.name = '${dev_bucket}'}",
    "Allow dynamic-group ${dg} to use virtual-network-family in compartment id ${cid}",
  ]
}
```

**Changes:**

| Original | Replacement | Why |
|---|---|---|
| `manage nosql-tables` | `use nosql-tables` | Functions only need to read/write rows, not manage table schema |
| `manage objects` (all buckets) | `read objects` on production + `write objects` on dev | Scoped to specific buckets |
| `manage buckets` | Removed | Functions don't create/delete buckets |
| `manage fn-function` | Removed | Functions don't modify other functions |
| `manage log-groups` | Removed | Not needed for blog API operations |

### Module 2 — OKE Worker Policy (Before/After)

**BEFORE (from `main.tf:367-375`):**

```hcl
resource "oci_identity_policy" "OCIGOAT_oke_policy" {
  statements = [
    "Allow dynamic-group ${dg} to manage all-resources in compartment id ${cid}",
  ]
}
```

**AFTER (least-privilege):**

```hcl
resource "oci_identity_policy" "OCIGOAT_oke_policy_least_privilege" {
  statements = [
    "Allow dynamic-group ${dg} to manage instance-family in compartment id ${cid}",
    "Allow dynamic-group ${dg} to read objectstorage-namespaces in compartment id ${cid}",
    "Allow dynamic-group ${dg} to manage cluster-family in compartment id ${cid}",
    "Allow dynamic-group ${dg} to manage container-instances in compartment id ${cid}",
    "Allow dynamic-group ${dg} to use virtual-network-family in compartment id ${cid}",
    "Allow dynamic-group ${dg} to manage volume-family in compartment id ${cid}",
  ]
}
```

**Changes:**

| Original | Replacement | Why |
|---|---|---|
| `manage all-resources` | Specific resource families | Removes `manage policies`, `manage dynamic-groups`, `manage objects` |
| (implied) `manage policies` | **REMOVED** | Workers should never modify IAM policies |
| (implied) `manage dynamic-groups` | **REMOVED** | Workers should never modify dynamic groups |
| (implied) `manage objects` | `read objectstorage-namespaces` only | Workers don't need bucket object access |

### Module 2 — Dynamic Group Matching Rule (Before/After)

**BEFORE:**

```hcl
resource "oci_identity_dynamic_group" "OCIGOAT_oke_workers_dg" {
  matching_rule = "ALL {instance.compartment.id = '${local.compartment_id}'}"
}
```

**AFTER:**

```hcl
resource "oci_identity_dynamic_group" "OCIGOAT_oke_workers_dg_specific" {
  matching_rule = "ANY {instance.id = '${oci_containerengine_node_pool.OCIGOAT_nodepool.id}-node-1', instance.id = '${oci_containerengine_node_pool.OCIGOAT_nodepool.id}-node-2'}"
}
```

**Alternative — Use a dedicated compartment for OKE nodes:**

```hcl
matching_rule = "ALL {instance.compartment.id = '${oci_identity_compartment.oke_nodes_compartment.id}'}"
```

This restricts the dynamic group to only match OKE worker nodes in a dedicated compartment, not every compute instance in the application compartment.

---

## Verification

### Verify Policy Changes Were Applied

```bash
# List current policies
oci iam policy list --compartment-id $COMPARTMENT_OCID

# Check specific policy statements
oci iam policy get --policy-id <policy-id> --query 'data.statements'
```

### Verify No Over-Privileged Statements Remain

```bash
# Search for dangerous patterns in all policies
oci iam policy list \
  --compartment-id $COMPARTMENT_OCID \
  --query 'data[*].{name: name, statements: statements}'

# Check that no policy contains:
# - "manage all-resources"
# - "manage policies"
# - "manage dynamic-groups"
# - Wildcard resource types
```

### Verify Dynamic Group Rules Are Specific

```bash
# List dynamic groups and their rules
oci iam dynamic-group list \
  --compartment-id $TENANCY_OCID \
  --query 'data[*].{name: name, rule: "matching-rule", description: description}'
```

### Test Policy Changes with Simulator

OCI IAM Policy Simulator (available in the Console) allows testing whether a specific principal can perform a specific action:

1. Navigate to **Identity & Security → Policies → Policy Simulator**
2. Select the principal (dynamic group)
3. Select the action (e.g., `manage policies`)
4. Select the compartment
5. Click **Simulate**
6. Verify the result is **Denied** after policy changes
