# Validation

## Current local checks

- 28 Python tests exercise the actual Module 1 handlers, OCI SDK call shapes, Function request/response transport, seed records and failure handling, and full-range feature guards. Cloud clients are mocked; no cloud resources are created.
- React production build and static asset packaging succeed with bun's committed lockfile. The local home and login pages were inspected in a real browser through Interceptor.
- Both Module 1 Function images and the Module 2 PHP image build locally.
- Eight PHP/MySQL smoke checks cover initialization, admin/HR/employee pages, normal complaint submission, intended SQL injection and PHP upload behavior, and restart without duplicate seeding. These use temporary Docker resources and synthetic data.
- Both original modules pass Terraform formatting and configuration validation. These checks do not contact or deploy OCI infrastructure.
- The pinned Python dependency closure has no advisories in the checked audit. The frontend audit reports one low-severity Quill HTML-export advisory, [GHSA-v3m3-f69x-jf25](https://github.com/advisories/GHSA-v3m3-f69x-jf25), with no published patched version at review time. The app does not call `getSemanticHTML`; its documented unsafe HTML rendering is intentional. The editor remains part of the training app. This is not a claim that the application is secure.

## Infrastructure and feature coverage

Both original applications, their assets and seed data are present. Module 1 retains networking, IAM, four buckets, storage objects/PAR, two NoSQL tables, two Functions, gateway/routes and compute. Four placeholder React object declarations were replaced by a generated asset set that publishes the real build. Module 2 retains all 38 resource declarations, including OKE/workers, networking, bastion, storage/PAR, IAM, Kubernetes secrets/RBAC, MySQL, the HR application and intentionally privileged teaching workloads.

All seven Module 1 and four Module 2 attack walkthroughs, eight OCI defence guides, standalone storage/PAR exercise and paired operator remediation/revert scripts remain. Script inputs must refer to the operator's own lab. The old package lock is superseded by the tested bun lockfile; it is not a second installation path.

## Historical cloud evidence and limits

The earlier Module 1 range has a September 2026 Terraform apply record and selected configuration-remediation/revert evidence. There is also an earlier teardown record followed by another deployment. These records demonstrate historical use; they do not prove every attack path or the complete final cleanup sequence for this release.

No new cloud deployment, image publication, OKE deployment, full attack/remediation sequence or cloud teardown was performed for this release. Module 2 cloud execution is not established by the local Docker smoke test. Operator-specific registry access, OCI permissions, regional capacity, image/version compatibility, cluster connectivity and billing must be checked in the operator's isolated lab.

There is no certification process or certification claim. Passing local checks does not mean that all live-cloud behavior has been verified.
