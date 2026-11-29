---
type: reference
title: OCI Cloud Guard — Defence Manual
created: 2026-05-27
tags:
  - defence
  - cloud-guard
  - compliance
  - detection
  - oci
related:
  - '[[OCI Security Zones]]'
  - '[[OCI Audit Log]]'
  - '[[OCI IAM Analyzer]]'
---

# OCI Cloud Guard — Defence Manual

## Overview

OCI Cloud Guard is a cloud-native security posture management service that continuously monitors OCI resources for misconfigurations, security risks, and compliance violations. It uses **detectors** to identify problems and **responders** to automatically remediate or alert on them.

This manual shows how to enable Cloud Guard for the OCIGoat environment and demonstrates how it would have detected every Module 1 and Module 2 misconfiguration.

---

## Setup Steps

### Step 1: Enable Cloud Guard on the Tenancy

Cloud Guard must be enabled at the tenancy level first, then configured per compartment.

**Via OCI Console:**

1. Navigate to **OCI Console → Observability & Management → Cloud Guard**
2. Click **Enable Cloud Guard**
3. Select the root compartment (tenancy) as the reporting compartment
4. Cloud Guard creates a default configuration with built-in detectors

**Via OCI CLI:**

```bash
# List available Cloud Guard configurations
oci cloud-guard configuration list

# Enable Cloud Guard at the tenancy level
oci cloud-guard configuration create \
  --compartment-id $TENANCY_OCID \
  --reporting-region $REGION \
  --status ENABLED
```

### Step 2: Create a Cloud Guard Target for the OCIGoat Compartment

A target defines which compartments Cloud Guard monitors.

```bash
# Create a target for Module 1
oci cloud-guard target create \
  --compartment-id $TENANCY_OCID \
  --display-name "ocigoat-m1-target" \
  --target-resource-type COMPARTMENT \
  --target-resource-id "REPLACE_WITH_YOUR_COMPARTMENT_OCID" \
  --lifecycle-state ACTIVE

# Create a target for Module 2
oci cloud-guard target create \
  --compartment-id $TENANCY_OCID \
  --display-name "ocigoat-m2-target" \
  --target-resource-type COMPARTMENT \
  --target-resource-id "REPLACE_WITH_YOUR_COMPARTMENT_OCID" \
  --lifecycle-state ACTIVE
```

**Via OCI Console:**

1. Navigate to **Cloud Guard → Targets → Create Target**
2. Select the OCIGoat compartment
3. Choose the **OCI Activity Detector** and **OCI Configuration Detector**
4. Enable all detector recipes

### Step 3: Configure Detectors

Cloud Guard uses **detector recipes** — collections of rules that identify specific types of problems.

#### Object Storage Detector

Detects public buckets and over-permissioned PARs:

```bash
# List available detector recipes
oci cloud-guard detector-recipe list \
  --compartment-id $TENANCY_OCID \
  --lifecycle-state ACTIVE

# The built-in OCI Configuration Detector includes rules for:
# - Object Storage bucket public access type
# - Pre-Authenticated Request expiry and permissions
# - Encryption status of buckets
```

The configuration detector automatically flags:

| Detector Rule | What It Detects | OCIGoat Violation |
|---|---|---|
| `OBJECT_STORAGE_BUCKET_PUBLIC` | Buckets with `ObjectRead` or `ObjectReadWithoutList` access | `ocigoat-production-blog` (ObjectRead), `ocigoat-dev-blog` (ObjectReadWithoutList), `ocigoat-compute-temp` (ObjectRead) |
| `OBJECT_STORAGE_PAR_OVERLY_PERMISSIVE` | PARs with `AnyObjectReadWrite` or long expiry | `dev_blog_par` with `AnyObjectReadWrite` until 2035 |
| `OBJECT_STORAGE_BUCKET_UNENCRYPTED` | Buckets without customer-managed encryption keys | All 4 Module 1 buckets have no encryption config |

#### IAM Detector

Detects over-privileged policies and dynamic groups:

| Detector Rule | What It Detects | OCIGoat Violation |
|---|---|---|
| `IAM_POLICY_OVERLY_PERMISSIVE` | Policies with `manage all-resources` or wildcard permissions | `OCIGOAT_oke_policy` grants `manage all-resources` |
| `IAM_POLICY_MANAGE_POLICIES` | Policies granting `manage policies` to dynamic groups | `OCIGOAT_instance_policy` grants `manage policies` and `manage dynamic-groups` |
| `IAM_DYNAMIC_GROUP_BROAD_MATCH` | Dynamic groups with compartment-wide matching rules | `OCIGOAT_oke_workers_dg` uses `ALL {instance.compartment.id = '...'}` |

