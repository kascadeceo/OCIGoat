# OCIGoat Module 2 — PHP HR Payroll Application

## Overview

This is the deliberately vulnerable PHP HR Payroll application for OCIGoat Module 2. It is deployed as a Docker container on Oracle Container Engine (OKE).

## Vulnerabilities

| # | Vulnerability | Location |
|---|---|---|
| 1 | **SQL Injection** | `login.php` — direct string interpolation in auth query |
| 2 | **SQL Injection** | `admin/leave-application.php` — `$_GET['id']` in SQL query |
| 3 | **Stored XSS** | `admin/complaints.php` — renders without `htmlspecialchars()` |
| 4 | **Unrestricted File Upload** | `admin/reimbursement.php`, `user/reimbursement.php` — no file type validation, accepts `.php` files |
| 5 | **IDOR** | `admin/leave-application.php` — view any leave by changing `id` parameter |
| 6 | **No CSRF Protection** | All forms across the application |
| 7 | **Missing Auth Checks** | No role validation — any logged-in user can access admin/superadmin pages |
| 8 | **Plaintext Passwords** | `superadmin/user-settings.php` displays all user credentials |
| 9 | **Sensitive Data Exposure** | Employee SSN, bank account stored in plaintext in database |
| 10 | **Weak Credentials** | Default passwords: `admin123`, `hr123456`, `password1`–`password10` |
| 11 | **DELETE via GET** | `superadmin/deleteuser.php` — deletes user via GET request |
| 12 | **Writable Upload Dir** | `admin/uploads/` with 777 permissions in Dockerfile |

## Build & Run

```bash
cd modules/module-2/src/
docker build -t ocigoat-hr .
```

## Credentials

| Username | Password | Role |
|---|---|---|
| admin | admin123 | Admin |
| hr_user | hr123456 | HR Manager |
| jsmith | password1 | Employee |
| bwilliams | password3 | Employee |
