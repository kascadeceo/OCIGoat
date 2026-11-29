# Attack Manual: Module 1 Object Storage PAR Exposure

## Objective

Use a leaked Object Storage pre-authenticated request to retrieve the training flag.

## Starting Point

After deployment, the operator provides a PAR URL or a redacted application/log snippet that contains the PAR access path.

## Rules

- Do not brute force OCI APIs.
- Do not target anything outside the lab bucket.
- Do not use real credentials.
- Stop after retrieving the training flag.

## Walkthrough

1. Identify the PAR URL.
2. Treat it as a bearer token. Anyone with the URL can use the scoped access until expiration or revocation.
3. Request the known lab object path:

```bash
curl -sS "<PAR_BASE_URL>/reports/quarterly-risk-summary.txt"
```

4. Confirm the flag:

```text
OCIGOAT_FLAG{par_urls_are_bearer_tokens}
```

## Hints

- Object Storage PARs do not require OCI API signing.
- A bucket can still have `NoPublicAccess` while a PAR grants access.
- Expiration limits damage but does not make leaked URLs safe.

## Validation

You have completed the module when you can explain:

- Why the bucket was not public but the object was reachable
- Why PAR URLs should be handled like credentials
- How defenders would find or revoke the PAR