#### Networking Detector

Detects overly permissive security lists:

| Detector Rule | What It Detects | OCIGoat Violation |
|---|---|---|
| `VCN_SECURITY_LIST_SSH_OPEN` | Security lists allowing SSH (port 22) from `0.0.0.0/0` | `OCIGOAT_security_list` has SSH open to the world |
| `VCN_SECURITY_LIST_ALL_EGRESS` | Security lists allowing all egress to `0.0.0.0/0` | Both Module 1 and Module 2 security lists allow all egress |

### Step 4: Configure Responders

Responders automatically take action when Cloud Guard detects a problem.

#### Auto-Remediate Public Buckets

```bash
# Create a responder recipe that auto-remediate public buckets
oci cloud-guard responder-recipe create \
  --compartment-id $TENANCY_OCID \
  --display-name "ocigoat-bucket-remediation" \
  --source-responder-recipe-id <oci-configuration-detector-recipe-id>
```

**Via OCI Console:**

1. Navigate to **Cloud Guard → Responder Recipes**
2. Select **OCI Configuration Responder**
3. Enable the **Object Storage: Disable Public Access** responder
4. Set the execution mode to **Automatic** (not manual)
5. This will change bucket `access_type` from `ObjectRead` to `NoPublicAccess` when a public bucket is detected

#### Notify on Policy Violations

```bash
# Create a responder rule that sends notifications
oci cloud-guard responder-rule create \
  --responder-recipe-id <responder-recipe-id> \
  --compartment-id $TENANCY_OCID \
  --type NOTIFICATION \
  --display-name "policy-violation-alert"
```

**Via OCI Console:**

1. Create an OCI Notification topic: **Console → Developer Services → Notifications → Create Topic**
2. Create a subscription (email, Slack, or PagerDuty)
3. In Cloud Guard, configure the responder to publish to this topic
4. Set triggers for: IAM policy changes, new dynamic groups, policy statement modifications

---

## Detection Demo — Module 1

### How Cloud Guard Would Detect Module 1 Misconfigurations

#### 1. Public Object Storage Buckets ([[04-Sensitive Data Exposure]])

Cloud Guard's configuration detector identifies public buckets within minutes of creation:

**Problems raised:**

```
CRITICAL: Object Storage bucket "ocigoat-production-blog" has public access enabled (ObjectRead)
CRITICAL: Object Storage bucket "ocigoat-dev-blog" has public access enabled (ObjectReadWithoutList)
CRITICAL: Object Storage bucket "ocigoat-compute-temp" has public access enabled (ObjectRead)
```

**With auto-remediation responder enabled**, Cloud Guard would automatically set these to `NoPublicAccess`, preventing the SSH config leak, environment config exposure, and PAR exploitation paths.

#### 2. Over-Privileged IAM Policies ([[07-IAM Privilege Escalation]])

Cloud Guard flags dangerous policy statements:

```
HIGH: Policy "ocigoat-instance-policy" grants "manage policies" to dynamic group
HIGH: Policy "ocigoat-instance-policy" grants "manage dynamic-groups" to dynamic group
CRITICAL: Policy "ocigoat-functions-policy" grants "manage nosql-tables" to dynamic group without restriction
```

**Responder action:** Cloud Guard sends a notification to the security team, who can then apply least-privilege replacements (see [[OCI IAM Analyzer]]).

#### 3. Overly Permissive PAR ([[04-Sensitive Data Exposure]])

```
CRITICAL: Pre-Authenticated Request "ocigoat-dev-blog-full-access-par" has AnyObjectReadWrite access
HIGH: Pre-Authenticated Request "ocigoat-dev-blog-full-access-par" expires in 2035 (over 8 years)
```

**Responder action:** The auto-remediation responder would delete or restrict the PAR.

#### 4. Security List with SSH Open ([[07-IAM Privilege Escalation]])

```
HIGH: Security list "ocigoat-security-list" allows SSH (port 22) from 0.0.0.0/0
```

#### 5. Unencrypted Resources

