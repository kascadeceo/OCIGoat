# OCI Object Storage exposure — standalone candidate

Creates one run-named bucket and one synthetic object inside an **existing**
lab compartment. It creates no compartment, IAM policy, compute, database,
function image, or Kubernetes cluster. Oracle provider 6.37.0 is pinned to the
version used for local validation; no current-version superiority is claimed.

Vulnerable mode uses `ObjectReadWithoutList`. Secure mode uses `NoPublicAccess`.
The synthetic object is a fixed training marker, not a secret or scored flag.
Both modes retain server-side encryption defaults; public access is the lesson.

## Rehearsal contract — not yet performed live

1. Prepare with `python3 -m ranges.run prepare oci-object-exposure ...`.
2. Use the existing dedicated sandbox compartment. Resource Manager can hold
   the stack/state. Review the target and plan before applying vulnerable mode.
3. Obtain `anonymous_object_url` from Terraform outputs. From the repository
   root run `python3 -m ranges.object_probe --url URL --mode vulnerable` and
   save the redacted JSON result in the run's evidence directory.
4. Change `secure_mode` to `true` in the **same** target and stack, create and
   review a new plan, apply, and rerun the probe with `--mode secure`.
5. Prove authorized access still works using the namespace/bucket/object tuple
   from `authorized_read` and a known authorized lab identity. The probe does
   not perform this authenticated check.
6. Configure and observe actual Object Storage service logging. No assumption
   is made that every anonymous object read is present in OCI Audit.
7. Destroy the original stack resources and inventory the named bucket and
   objects independently. The pre-existing compartment must remain intact.

Use only the resources for this run. Terraform tracks and removes the seeded
object; participant-created objects can block bucket deletion and must be
inventoried and removed within this exact run's bucket before retrying cleanup.
Never point the configuration at an unrelated bucket or put real data in it.
No PAR is created by this first scenario.

Run and expiry tags are metadata. There is no automatic expiry worker or billing
cap in this module. Provider credentials and local target values stay outside
Git. See the repository's existing `SECURITY.md` before any live exercise.

Primary reference for the broader storage-access curriculum:
https://docs.oracle.com/en-us/iaas/Content/Object/Tasks/usingpreauthenticatedrequests.htm

This candidate still needs observed attack, secure-mode, legitimate-use,
telemetry, cost, and cleanup evidence before certification.
