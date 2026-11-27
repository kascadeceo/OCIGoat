# OCI/local preview operations

This guide matches the **OCI/local** export profile. Only the standalone
`oci-object-exposure` candidate is available. The Python commands below prepare
files; no cloud infrastructure is run as part of local exploration.

## Local preparation

From the extracted preview root with Python 3.10 or newer:

```bash
python3 -m unittest discover -s tests -v
python3 -m ranges.run prepare oci-object-exposure --run-id oci-demo-001 --seed 42 --budget-usd 5
python3 -m ranges.run inspect oci-demo-001
python3 -m ranges.run commands oci-demo-001
python3 -m ranges.run assess oci-demo-001
```

`assess` exits 2 for pending evidence, 1 for invalid artifacts, and 0 for a
complete hashed evidence packet. Exit 0 still does not verify reported results.
The run is stored under `.ranges/runs/oci-demo-001/`:

- `artifacts/oci-stack.zip`: only the standalone Terraform, guide and project notices.
- `artifacts/`: hashed source snapshot, scenario, briefing and command templates.
- `run.json`: identity, source revision, hashes, expiry and planning allowance.
- `target.example.json`: placeholders; no credentials.
- `evidence.json` and `evidence/`: seven initially pending lifecycle checks.

Do not reuse run IDs. Keep the complete run through independently verified
cleanup. Run artifacts can contain sensitive values after a future live
exercise; keep them private and outside Git. Expiry tags do not delete anything
and a planning allowance does not cap billing.

## Future live rehearsal — separate approval required

No live exercise is certified by this preview. Read
[the scenario guide](../../scenarios/oci/object-exposure/README.md),
[coverage limits](../COVERAGE.md) and [SECURITY.md](../../SECURITY.md).

1. Confirm your OCI CLI profile belongs to the expected disposable tenancy and
   that the existing non-root lab compartment is inside it. These are manual
   checks, not protection supplied by the planner.
2. Within the run directory, copy `target.example.json` to `target.variables.json`.
   Replace tenancy/compartment placeholders and choose the region. Preserve run
   ID and expiry. Keep authentication outside this file and Git.
3. Render `commands`, inspect each template and replace its explicit placeholders.
   Resource Manager can keep the stack and state with service-managed identity.
   If separately authorized, create the stack, create a plan, wait for success
   and review it before applying that exact plan ID. Check terminal job status;
   an accepted asynchronous request is not a successful deployment.
4. Observe the exact synthetic object with the local probe in vulnerable mode.
   Use a newly reviewed plan to apply private mode to the **same** bucket/stack,
   then observe anonymous denial. Separately prove authorized access still works.
   A missing object returning 404 is not sufficient remediation evidence.
5. Configure and collect real Object Storage service logs. Do not assume every
   public read appears in management audit history. Record consumption/costs.
6. At exercise end, review destruction using the **original stack/state**. After
   separate authorization, run the original stack's destroy job and wait for
   success. Independently inventory the exact run's bucket and all objects,
   including participant-created ones. Preserve the existing compartment.
   Keep state and credentials until no leftovers remain; this preview has no
   independent inventory collector or automatic resource deletion worker.

The probe is run from the preview root with the exact scenario output:

```bash
python3 -m ranges.object_probe --url '<ANONYMOUS_OBJECT_URL>' --mode vulnerable
python3 -m ranges.object_probe --url '<ANONYMOUS_OBJECT_URL>' --mode secure
```

It rejects signed/PAR URLs, other hosts and unrelated object paths. Success in
vulnerable mode requires the complete synthetic object for that run. Network
errors or redirects never count as secure success. Do not probe other resources.

## Local exercise plans

```bash
python3 -m ranges.compose validate ranges/recipes/oci-local-pilot.json
python3 -m ranges.compose compile ranges/recipes/oci-local-pilot.json --event-id local-pilot
```

The one-team sample selects only OCI storage. Plans and repeatable briefings
are local files under `.ranges/events/`. Generated preparation commands are
argument arrays, never automatically executed. Unknown scenario IDs, arbitrary
code and policy fields are rejected. Neither a plan nor a seed creates live
team isolation, flags or a security exercise.

## Record evidence honestly

Each run requires deployment, attack, telemetry, remediation, legitimate-access,
destroy and independent-cleanup evidence. Place redacted observations under the
run's `evidence/` directory and reference their SHA-256 in the corresponding
`evidence.json` gate. Preserve run ID and artifact digest. The assessor checks
integrity/completeness, not truth or provenance. Live review remains necessary.

The local tools use only Python's standard library. No optional cloud runtime,
third-party Python requirements or package installation route is included.
See [public review gates](../PUBLIC_PREVIEW.md) before distributing any artifact.
