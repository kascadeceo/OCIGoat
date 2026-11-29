---
type: reference
title: OCI Audit Log — Defence Manual
created: 2026-05-27
tags:
  - defence
  - audit-log
  - monitoring
  - detection
  - forensics
  - oci
related:
  - '[[OCI Cloud Guard]]'
  - '[[OCI WAF]]'
  - '[[OCI IAM Analyzer]]'
  - '[[04-Sensitive Data Exposure]]'
  - '[[07-IAM Privilege Escalation]]'
  - '[[04-IAM Privilege Escalation — Module 2]]'
---

# OCI Audit Log — Defence Manual

## Overview

OCI Audit Log automatically records all API operations performed in the tenancy. Every OCI API call — creating resources, modifying policies, accessing Object Storage, updating functions — is logged with full details including the requester, timestamp, IP address, and request/response data.

This manual shows how to query OCI Audit Log for suspicious activity, set up alarms on security events, and demonstrates how the Module 1 and Module 2 attack paths would be visible in the audit trail.

---

## Setup Steps

### Step 1: Understand Audit Log Structure

OCI Audit Log entries contain:

| Field | Description |
|---|---|
| `eventTime` | ISO 8601 timestamp of the API call |
| `eventName` | The OCI API operation (e.g., `CreatePolicy`, `GetObject`) |
| `source` | The service that generated the event (e.g., `identity`, `objectstorage`) |
| `principalName` | The user or dynamic group that made the call |
| `request` | Full request details including parameters |
| `response` | Full response including status code and payload |
| `clientIp` | Source IP address of the API call |

Audit logs are retained for 365 days by default.

### Step 2: Configure Audit Log Retention

```bash
# Check current retention settings
oci audit event list \
  --compartment-id $COMPARTMENT_OCID \
  --start-time "$(date -u -d '1 hour ago' +'%Y-%m-%dT%H:%M:%SZ')" \
  --end-time "$(date -u +'%Y-%m-%dT%H:%M:%SZ')" \
  --limit 1

# Audit logs are automatically enabled for all compartments
# Retention is 365 days (not configurable)
```

---

## Querying Audit Logs

### Basic Audit Log Queries

```bash
# List all audit events in the last hour
oci audit event list \
  --compartment-id $COMPARTMENT_OCID \
  --start-time "$(date -u -d '1 hour ago' +'%Y-%m-%dT%H:%M:%SZ')" \
  --end-time "$(date -u +'%Y-%m-%dT%H:%M:%SZ')"

# Search for specific event types
oci audit event list \
  --compartment-id $COMPARTMENT_OCID \
  --start-time "2026-05-27T00:00:00Z" \
  --end-time "2026-05-27T23:59:59Z" \
  --query 'data[?eventName==`CreatePolicy`]'
```

### Search for Policy Changes

```bash
# All IAM policy changes
oci audit event list \
  --compartment-id $COMPARTMENT_OCID \
  --start-time "2026-05-27T00:00:00Z" \
  --end-time "2026-05-27T23:59:59Z" \
  --query 'data[?eventName==`CreatePolicy` || eventName==`UpdatePolicy` || eventName==`DeletePolicy`]'

# Dynamic group changes
oci audit event list \
  --compartment-id $TENANCY_OCID \
  --start-time "2026-05-27T00:00:00Z" \
  --end-time "2026-05-27T23:59:59Z" \
  --query 'data[?eventName==`CreateDynamicGroup` || eventName==`UpdateDynamicGroup`]'
```

### Search for Pre-Authenticated Request (PAR) Activity

```bash
# All PAR-related events
oci audit event list \
  --compartment-id $COMPARTMENT_OCID \
  --start-time "2026-05-27T00:00:00Z" \
  --end-time "2026-05-27T23:59:59Z" \
  --query 'data[?contains(eventName, `Preauth`) || contains(eventName, `PAR`)]'

# Object Storage access events
oci audit event list \
  --compartment-id $COMPARTMENT_OCID \
  --start-time "2026-05-27T00:00:00Z" \
  --end-time "2026-05-27T23:59:59Z" \
  --query 'data[?source==`objectstorage`]'
```

