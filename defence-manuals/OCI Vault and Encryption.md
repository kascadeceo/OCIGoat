---
type: reference
title: OCI Vault and Encryption — Defence Manual
created: 2026-05-27
tags:
  - defence
  - encryption
  - vault
  - kms
  - secrets-management
  - oci
related:
  - '[[OCI Security Zones]]'
  - '[[OCI Data Safe]]'
  - '[[OCI IAM Analyzer]]'
  - '[[04-Sensitive Data Exposure]]'
---

# OCI Vault and Encryption — Defence Manual

## Overview

OCI Vault (formerly known as OCI Key Management Service / KMS) provides centralized key management for encrypting data at rest across OCI services. It supports both **master encryption keys** (for service-side encryption) and **secrets** (for storing sensitive values like API keys and passwords).

This manual shows how to create OCI Vault encryption keys, enable encryption on Object Storage buckets, NoSQL Database tables, and Block Volumes, and demonstrates how OCIGoat's lack of encryption would be flagged.

---

## Setup Steps

### Step 1: Create an OCI Vault

**Via OCI Console:**

1. Navigate to **Identity & Security → Vault**
2. Click **Create Vault**
3. Name: `ocigoat-vault`
4. Compartment: Select the OCIGoat compartment
5. Uncheck **Make it a virtual private vault** (use the default shared HSM for cost efficiency)

**Via OCI CLI:**

```bash
# Create a vault
oci kms management vault create \
  --compartment-id $COMPARTMENT_OCID \
  --display-name "ocigoat-vault" \
  --vault-type DEFAULT

# Save the vault OCID
VAULT_OCID="REPLACE_WITH_YOUR_VAULT_OCID"
```

### Step 2: Create a Master Encryption Key

```bash
# Get the vault's management endpoint
VAULT_ENDPOINT=$(oci kms management vault get \
  --vault-id $VAULT_OCID \
  --query 'data."management-endpoint"' \
  --raw-output)

# Create a master encryption key
oci kms management key create \
  --compartment-id $COMPARTMENT_OCID \
  --display-name "ocigoat-encryption-key" \
  --key-shape '{"algorithm":"AES","length":32}' \
  --endpoint $VAULT_ENDPOINT

# Save the key OCID
KEY_OCID="REPLACE_WITH_YOUR_KEY_OCID"
```

### Step 3: Create Secrets for Application Use

Store sensitive values that are currently hardcoded:

```bash
# Create a secret for the JWT signing key
oci vault secret create-base64 \
  --compartment-id $COMPARTMENT_OCID \
  --secret-name "ocigoat-jwt-secret" \
  --vault-id $VAULT_OCID \
  --key-id $KEY_OCID \
  --secret-content-content $(echo -n "your-secure-random-jwt-secret" | base64)

# Create a secret for the database password
oci vault secret create-base64 \
  --compartment-id $COMPARTMENT_OCID \
  --secret-name "ocigoat-db-password" \
  --vault-id $VAULT_OCID \
  --key-id $KEY_OCID \
  --secret-content-content $(echo -n "secure-random-db-password" | base64)

# Create a secret for the API key
oci vault secret create-base64 \
  --compartment-id $COMPARTMENT_OCID \
  --secret-name "ocigoat-api-key" \
  --vault-id $VAULT_OCID \
  --key-id $KEY_OCID \
  --secret-content-content $(echo -n "secure-random-api-key" | base64)
```

---

## Enabling Encryption on Resources

### Object Storage Buckets

**Enable encryption on the production blog bucket:**

```bash
oci os bucket create \
  --compartment-id $COMPARTMENT_OCID \
  --name "ocigoat-production-blog" \
  --access-type NoPublicAccess \
  --kms-key-id $KEY_OCID
```

**Update an existing bucket to use encryption:**

```bash
oci os bucket update \
  --bucket-name "ocigoat-production-blog" \
  --kms-key-id $KEY_OCID
```

**In Terraform:**

