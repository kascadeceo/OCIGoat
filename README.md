# OCIGoat

An early Oracle Cloud Infrastructure training lab for exploring public object
storage exposure with synthetic data. Local tools prepare exercise files;
no live-cloud exercise is certified yet.

## Setup and offline use

Requires Python 3.10 or newer. No additional Python packages or cloud credentials
are needed for these commands:

```bash
git clone https://github.com/kascadeceo/OCIGoat.git
cd OCIGoat
python3 -m unittest discover -s tests
python3 -m ranges.run list
python3 -m ranges.run prepare oci-object-exposure --run-id first-lab --budget-usd 5
python3 -m ranges.run inspect first-lab
python3 -m ranges.run assess first-lab
```

Preparation creates local files only. Assessment exits **2** when live evidence
is incomplete; that is expected for a newly prepared exercise. The budget value
is planning metadata: it does not spend money or enforce a cloud spending cap.
Use a new run ID for each exercise.

## Safety

The lab intentionally models insecure configuration. Never use production or
shared infrastructure, customer data or reusable credentials. Live deployment
requires a disposable tenancy you control and can incur charges. Review plans,
retain original state, and independently verify cleanup. There is no automatic
resource expiry or billing cap.

Read the [scenario guide](scenarios/oci/object-exposure/README.md) and
[security policy](SECURITY.md) before considering any live exercise.

## License and security reports

Copyright Kascade Security Corp and contributors. Licensed under [MIT](LICENSE);
see [NOTICE.md](NOTICE.md) for attribution and third-party terms.

Report unintended vulnerabilities through
[GitHub private vulnerability reporting](https://github.com/kascadeceo/OCIGoat/security/advisories/new).
Do not put sensitive findings in public issues.
