"""Build an allowlisted, local public-preview archive; never publish the tree.

This is an exposure boundary and a small pattern check, not a full secret,
license, dependency, or Git-history audit. Human release review is required.
"""

import argparse
import hashlib
import io
import json
from pathlib import Path
import re
import subprocess
import sys
import zipfile

from ranges.run import ROOT, RangeError

# Exact paths only: new files cannot silently enter a public release.
PUBLIC_FILES = (
    "README.md", "LICENSE", "NOTICE.md", "SECURITY.md", "CONTRIBUTING.md",
    ".gitignore", "docs/COVERAGE.md", "docs/PUBLIC_PREVIEW.md",
    "docs/ranges/README.md",
    "ranges/__init__.py", "ranges/run.py", "ranges/object_probe.py",
    "ranges/compose.py", "ranges/release.py", "ranges/catalog.json",
    "ranges/recipe.schema.json", "ranges/recipes/oci-local-pilot.json",
    "scenarios/oci/object-exposure/main.tf",
    "scenarios/oci/object-exposure/README.md",
    "tests/test_object_probe.py", "tests/test_release.py",
    "tests/test_oci_preview.py",
)
RELEASE_PROFILE = "oci-local"
INTENDED_REPOSITORY = "https://github.com/kascadeceo/OCIGoat"

PATTERNS = {
    "private key": re.compile(rb"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
    "AWS access key": re.compile(rb"\b(?:AKIA|ASIA)[A-Z0-9]{16}\b"),
    "non-placeholder OCI identifier": re.compile(
        rb"ocid1\.[a-z]+\.[a-z0-9]+\.[a-z0-9-]*\.[a-z0-9]{20,}"),
}


def selected_files(root):
    root = Path(root).resolve()
    files = {}
    for name in PUBLIC_FILES:
        path = root / name
        if any(part.is_symlink() for part in (path, *path.parents)):
            raise RangeError(f"Symlink in public source: {name}")
        if not path.is_file():
            raise RangeError(f"Missing public source: {name}")
        data = path.read_bytes()
        for label, pattern in PATTERNS.items():
            if pattern.search(data):
                # Never echo the matched value, even in an error.
                raise RangeError(f"Public source blocked: {name} ({label}; value withheld)")
        if name == "ranges/catalog.json":
            original = json.loads(data)
            entries = [entry for entry in original["scenarios"]
                       if entry["id"] == "oci-object-exposure" and entry["cloud"] == "oci"]
            if len(entries) != 1:
                raise RangeError("OCI preview requires exactly one standalone storage candidate")
            data = (json.dumps({"schema_version": 1, "release_profile": RELEASE_PROFILE,
                                "scenarios": entries}, indent=2) + "\n").encode()
        files[name] = data
    return files


def build(root=ROOT, output=None):
    root = Path(root).resolve()
    output = Path(output or root / ".ranges/public/ocigoat-oci-local-preview.zip").absolute()
    if not output.parent.resolve().is_relative_to(root):
        raise RangeError("Public preview output must stay within this checkout")
    if output.exists() or output.is_symlink():
        raise RangeError("Output exists; preserving the existing artifact")
    files = selected_files(root)
    try:
        source = json.loads((root / "PUBLIC_MANIFEST.json").read_text())["source_revision"]
    except FileNotFoundError:
        source = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip()
    if not isinstance(source, str) or not re.fullmatch(r"[0-9a-f]{40,64}", source):
        raise RangeError("Source revision must be a Git object hash")
    manifest = {
        "format_version": 1, "source_revision": source, "release_profile": RELEASE_PROFILE,
        "source": "working-tree allowlist; file hashes identify local changes",
        "status": "development preview; no live-certified scenarios",
        "publication_approved": False,
        "intended_repository": INTENDED_REPOSITORY,
        "files": {name: hashlib.sha256(data).hexdigest() for name, data in files.items()},
    }
    files["PUBLIC_MANIFEST.json"] = (json.dumps(manifest, indent=2, sort_keys=True) + "\n").encode()
    # Build in memory before writing: validation failures leave no partial ZIP.
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w", zipfile.ZIP_DEFLATED) as archive:
        for name, data in sorted(files.items()):
            info = zipfile.ZipInfo("ocigoat/" + name, date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o100644 << 16
            archive.writestr(info, data)
    output.parent.mkdir(parents=True, exist_ok=True)
    with output.open("xb") as stream:
        stream.write(buffer.getvalue())
    output.chmod(0o600)
    return {"archive": str(output), "sha256": hashlib.sha256(buffer.getvalue()).hexdigest(),
            "files": len(files), "published": False, "full_secret_audit": False}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args(argv)
    try:
        print(json.dumps(build(output=args.output), indent=2))
        return 0
    except (RangeError, OSError, ValueError, KeyError, subprocess.CalledProcessError) as error:
        print(f"release: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