```
MEDIUM: Object Storage bucket "ocigoat-production-blog" is not encrypted with customer-managed keys
MEDIUM: Object Storage bucket "ocigoat-dev-blog" is not encrypted with customer-managed keys
MEDIUM: Object Storage bucket "ocigoat-compute-temp" is not encrypted with customer-managed keys
```

---

## Detection Demo — Module 2

### How Cloud Guard Would Detect Module 2 Misconfigurations

#### 1. Wildcard Dynamic Group Policy ([[04-IAM Privilege Escalation]])

```
CRITICAL: Policy "ocigoat-oke-policy" grants "manage all-resources" — this is a wildcard permission
CRITICAL: Dynamic group "ocigoat-oke-workers-dg" matches ALL instances in compartment (overly broad)
```

This would immediately flag that the OKE worker node dynamic group is over-privileged, preventing the container breakout → IAM escalation chain.

#### 2. Public Container Repository

```
HIGH: Container repository "ocigoat/hr-payroll" is publicly accessible
```

#### 3. Security List Misconfigurations

```
HIGH: Security list "bastion-sl" allows SSH (port 22) from 0.0.0.0/0
MEDIUM: Security list "oke-worker-sl" allows all protocols from VCN CIDR (overly broad)
```

#### 4. Unencrypted Buckets

```
MEDIUM: Object Storage bucket "ocigoat-m2-hr-backups" is not encrypted with customer-managed keys
MEDIUM: Object Storage bucket "ocigoat-m2-hr-uploads" is not encrypted with customer-managed keys
```

#### 5. Overly Permissive PAR

```
CRITICAL: Pre-Authenticated Request "ocigoat-backups-read-par" provides ObjectRead access with expiry in 2035
```

---

## Mitigation

### Cloud Guard Auto-Remediation Actions

| Problem | Auto-Remediation |
|---|---|
| Public bucket detected | Change `access_type` to `NoPublicAccess` |
| Over-permissioned PAR detected | Delete the PAR or restrict to specific object with short expiry |
| Over-privileged IAM policy detected | Notify security team (manual review required) |
| Security list allows SSH from `0.0.0.0/0` | Notify security team; optionally restrict to bastion CIDR |
| Broad dynamic group matching rule | Notify security team; recommend instance-specific rules |
| Unencrypted bucket detected | Notify security team; recommend enabling OCI Vault encryption |

### Recommended Cloud Guard Configuration

```bash
# Create a managed list for trusted IP ranges
oci cloud-guard managed-list create \
  --compartment-id $TENANCY_OCID \
  --display-name "trusted-ssh-sources" \
  --list-type CIDR \
  --source "10.0.0.0/8"

# Create a security recipe that blocks public access
oci cloud-guard security-recipe create \
  --compartment-id $TENANCY_OCID \
  --display-name "ocigoat-security-recipe"
```

---

## Verification

### Verify Cloud Guard Is Active

```bash
# Check Cloud Guard configuration status
oci cloud-guard configuration get

# List all problems detected
oci cloud-guard problem list \
  --compartment-id $TENANCY_OCID \
  --lifecycle-state ACTIVE

# List all problems by severity
oci cloud-guard problem list \
  --compartment-id $TENANCY_OCID \
  --lifecycle-state ACTIVE \
  --severity CRITICAL
```

### Verify Responders Are Working

```bash
# List responder executions
oci cloud-guard responder-execution list \
  --compartment-id $TENANCY_OCID

# Check a specific responder execution
oci cloud-guard responder-execution get \
  --responder-execution-id <execution-id>
```

### Generate a Security Score

```bash
# Get the security score for the compartment (via Cloud Guard UI or API)
# Note: Security scores are primarily available in the OCI Console under Cloud Guard
# Use the problems list to programmatically assess posture
oci cloud-guard problem list \
  --compartment-id $TENANCY_OCID \
  --lifecycle-state ACTIVE \
  --limit 500 \
  --query '[*].{risk: riskLevel, name: name}'
```

---

## CLI Commands Quick Reference

| Command | Purpose |
|---|---|
| `oci cloud-guard configuration create` | Enable Cloud Guard |
| `oci cloud-guard target create` | Create a monitoring target |
| `oci cloud-guard problem list` | List detected security problems |
| `oci cloud-guard detector-recipe list` | List available detector recipes |
| `oci cloud-guard responder-recipe list` | List available responder recipes |
| `oci cloud-guard responder-execution list` | List responder actions taken |
| `oci cloud-guard problem list` | List detected security problems and assess posture |