### Search for Function Updates

```bash
# OCI Function create/update events
oci audit event list \
  --compartment-id $COMPARTMENT_OCID \
  --start-time "2026-05-27T00:00:00Z" \
  --end-time "2026-05-27T23:59:59Z" \
  --query 'data[?contains(eventName, `Function`)]'
```

### Search for Compute Instance Access

```bash
# Instance-related events
oci audit event list \
  --compartment-id $COMPARTMENT_OCID \
  --start-time "2026-05-27T00:00:00Z" \
  --end-time "2026-05-27T23:59:59Z" \
  --query 'data[?source==`compute` && (eventName==`LaunchInstance` || eventName==`InstanceAction`)]'
```

---

## Setting Up Alarms on Audit Events

### Alarm 1: Policy Creation or Modification

Create an OCI Alarm that triggers when IAM policies are created or modified:

**Via OCI Console:**

1. Navigate to **OCI Console → Observability & Management → Alarm Definitions**
2. Click **Create Alarm**
3. Configure:

| Field | Value |
|---|---|
| Name | `ocigoat-policy-change-alert` |
| Metric | `AuditEventCount` |
| Namespace | `oci_audit` |
| Dimension | `eventName = CreatePolicy` OR `eventName = UpdatePolicy` |
| Threshold | > 0 |
| Notification | Email or PagerDuty |

**Via OCI CLI:**

```bash
oci monitoring alarm create \
  --compartment-id $COMPARTMENT_OCID \
  --display-name "ocigoat-policy-change-alert" \
  --metric-compartment-id $COMPARTMENT_OCID \
  --namespace "oci_audit" \
  --metric-name "AuditEventCount" \
  --threshold 0 \
  --operator "GT" \
  --resolution "1m" \
  --pending-duration "1m" \
  --body "ALERT: IAM policy created or modified in OCIGoat compartment. Investigate immediately." \
  --notification-topic-id <topic-id>
```

### Alarm 2: Public Bucket Access or PAR Creation

```bash
oci monitoring alarm create \
  --compartment-id $COMPARTMENT_OCID \
  --display-name "ocigoat-bucket-public-access-alert" \
  --metric-compartment-id $COMPARTMENT_OCID \
  --namespace "oci_audit" \
  --metric-name "AuditEventCount" \
  --threshold 0 \
  --operator "GT" \
  --body "ALERT: Object Storage bucket public access changed or PAR created in OCIGoat compartment."
```

### Alarm 3: Function Code Update

```bash
oci monitoring alarm create \
  --compartment-id $COMPARTMENT_OCID \
  --display-name "ocigoat-function-update-alert" \
  --metric-compartment-id $COMPARTMENT_OCID \
  --namespace "oci_audit" \
  --metric-name "AuditEventCount" \
  --threshold 0 \
  --operator "GT" \
  --body "ALERT: OCI Function code updated in OCIGoat compartment. Verify this was an authorized deployment."
```

### Alarm 4: Instance Principal Token Usage from Unexpected Source

```bash
oci monitoring alarm create \
  --compartment-id $COMPARTMENT_OCID \
  --display-name "ocigoat-instance-principal-abuse" \
  --metric-compartment-id $COMPARTMENT_OCID \
  --namespace "oci_audit" \
  --metric-name "AuditEventCount" \
  --threshold 0 \
  --operator "GT" \
  --body "ALERT: Instance principal used to modify IAM policies or dynamic groups. This indicates potential compromise."
```

---

## Detection Demo — Module 1

### How Audit Logs Would Reveal Module 1 Attack Paths

#### Attack 1: Data Exposure via `/dump` Endpoint