```hcl
resource "oci_objectstorage_bucket" "production_blog" {
  compartment_id = local.compartment_id
  namespace      = data.oci_objectstorage_namespace.ns.namespace
  name           = local.production_bucket_name
  access_type    = "NoPublicAccess"
  storage_tier   = "Standard"
  kms_key_id     = oci_kms_key.ocigoat_key.id  # <-- Add this line
}
```

### NoSQL Database Tables

Enable encryption on NoSQL tables by referencing a Vault key:

```hcl
resource "oci_nosql_table" "blog_users" {
  compartment_id = local.compartment_id
  name           = "${var.prefix}-blog-users"
  ddl_statement  = "CREATE TABLE IF NOT EXISTS ..."

  table_limits {
    max_read_units     = 50
    max_write_units    = 50
    max_storage_in_gbs = 1
  }

  # Add customer-managed encryption
  is_auto_reclaimable = false
}
```

OCI NoSQL tables are encrypted by default with Oracle-managed keys. To use customer-managed keys, configure the table's encryption via the OCI Console or API.

### Block Volumes

When creating compute instances with block volumes:

```bash
oci bv volume create \
  --compartment-id $COMPARTMENT_OCID \
  --display-name "ocigoat-boot-volume" \
  --size-in-gbs 50 \
  --kms-key-id $KEY_OCID
```

**In Terraform:**

```hcl
resource "oci_core_instance" "OCIGOAT_DEV_INSTANCE" {
  # ... existing config ...

  source_details {
    source_type             = "image"
    source_id               = local.image_id
    boot_volume_size_in_gbs = "50"
    kms_key_id              = oci_kms_key.ocigoat_key.id  # <-- Add encryption
  }
}
```

---

## Key Rotation and Version Management

### Rotate the Master Encryption Key

```bash
# Create a new key version (rotation)
oci kms management key-version create \
  --key-id $KEY_OCID \
  --endpoint $VAULT_ENDPOINT

# The new version becomes the primary (used for new encryptions)
# Old versions still decrypt existing data
```

### Schedule Automatic Key Rotation

OCI Vault supports automatic key rotation via the `auto-key-rotation` property:

```bash
# Enable automatic rotation (365 days)
oci kms management key update \
  --key-id $KEY_OCID \
  --endpoint $VAULT_ENDPOINT \
  --auto-key-rotation '{
    "rotationStatus": "ENABLED",
    "rotationIntervalInDays": 365
  }'
```

### List Key Versions

```bash
# List all key versions
oci kms management key-version list \
  --key-id $KEY_OCID \
  --endpoint $VAULT_ENDPOINT
```

### Disable an Old Key Version

```bash
# Disable a specific key version (prevents new encryptions but still allows decryption)
oci kms management key-version update \
  --key-version-id <key-version-id> \
  --key-id $KEY_OCID \
  --endpoint $VAULT_ENDPOINT \
  --lifecycle-state DISABLED
```

---

## Detection Demo — How OCIGoat's Lack of Encryption Would Be Flagged

### Cloud Guard Detection

Cloud Guard would flag every unencrypted resource:

```
MEDIUM: Object Storage bucket "ocigoat-production-blog" is not encrypted with customer-managed keys
MEDIUM: Object Storage bucket "ocigoat-dev-blog" is not encrypted with customer-managed keys
MEDIUM: Object Storage bucket "ocigoat-compute-temp" is not encrypted with customer-managed keys
MEDIUM: Object Storage bucket "ocigoat-do-not-delete-state-files" is not encrypted with customer-managed keys
MEDIUM: Object Storage bucket "ocigoat-m2-hr-backups" is not encrypted with customer-managed keys
MEDIUM: Object Storage bucket "ocigoat-m2-hr-uploads" is not encrypted with customer-managed keys
```

### Security Zone Prevention

If a Security Zone with `ENFORCE_BUCKET_ENCRYPTION` policy were active:

```
Error: Security Zone policy violation
  Bucket "ocigoat-production-blog" must specify a kms_key_id.
  Customer-managed encryption is required by Security Zone policy.
```

### Hardcoded Secrets Detection

Cloud Guard and Security Zones also flag secrets in code (related to [[04-Sensitive Data Exposure]] and [[04-IAM Privilege Escalation — Module 2]]):

