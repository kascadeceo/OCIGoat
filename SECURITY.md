# Security Policy

> **OCIGoat is intentionally vulnerable.** The preview documents its deliberate teaching flaws in
> the standalone scenario guide. This policy exists for the
> things we did *not* intend — and for the rules that keep using OCIGoat safe
> and inside Oracle's testing policy.

## Scope

Two very different categories of "security issue" can involve OCIGoat:

### 1. Intentional vulnerabilities — not reportable

The misconfigurations, injection flaws, public objects, and privilege
escalation paths in the deployed scenarios **are the product**. Do not report
them, and never deploy them anywhere that matters. See
[coverage](docs/COVERAGE.md) and the standalone scenario guide for the preview scope.

### 2. Unintended vulnerabilities — please report privately

In scope for this project:

- Real secrets, private keys, or live tenancy/user identifiers committed anywhere in the repository.
- A scenario that escapes its documented blast radius — e.g. writes outside the lab compartment, tenancy-wide actions the manual never declared, or payloads that affect resources the run did not create.
- Safety-control failures: `terraform destroy` leaves residue, or a "secure mode" does not actually block the attack it claims to block.
- Vulnerabilities in project tooling (`scripts/`, GitHub workflows, the React / Python / PHP application code) **beyond** the documented intentional flaws.

Out of scope for this project (report elsewhere, see below):

- Vulnerabilities in **Oracle products or OCI services themselves**.
- Anything observed in a tenancy or account that is not yours.

## Mandatory safe-deployment requirements

- Deploy **only into an isolated, disposable OCI tenancy** — or a dedicated
  compartment of a throwaway tenancy — that you own and control.
- **Never** deploy into a production tenancy, a shared corporate tenancy, or
  anyone else's account.
- Treat every deployed resource as compromised-by-design: no real data, no
  production credentials, no reusable keys in or near the range.
- Destroy all resources when finished (`terraform destroy` per module) and
  verify nothing is left behind.

## Oracle Cloud security-testing-policy compliance

Running OCIGoat attacks means performing security tests against resources in
your OCI tenancy. That activity falls under Oracle's **Customer Security
Testing Policy**. Summarized from the current policy — verify the links before
you test, as the policy can change:

- **Testing your own deployed resources** (the OCIGoat case: resources you
  deployed or configured inside your tenancy, *not* the underlying OCI
  services) requires **prior notification** to Oracle: submit the completed
  Oracle Cloud Security Testing Request Form and wait **5 business days**
  after submission before testing starts.
- **Testing OCI services themselves** — the OCI console, OCI APIs, or
  Oracle-managed service planes such as Compute, Storage, and Autonomous
  Database — requires Oracle's **prior approval** and a signed Cloud Security
  Testing Addendum. **No OCIGoat scenario requires or authorizes this; do not
  attempt it.**
- General conditions that always apply to this kind of testing: no
  denial-of-service or load testing, port/vulnerability scanning in
  non-aggressive mode only, no social engineering of Oracle staff, no attempts
  to break tenancy separation, no testing of Oracle-managed control planes, no
  reverse engineering or source-code analysis of Oracle code, stay within your
  subscribed resource quantities, no benchmarking or competitive-intelligence
  testing.
- Report critical findings to Oracle immediately, and all findings at
  completion of testing. You are responsible for damage your testing causes;
  stop and notify Oracle if you suspect your tests caused harm.

Primary sources (Oracle):

- Oracle Customer Security Testing Policy (overview): <https://www.oracle.com/corporate/security-practices/testing/>
- Security Testing in the Oracle Cloud — conditions, notification and approval procedures: <https://www.oracle.com/corporate/security-practices/testing/cloud/>

OCIGoat's own documentation, scenarios, and code grant **no authorization**
to test anything outside the tenancy you own and deployed the range into.

## Reporting an unintended vulnerability in OCIGoat

- **Do not post security-sensitive findings in a public issue or chat.**
- Report unintended OCIGoat vulnerabilities privately using
  [GitHub private vulnerability reporting](https://github.com/kascadeceo/OCIGoat/security/advisories/new).
  Sign in to GitHub, then choose **Report a vulnerability** from this
  repository's **Security → Advisories** page. Reports go to the repository
  maintainers privately; do not open a public issue or disclose secrets.
- If the private reporting form is unavailable, do not post sensitive details
  publicly. Ask the maintainers to restore private vulnerability reporting
  before submitting your findings.
- Please include: affected file(s) or scenario, reproduction steps or PoC,
  whether the behavior escapes the documented blast radius of that scenario,
  and your assessment of whether it is accidental or an undocumented
  intentional flaw.
- Please allow up to **90 days** for triage and a fix before any public
  disclosure. Coordinated disclosure only — do not publish working exploits
  against live deployments.

## Reporting a vulnerability in Oracle products or OCI

If your OCIGoat work uncovers a flaw in an Oracle product or in OCI itself,
report it directly to **Oracle**, not to this project:

- **Oracle customers/partners:** submit a Service Request via
  [My Oracle Support](https://support.oracle.com/).
- **Everyone else:** email <mailto:secalert_us@oracle.com>, encrypting
  sensitive details with Oracle's public PGP key.
- Follow Oracle's responsible-disclosure expectations: do not publish before a
  fix exists, do not disclose exploit/PoC details, and coordinate timing with
  Oracle.

Primary source (Oracle): <https://www.oracle.com/corporate/security-practices/assurance/vulnerability/reporting/>