The `/dump` endpoint reads from NoSQL tables (relates to [[04-Sensitive Data Exposure]]). The function uses resource principal authentication, which appears in the audit log:

```json
{
  "eventTime": "2026-05-27T14:25:00Z",
  "eventName": "QueryRows",
  "source": "nosql",
  "principalName": "REPLACE_WITH_YOUR_FNFUNCTION_OCID/blog-application-api",
  "compartmentName": "ocigoat-compartment",
  "request": {
    "parameters": {
      "tableName": "ocigoat-blog-users",
      "statement": "SELECT * FROM ocigoat-blog-users"
    }
  },
  "response": {
    "status": "200",
    "responseTime": "2026-05-27T14:25:01Z"
  },
  "clientIp": "10.0.0.5"
}
```

**Suspicious indicators:**
- Full table scan (`SELECT *`) on the users table
- Multiple rapid queries from the same function (enumeration pattern)
- API Gateway public IP as source

#### Attack 2: Object Storage Access via Public Bucket

Related to [[04-Sensitive Data Exposure]]:

```json
{
  "eventTime": "2026-05-27T14:20:00Z",
  "eventName": "GetObject",
  "source": "objectstorage",
  "principalName": "anonymous",
  "request": {
    "parameters": {
      "bucketName": "ocigoat-dev-blog",
      "objectName": "shared/files/.ssh/config.txt"
    }
  },
  "clientIp": "203.0.113.50"
}
```

**Suspicious indicators:**
- `principalName: "anonymous"` — public access
- Object path `.ssh/config.txt` — sensitive file
- External IP address (not from VCN CIDR)

#### Attack 3: PAR Creation and Usage

```json
{
  "eventTime": "2026-05-27T14:15:00Z",
  "eventName": "CreatePreauthenticatedRequest",
  "source": "objectstorage",
  "principalName": "REPLACE_WITH_YOUR_FNFUNCTION_OCID/blog-application-api",
  "request": {
    "parameters": {
      "bucketName": "ocigoat-dev-blog",
      "accessType": "AnyObjectReadWrite",
      "timeExpires": "2035-01-01T00:00:00Z"
    }
  }
}
```

**Suspicious indicators:**
- `AnyObjectReadWrite` — full read-write access
- Expiry in 2035 — nearly 10 years validity
- Function creating a PAR (not typical for a blog API)

#### Attack 4: IAM Policy Modification (Privilege Escalation)

Related to [[07-IAM Privilege Escalation]] and [[04-IAM Privilege Escalation — Module 2]]:

```json
{
  "eventTime": "2026-05-27T14:35:00Z",
  "eventName": "CreatePolicy",
  "source": "identity",
  "principalName": "REPLACE_WITH_YOUR_INSTANCE_OCID/instance-principal",
  "request": {
    "parameters": {
      "name": "attacker-full-access",
      "statements": ["Allow any-user to manage all-resources in compartment id ..."]
    }
  }
}
```

**Suspicious indicators:**
- Instance principal creating an IAM policy
- Policy grants `manage all-resources` to `any-user`
- Instance principal is from the compromised dev instance

---

## Detection Demo — Module 2

### How Audit Logs Would Reveal Module 2 Attack Paths

#### Attack 1: Object Access via PAR

```json
{
  "eventTime": "2026-05-27T15:10:00Z",
  "eventName": "GetObject",
  "source": "objectstorage",
  "principalName": "anonymous",
  "request": {
    "parameters": {
      "bucketName": "ocigoat-m2-hr-backups",
      "objectName": "db-backups/hr_payroll_dump.sql"
    }
  },
  "clientIp": "203.0.113.50"
}
```

**Suspicious indicators:**
- Anonymous access to database backup file
- Object name contains "dump" — database backup
- External IP address

#### Attack 2: Instance Principal Listing Buckets

