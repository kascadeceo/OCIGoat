# Contributing

Keep both modules and their documented intentional vulnerabilities working. Explain whether a proposed change fixes packaging/normal operation, changes a lesson, or adds a lesson. Do not silently harden a training target or remove features to make a build pass.

Run the offline tests, frontend build, PHP/MySQL smoke check and Terraform validation in [setup](docs/SETUP.md). Cloud tests are optional and require your own isolated lab and deliberate approval of costs. Record exactly what you tested; do not equate mocked clients or Terraform validation with a successful deployment.

Use synthetic fixtures. Never submit cloud keys, real account identifiers, state, plans, customer records or private business documents. Report unintended security issues through [private reporting](https://github.com/kascadeceo/OCIGoat/security/advisories/new), not public issues. Preserve upstream licenses and attribution.

To package the full tracked public source reproducibly, run `python3 -m ranges.release --output .release/ocigoat.zip` from a clean checkout. Generated frontend assets, installed dependencies and private Terraform state are built or managed separately; they are not source archive inputs.
