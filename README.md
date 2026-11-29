# OCIGoat

OCIGoat is an intentionally vulnerable Oracle Cloud Infrastructure training range. Deploy it in an isolated lab to practice finding, exploiting and fixing security mistakes. **Never use it for production or put real data in it.**

## What's included

- **Module 1 — Blog:** React application, Python Functions API, API Gateway, NoSQL, Object Storage, compute and deliberately permissive IAM. Seven walkthroughs cover XSS, query injection, access-control mistakes, exposed data, SSRF and privilege escalation.
- **Module 2 — HR/payroll:** PHP/MySQL application, OKE cluster and workers, load balancer, bastion, storage and IAM. Four walkthroughs cover SQL injection, uploads, container/metadata access and privilege escalation.
- Deployment, remediation, revert and teardown helpers; eight OCI defence guides; an additional standalone Object Storage/PAR exercise.

The weak authentication, unsafe queries, executable uploads and overly broad permissions are deliberate training targets. Do not reuse these application patterns in a real service.

## Start here

```bash
git clone https://github.com/kascadeceo/OCIGoat.git
cd OCIGoat
python3 -m venv .venv
.venv/bin/pip install -r modules/module-1/resources/requirements.txt
.venv/bin/python -m unittest discover -s tests -v
```

These tests run offline with mocked cloud clients. For the React build, local PHP/MySQL smoke test, image builds and cloud deployment prerequisites, follow [setup](docs/SETUP.md). Cloud deployment is a separate, deliberate step that creates billable resources.

Read [isolation, costs and cleanup](docs/SAFETY.md) before using your OCI account. Work through the [attack manuals](attack-manuals/) and [defence manuals](defence-manuals/) only on resources you own and are authorized to test.

## Verification

The earlier Module 1 range has historical deployment and selected remediation evidence. This release has local application, database, build and Terraform checks; it has not had a new end-to-end cloud deployment. Module 2 cloud deployment and the complete attack/remediation/cleanup sequence remain unverified. See [validation details](docs/VALIDATION.md).

## Contributing and license

See [CONTRIBUTING.md](CONTRIBUTING.md). OCIGoat is provided under the [MIT license](LICENSE); required upstream notices are in [NOTICE.md](NOTICE.md) and [LICENSES](LICENSES/).

## Report a vulnerability privately

For unintended security issues, use [GitHub private vulnerability reporting](https://github.com/kascadeceo/OCIGoat/security/advisories/new). Do not post credentials or account information in public issues. See [SECURITY.md](SECURITY.md).