```json
{
  "eventTime": "2026-05-27T15:15:00Z",
  "eventName": "ListBuckets",
  "source": "objectstorage",
  "principalName": "REPLACE_WITH_YOUR_INSTANCE_OCID/instance-principal",
  "clientIp": "10.0.1.5"
}
```

**Suspicious indicators:**
- OKE worker node instance principal accessing Object Storage
- Worker nodes should not directly access buckets (only the application should)

#### Attack 3: Policy Creation from OKE Worker Node

```json
{
  "eventTime": "2026-05-27T15:20:00Z",
  "eventName": "CreatePolicy",
  "source": "identity",
  "principalName": "REPLACE_WITH_YOUR_INSTANCE_OCID/instance-principal",
  "request": {
    "parameters": {
      "name": "attacker-backdoor-policy",
      "statements": ["Allow dynamic-group ... to manage all-resources ..."]
    }
  }
}
```

**Suspicious indicators:**
- Instance principal creating IAM policies (should never happen)
- `manage all-resources` in policy statements
- Request originates from an OKE worker node

#### Attack 4: Container Registry Access

```json
{
  "eventTime": "2026-05-27T15:05:00Z",
  "eventName": "GetContainerRepository",
  "source": "artifacts",
  "principalName": "anonymous",
  "request": {
    "parameters": {
      "repositoryName": "ocigoat/hr-payroll"
    }
  }
}
```

**Suspicious indicators:**
- Anonymous access to a container repository
- Repository contains the HR application image

---

## Mitigation

### Automated Response to Audit Events

Configure **OCI Functions** or **OCI Events** to automatically respond to suspicious audit events:

**Event Rule: Block policy creation from instances**

1. Navigate to **OCI Console → Observability & Management → Events**
2. Create a rule:

```json
{
  "displayName": "block-instance-policy-creation",
  "condition": {
    "eventType": ["com.oraclecloud.identity.CreatePolicy"],
    "data": {
      "identity": {
        "principalName": {"pattern": "instance-principal"}
      }
    }
  },
  "actions": [
    {
      "actionType": "FAAS",
      "functionId": "<response-function-id>",
      "description": "Trigger security response when instance principal creates a policy"
    }
  ]
}
```

### Forensic Investigation Queries

```bash
# Full timeline of all events in the OCIGoat compartment for a specific time range
oci audit event list \
  --compartment-id $COMPARTMENT_OCID \
  --start-time "2026-05-27T14:00:00Z" \
  --end-time "2026-05-27T16:00:00Z" \
  --all | jq -r '.data[] | "\(.eventTime) | \(.source) | \(.eventName) | \(.principalName) | \(.clientIp)"'

# Find all events from a specific IP (attacker)
oci audit event list \
  --compartment-id $COMPARTMENT_OCID \
  --start-time "2026-05-27T00:00:00Z" \
  --end-time "2026-05-27T23:59:59Z" \
  --query 'data[?clientIp==`203.0.113.50`]'
```

---

## Verification

### Verify Audit Logging Is Active

```bash
# Verify audit logging by performing an action and checking
oci iam compartment get \
  --compartment-id $COMPARTMENT_OCID

# Immediately query the audit log for this event
oci audit event list \
  --compartment-id $COMPARTMENT_OCID \
  --start-time "$(date -u -d '5 minutes ago' +'%Y-%m-%dT%H:%M:%SZ')" \
  --end-time "$(date -u +'%Y-%m-%dT%H:%M:%SZ')" \
  --query 'data[?eventName==`GetCompartment`]'
```

### Verify Alarms Are Configured

```bash
# List all alarms
oci monitoring alarm list \
  --compartment-id $COMPARTMENT_OCID

# Check alarm status
oci monitoring alarm get \
  --alarm-id <alarm-id>
```

### Verify Notification Works

```bash
# Test the notification topic
oci ons message publish \
  --topic-id <topic-id> \
  --title "TEST: OCIGoat Security Alert" \
  --body "This is a test notification from the OCIGoat audit monitoring system."
```
