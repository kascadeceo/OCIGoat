# Contributing

Use Python 3.10 or newer and run the offline checks from the repository root:

```bash
python3 -m unittest discover -s tests
python3 -m ranges.compose validate ranges/recipes/oci-local-pilot.json
```

Use synthetic data and placeholders. Never include credentials, customer data,
cloud state, private infrastructure details or material you lack permission to
share. Report unintended vulnerabilities privately through [SECURITY.md](SECURITY.md).

Keep changes focused. Describe the problem, changed behavior, checks performed
and limitations in your pull request. Preserve documented teaching flaws in the
vulnerable mode; fix accidental tooling vulnerabilities. No cloud credentials
or live resources should be needed for offline regression tests.

A new exercise needs bounded resources, a clear learning outcome, a repeatable
attack, a remediation that preserves authorized use, and original-state cleanup
instructions. Do not describe an exercise as verified without observed evidence.

Contributions follow the [MIT license](LICENSE). Preserve third-party notices
and identify the origin and license of imported material.
