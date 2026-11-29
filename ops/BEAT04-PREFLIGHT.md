# Drift rehearsal preflight

`beat04-preflight.sh` checks the optional AWS lab helper prerequisites; it does not deploy AWS infrastructure. Set `AWS_PROFILE`, `OCIGOAT_AWS_ACCOUNT_ID` and the matching lab bucket yourself. For OCI drift helpers set `OCIGOAT_COMPARTMENT_ID` and `OCIGOAT_BUCKET`. Inspect each script before use. Run a baseline inventory, save private evidence, rehearse a change, verify it, and run the paired revert. These scripts modify real cloud settings and must never target production.