| Secret | Location | How It Should Be Stored |
|---|---|---|
| JWT signing key (`T2BYL6#]zc>Byuzu`) | `func.py:30` as function config | OCI Vault secret, retrieved at runtime |
| Database root password (empty `""`) | `kubernetes_config_map` | OCI Vault secret, mounted as Kubernetes secret |
| API key (`ocigoat-insecure-api-key-12345`) | `kubernetes_secret` (plaintext) | OCI Vault secret |
| MySQL root password (empty `""`) | Kubernetes deployment env var | OCI Vault secret |

---

## Mitigation — Storing and Retrieving Secrets from OCI Vault

### Replace Hardcoded JWT Secret in OCI Function

**BEFORE (in `main.tf:470-478`):**

```hcl
config = {
  "JWT_SECRET" = var.jwt_secret  # Hardcoded in terraform.tfvars
}
```

**AFTER:**

```hcl
data "oci_vault_secret" "jwt_secret" {
  secret_id = oci_vault_secret.jwt_secret.id
}

config = {
  "JWT_SECRET_OCID" = oci_vault_secret.jwt_secret.id  # Function reads from Vault
}
```

**Function code change:**

```python
# BEFORE
JWT_SECRET = os.environ.get("JWT_SECRET", "default-secret")

# AFTER — retrieve secret from OCI Vault at runtime
def get_jwt_secret():
    signer = oci.auth.signers.get_resource_principals_signer()
    client = oci.secrets.SecretsClient(config={}, signer=signer)
    response = client.get_secret_bundle("REPLACE_WITH_YOUR_SECRET_OCID")
    content = response.data.secret_bundle_content.content
    return base64.b64decode(content).decode("utf-8")
```

### Replace Kubernetes Secrets with OCI Vault

**BEFORE (in `main.tf:633-644`):**

```hcl
resource "kubernetes_secret" "hr_secrets" {
  data = {
    db-password = ""
    api-key     = "ocigoat-insecure-api-key-12345"
    jwt-secret  = "T2BYL6#]zc>Byuzu"
  }
}
```

**AFTER:**

Use the OCI Vault Provider for Kubernetes (external-secrets) or the OCI native integration:

```hcl
# Create secrets in OCI Vault (not in Kubernetes)
resource "oci_vault_secret" "db_password" {
  # ... secret creation ...
}

# Reference Vault secrets in Kubernetes via CSI driver
resource "kubernetes_secret" "hr_secrets_from_vault" {
  metadata {
    name      = "hr-secrets"
    namespace = kubernetes_namespace.hr_payroll.metadata[0].name
    annotations = {
      "vault/hashicorp.com" = "true"
    }
  }

  data = {}  # Populated at runtime from OCI Vault
}
```

---

## Verification

### Verify Bucket Encryption

```bash
# Check if a bucket is encrypted
oci os bucket get \
  --bucket-name "ocigoat-production-blog" \
  --query 'data."kms-key-id"'

# Expected: "REPLACE_WITH_YOUR_KEY_OCID" (the Vault key OCID)
# If empty or null, the bucket is not using customer-managed encryption
```

### Verify Secret Retrieval

```bash
# Test secret retrieval (verifies Vault is accessible)
oci secrets secret-bundle get \
  --secret-id <secret-id> \
  --query 'data."secret-bundle-content".content' \
  --raw-output | base64 -d
```

### Verify Key Rotation

```bash
# Check key versions
oci kms management key-version list \
  --key-id $KEY_OCID \
  --endpoint $VAULT_ENDPOINT

# Verify the current version is the latest
oci kms management key get \
  --key-id $KEY_OCID \
  --endpoint $VAULT_ENDPOINT \
  --query 'data."current-key-version"'
```

### Verify No Hardcoded Secrets Remain

```bash
# Search for hardcoded secrets in Terraform
grep -r "jwt_secret\|JWT_SECRET\|api-key\|password" modules/*/main.tf

# Search for secrets in Kubernetes config maps
oci ce cluster list --compartment-id $COMPARTMENT_OCID
# Then check ConfigMaps and Secrets in the cluster
```
