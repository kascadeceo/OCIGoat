# Available exercise

The repository contains one OCI Object Storage exposure exercise and local
preparation tools. Terraform defines one bucket and a synthetic record, with
public and private access modes. The anonymous-read probe checks that record.

No complete live deployment, attack, remediation, authorized-access, logging,
cost or cleanup run is certified. Offline tests check tooling behavior; they
do not certify a cloud deployment. A 403 or 404 alone cannot prove authorized
access still works or the intended object still exists.

Use only a disposable tenancy you control. Review the
[scenario guide](../scenarios/oci/object-exposure/README.md) and
[security policy](../SECURITY.md) before a live exercise.
