# Defence Manual: Module 1 Object Storage PAR Exposure

## Vulnerability

The lab creates a broad Object Storage pre-authenticated request with read access to any object in the bucket. A leaked PAR URL acts like a bearer token until it expires or is deleted.

## Immediate Response

1. Delete the exposed PAR.
2. Rotate or remove any data exposed through the PAR.
3. Review OCI Audit events for Object Storage access and PAR management.
4. Confirm no other broad or long-lived PARs exist in the compartment.

## Secure Configuration

Prefer narrow access:

- Use object-specific PARs instead of bucket-wide access.
- Use short expiration windows.
- Keep sensitive objects out of PAR-accessible buckets.
- Use application-mediated access with authorization checks when possible.
- Store PARs only in secret managers or short-lived delivery flows.

## Terraform Fix Pattern

Replace broad access:

```hcl
access_type = "AnyObjectRead"
```

With object-scoped access:

```hcl
access_type = "ObjectRead"
object_name = "public/welcome.txt"
```

Set a shorter expiration:

```hcl
par_expiration_hours = 1
```

## Detection Ideas

Review:

- `CreatePreauthenticatedRequest`
- `DeletePreauthenticatedRequest`
- Object read activity in the lab bucket
- PAR creation by unexpected principals

Follow-up controls:

- Cloud Guard detector recipes for public/exposed Object Storage posture
- OCI Events rule for PAR creation in sensitive compartments
- Periodic inventory of active PARs
