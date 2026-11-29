---
type: reference
title: OCI Data Safe — Defence Manual
created: 2026-05-27
tags:
  - defence
  - data-safe
  - database-security
  - data-masking
  - sql-injection-detection
  - oci
related:
  - '[[OCI WAF]]'
  - '[[OCI Vault and Encryption]]'
  - '[[OCI Audit Log]]'
---

# OCI Data Safe — Defence Manual

## Overview

OCI Data Safe is a unified security platform for Oracle databases that provides **Security Assessment**, **Data Discovery and Masking**, **Activity Auditing**, and **User Assessment**. For OCIGoat's MySQL database running on OKE, this manual demonstrates the equivalent security controls using OCI Data Safe for Oracle databases and MySQL-compatible alternatives.

> **Note:** OCI Data Safe natively supports Oracle Database and MySQL HeatWave. For self-managed MySQL on OKE, similar protections are achieved through MySQL Enterprise security features, OCI WAF for SQL injection blocking, and application-level controls.

---

## Setup Steps

### Step 1: Register the MySQL Database with OCI Data Safe

If using MySQL HeatWave (OCI's managed MySQL service), registration is automatic. For self-managed MySQL on OKE:

**Via OCI Console:**

1. Navigate to **OCI Console → Oracle Database → Data Safe**
2. Click **Register Target Database**
3. Select **MySQL Database**
4. Provide connection details:
   - Host: The internal MySQL service IP or hostname
   - Port: 3306
   - Database: `hr_payroll`
   - Credentials: Read-only service account for Data Safe

**Via OCI CLI:**

```bash
# Register an on-premises / self-managed database with Data Safe
oci data-safe target-database create \
  --compartment-id $COMPARTMENT_OCID \
  --display-name "ocigoat-hr-payroll" \
  --database-type MYSQL \
  --connection-info '{
    "hostName": "mysql-service.hr-payroll.svc.cluster.local",
    "port": 3306,
    "databaseName": "hr_payroll"
  }'
```

### Step 2: Configure Data Discovery

Identify sensitive columns in the HR Payroll database:

**Via OCI Console:**

1. Navigate to **Data Safe → Data Discovery**
2. Create a **Sensitive Type** for each data category:
   - **PII:** SSN, full name, email, phone number
   - **Financial:** Bank account number, salary, tax information
   - **Credentials:** Password, password hash
3. Run **Data Discovery** against the `hr_payroll` database

**Expected sensitive columns discovered:**

| Table | Column | Sensitive Type | Classification |
|---|---|---|---|
| `employees` | `ssn` | PII — Government ID | HIGH |
| `employees` | `bank_account` | Financial — Bank Account | HIGH |
| `employees` | `salary` | Financial — Compensation | MEDIUM |
| `employees` | `email` | PII — Email Address | MEDIUM |
| `employees` | `phone` | PII — Phone Number | LOW |
| `users` | `password` | Credentials | CRITICAL |
| `payslips` | `gross_pay` | Financial | MEDIUM |
| `payslips` | `tax` | Financial | LOW |
| `payslips` | `net_pay` | Financial | MEDIUM |
| `reimbursements` | `amount` | Financial | LOW |

### Step 3: Configure Data Masking

Mask sensitive columns for non-production access:

**Via OCI Console:**

1. Navigate to **Data Safe → Data Masking**
2. Create a **Masking Policy** based on the discovery results
3. Configure masking formats:

| Column | Masking Format | Example |
|---|---|---|
| `ssn` | Fixed: `XXX-XX-XXXX` | `123-45-6789` → `XXX-XX-XXXX` |
| `bank_account` | Substitute: Random IBAN | `US98BOFA123456789012` → `US00RAND000000000000` |
| `salary` | Random Number (±20%) | `125000` → `118000` |
| `password` | Fixed: `[REDACTED]` | `admin123` → `[REDACTED]` |
| `email` | Preserve format, randomize | `john@company.com` → `user8472@example.com` |

**Via OCI CLI:**

```bash
# Create a masking policy
oci data-safe masking-policy create \
  --compartment-id $COMPARTMENT_OCID \
  --display-name "ocigoat-hr-masking-policy" \
  --target-id <target-database-id>

# Execute the masking (creates a masking work request)
oci data-safe masking-policy change-compartment \
  --masking-policy-id <masking-policy-id> \
  --compartment-id $COMPARTMENT_OCID
# Note: Masking execution is triggered from the OCI Console under Data Safe → Data Masking
```

### Step 4: Configure Activity Auditing

Enable Activity Auditing to detect SQL injection patterns and suspicious queries:

**Via OCI Console:**

1. Navigate to **Data Safe → Activity Auditing**
2. Enable **Audit Collection** on the target database
3. Configure **Audit Policies** to capture:
   - All DML statements (INSERT, UPDATE, DELETE)
   - All DDL statements (CREATE, ALTER, DROP)
   - Failed login attempts
   - Privilege escalation (GRANT, REVOKE)
   - SQL injection patterns

**SQL Injection Detection Patterns:**

```sql
-- Activity Auditing flags these patterns:
-- 1. OR-based tautologies (authentication bypass)
WHERE username='' OR 1=1 --

-- 2. UNION-based data extraction
SELECT ... UNION SELECT ssen, bank_account FROM employees --

-- 3. Comment-based injection
WHERE username='admin' --'

-- 4. Stacked queries
SELECT * FROM users; DROP TABLE employees; --
```

### Step 5: Configure Security Assessment

Run a security assessment to find database misconfigurations:

**Via OCI Console:**

1. Navigate to **Data Safe → Security Assessment**
2. Click **Assess Now**
3. Review the assessment report

**Expected findings for OCIGoat's MySQL database:**

| Finding | Severity | Description |
|---|---|---|
| Empty root password | CRITICAL | `MYSQL_ROOT_PASSWORD=""` — no authentication on root |
| Plaintext passwords | CRITICAL | User passwords stored as plaintext (`admin123`, `hr123456`) |
| No encryption at rest | HIGH | Database files not encrypted with customer-managed keys |
| Privileged container | HIGH | MySQL pod runs without security restrictions |
| Excessive privileges | HIGH | Application uses root account instead of limited user |
| No audit logging | MEDIUM | MySQL general_log not enabled for activity tracking |
| No network segmentation | MEDIUM | Database reachable from all pods in namespace |

---

## Detection Demo — Module 2 SQL Injection

### How Data Safe Activity Auditing Would Detect SQL Injection Attacks

#### Alert 1: Authentication Bypass Detection

**Attack:** `username=' OR 1=1 --` (from [[01-SQL Injection — Module 2]])

**Activity Auditing log:**

```
ALERT: SQL Injection pattern detected
  Timestamp: 2026-05-27T14:30:00Z
  Database: hr_payroll
  User: root
  Client IP: 10.0.0.5 (OKE pod network)
  SQL Text: SELECT * FROM users WHERE username='' OR 1=1 --' AND password='anything'
  Pattern Match: OR-based tautology (authentication bypass)
  Severity: CRITICAL
  Action: Alert triggered, session logged
```

#### Alert 2: UNION-Based Data Extraction

**Attack:** `UNION SELECT 1,2,3,ssn,bank_account,6,7,8,9,10,11,12 FROM employees`

**Activity Auditing log:**

```
ALERT: Sensitive data access via SQL injection
  Timestamp: 2026-05-27T14:32:00Z
  Database: hr_payroll
  User: root
  SQL Text: ... UNION SELECT 1,2,3,ssn,bank_account,...
  Pattern Match: UNION-based injection targeting sensitive columns (SSN, bank_account)
  Severity: CRITICAL
  Sensitive Columns Accessed: ssn, bank_account
  Action: Alert triggered, session flagged for investigation
```

#### Alert 3: Admin Login Without Password

**Attack:** `username='admin' --`

**Activity Auditing log:**

```
ALERT: Suspicious authentication
  Timestamp: 2026-05-27T14:28:00Z
  Database: hr_payroll
  SQL Text: SELECT * FROM users WHERE username='admin' --' AND password='anything'
  Pattern Match: Comment-based injection (password bypass)
  Severity: HIGH
  Action: Admin session accessed without valid password
```

### Alerts That Would Trigger from Module 2 Attacks

| Attack | Data Safe Alert | Severity |
|---|---|---|
| Login bypass with `' OR 1=1 --` | SQL Injection — Authentication Bypass | CRITICAL |
| Login as `admin' --` | SQL Injection — Password Bypass | CRITICAL |
| UNION SELECT on SSN column | Sensitive Data Access — PII Exposure | CRITICAL |
| UNION SELECT on bank_account column | Sensitive Data Access — Financial Data Exposure | CRITICAL |
| Bulk data extraction from employees table | Anomalous Data Access — High Volume | HIGH |
| Plaintext password exposure | Security Assessment — Plaintext Credentials | CRITICAL |

---

## Mitigation

### Database-Level Remediation

#### 1. Use Prepared Statements (Application Level)

**BEFORE (vulnerable — `login.php`):**

```php
$query = "SELECT * FROM users WHERE username='$username' AND password='$password'";
$result = $conn->query($query);
```

**AFTER (secure):**

```php
$stmt = $conn->prepare("SELECT * FROM users WHERE username = ? AND password = ?");
$stmt->bind_param("ss", $username, $password);
$stmt->execute();
$result = $stmt->get_result();
```

#### 2. Hash Passwords

**BEFORE:** Plaintext passwords (`admin123`, `hr123456`)

**AFTER:**

```php
// When creating users
$hashed = password_hash($password, PASSWORD_BCRYPT);

// When verifying
if (password_verify($input_password, $stored_hash)) {
    // authenticated
}
```

#### 3. Encrypt PII at Rest

Use application-level encryption for SSN and bank account columns:

```php
// Encrypt SSN before storing
$encrypted_ssn = openssl_encrypt($ssn, 'AES-256-GCM', $key, 0, $iv, $tag);

// Decrypt when needed (with access control)
$decrypted_ssn = openssl_decrypt($encrypted_ssn, 'AES-256-GCM', $key, 0, $iv, $tag);
```

Or use OCI Vault to manage the encryption key:

```php
// Retrieve encryption key from OCI Vault
$key = get_secret_from_oci_vault('ocigoat-encryption-key');
```

#### 4. Set a Database Root Password

```bash
# Connect to MySQL and set root password
mysql -u root -e "ALTER USER 'root'@'%' IDENTIFIED BY '${SECURE_PASSWORD}';"

# Create a limited application user
mysql -u root -p -e "
  CREATE USER 'hr_app'@'%' IDENTIFIED BY '${APP_PASSWORD}';
  GRANT SELECT, INSERT, UPDATE ON hr_payroll.* TO 'hr_app'@'%';
  FLUSH PRIVILEGES;
"
```

#### 5. Store Credentials in OCI Vault (not ConfigMaps)

Replace the Kubernetes ConfigMap with Vault-backed secrets:

```hcl
# BEFORE (in main.tf:617-631)
resource "kubernetes_config_map" "hr_config" {
  data = {
    DB_PASSWORD = ""  # Empty password in a ConfigMap!
  }
}

# AFTER — Use OCI Vault Secret
resource "oci_vault_secret" "db_password" {
  # ... create secret in Vault ...
}
```

---

## Verification

### Verify Data Safe Is Monitoring

```bash
# Check Activity Auditing status
oci data-safe audit-policy get \
  --audit-policy-id <policy-id>

# List recent alerts
oci data-safe alert list \
  --compartment-id $COMPARTMENT_OCID \
  --lifecycle-state ACTIVE
```

### Verify Data Masking Is Applied

```bash
# List masking policies
oci data-safe masking-policy list \
  --compartment-id $COMPARTMENT_OCID

# Verify masked data (should show XXX-XX-XXXX for SSN)
mysql -u hr_app -p -e "SELECT ssn, bank_account FROM employees LIMIT 5;" hr_payroll
```

### Verify Security Assessment Findings Are Remediated

```bash
# Run a new security assessment
oci data-safe security-assessment create \
  --compartment-id $COMPARTMENT_OCID \
  --target-id <target-database-id> \
  --display-name "post-remediation-assessment"

# Compare before and after
oci data-safe security-assessment get \
  --security-assessment-id <assessment-id>
```
