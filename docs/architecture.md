# Lab architecture

Module 1 serves a React blog through API Gateway and a frontend Function. A separate Python Function handles blog requests using NoSQL and Object Storage. Networking, a development compute instance, public buckets, a long-lived PAR and broad IAM permissions provide intentionally unsafe paths for the training guides. The two Function images must be built from their respective source directories. Terraform uploads the compiled frontend into the production bucket.

Module 2 runs the PHP HR/payroll application and MySQL on OKE. The lab includes workers, a public application service, bastion, storage backups/PAR, Kubernetes secrets/RBAC and privileged teaching workloads. The empty root database password and unsafe application behavior are deliberate; startup waits for the database and initializes synthetic data once.

These are disposable training environments. Keep their identities, network, data and state separate from production. See [setup](SETUP.md) and [safety](SAFETY.md).
