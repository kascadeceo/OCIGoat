# Build a source archive

From the repository root:

```bash
python3 -m ranges.release
```

The command writes a local ZIP under `.ranges/public/` and prints its SHA-256.
It does not publish files or run cloud infrastructure. Existing output is
preserved; select a new checkout-local filename with `--output` for another build.

The archive includes an exact file list and content hashes in
`PUBLIC_MANIFEST.json`. Verify those hashes after transfer. Before distributing
changes, run the included tests, inspect every file, and check for secrets and
material you lack permission to share. Built-in pattern checks cannot detect
every secret or replace review. Build output does not certify a live exercise.

Keep authentication, state and local run files out of source archives. Preserve
the [license](../LICENSE), [notices](../NOTICE.md) and
[private security-reporting policy](../SECURITY.md).
