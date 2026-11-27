#!/usr/bin/env python3
"""Prepare reproducible range bundles. No command here mutates a cloud account."""

import argparse
import hashlib
import io
import json
import math
from pathlib import Path, PurePosixPath
import random
import re
import shlex
import shutil
import subprocess
import sys
import tarfile
import tempfile
from datetime import datetime, timedelta, timezone
from urllib.request import urlopen
import zipfile


ROOT = Path(__file__).resolve().parents[1]
GATES = (
    "deployment", "attack", "telemetry", "remediation",
    "legitimate_access", "destroy", "cleanup_inventory",
)
MAX_ARCHIVE_BYTES = 50 * 1024 * 1024
MAX_EXTRACTED_BYTES = 150 * 1024 * 1024


class RangeError(Exception):
    """An invalid or incomplete range artifact."""


def read_json(path):
    return json.loads(Path(path).read_text())


def write_json(path, value):
    Path(path).write_text(json.dumps(value, indent=2, sort_keys=True) + "\n")


def digest(data):
    return hashlib.sha256(data).hexdigest()


def catalog(root=ROOT):
    data = read_json(root / "ranges/catalog.json")
    if data.get("schema_version") != 1:
        raise RangeError("Unsupported catalog schema")
    profile = data.get("release_profile")
    if profile is not None and (profile != "oci-local" or len(data["scenarios"]) != 1
                               or data["scenarios"][0].get("id") != "oci-object-exposure"
                               or data["scenarios"][0].get("cloud") != "oci"):
        raise RangeError("OCI/local preview permits only the standalone OCI storage candidate")
    ids = set()
    for entry in data["scenarios"]:
        if entry["id"] in ids or not re.fullmatch(r"[a-z0-9-]+", entry["id"]):
            raise RangeError("Invalid or duplicate scenario ID")
        ids.add(entry["id"])
        if entry["baseline_status"] != "unverified":
            raise RangeError("Baseline certification requires a separate live release review")
        for key in ("outcome", "victory_condition", "remediation_condition", "telemetry", "cleanup"):
            if not entry.get(key):
                raise RangeError(f"Missing {key} in {entry['id']}")
    return data["scenarios"]


def variant(seed):
    """Cosmetic variation only. Never changes permissions, topology, or flags."""
    rng = random.Random(seed)
    return {
        "generator_version": 1,
        "seed": seed,
        "organization": rng.choice(["Juniper", "Harbor", "Cedar", "Summit"])
        + " " + rng.choice(["Logistics", "Research", "Manufacturing", "Services"]),
        "dataset": rng.choice(["synthetic-invoices", "synthetic-orders", "synthetic-reports"]),
        "mode": "briefing-only",
        "changes_infrastructure": False,
    }


def extract_source(archive, destination, expected_sha):
    if len(archive) > MAX_ARCHIVE_BYTES or digest(archive) != expected_sha:
        raise RangeError("CloudGoat archive checksum mismatch or archive too large")
    with tarfile.open(fileobj=io.BytesIO(archive), mode="r:gz") as source:
        members = source.getmembers()
        total = 0
        seen = set()
        roots = set()
        for member in members:
            path = PurePosixPath(member.name)
            if path.is_absolute() or ".." in path.parts or not path.parts:
                raise RangeError("Unsafe archive path")
            roots.add(path.parts[0])
            if not member.isfile() and not member.isdir():
                raise RangeError("Archive links and special files are not permitted")
            total += member.size
            if total > MAX_EXTRACTED_BYTES:
                raise RangeError("Expanded archive too large")
            if len(path.parts) == 1:
                if not member.isdir():
                    raise RangeError("Invalid archive root")
                continue
            relative = Path(*path.parts[1:])
            if str(relative) in seen:
                raise RangeError("Duplicate archive path")
            seen.add(str(relative))
        if len(roots) != 1:
            raise RangeError("Archive must have one root")
        for member in members:
            parts = PurePosixPath(member.name).parts[1:]
            if not parts:
                continue
            target = destination.joinpath(*parts)
            if member.isdir():
                target.mkdir(parents=True, exist_ok=True)
            else:
                target.parent.mkdir(parents=True, exist_ok=True)
                with source.extractfile(member) as stream:
                    target.write_bytes(stream.read())
                target.chmod(0o700 if member.mode & 0o111 else 0o600)


def snapshot_oci(root, destination):
    """Copy only the reviewed standalone files, never arbitrary local files."""
    source = root / "scenarios/oci/object-exposure"
    destination.mkdir(parents=True)
    for name in ("main.tf", "README.md"):
        src = source / name
        if src.is_symlink() or not src.is_file():
            raise RangeError(f"Standalone OCI scenario source is missing or a symlink: {name}")
        shutil.copyfile(src, destination / name)
    for name in ("LICENSE", "NOTICE.md"):
        if (root / name).is_file():
            shutil.copyfile(root / name, destination / name)


def inventory(directory):
    result = {}
    for path in sorted(directory.rglob("*")):
        if path.is_symlink():
            raise RangeError("Symlinks are not permitted in immutable artifacts")
        if path.is_file():
            result[path.relative_to(directory).as_posix()] = digest(path.read_bytes())
    return result


def render_commands(entry):
    """Templates, deliberately not executable until target values are supplied."""
    if entry["cloud"] == "azure":
        directory = "runtime/cloudgoat/cloudgoat/scenarios/azure/" + entry["source"] + "/terraform"
        terraform = ["terraform", "-chdir=" + directory]
        variables = "-var-file=<ABSOLUTE_RUN_DIRECTORY>/target.variables.json"
        return [
            {"phase": "identity-preflight", "argv": ["az", "account", "show", "--subscription", "<AZURE_LAB_SUBSCRIPTION_ID>"]},
            {"phase": "init", "argv": terraform + ["init"]},
            {"phase": "plan", "argv": terraform + ["plan", variables, "-out=range.tfplan"]},
            {"phase": "apply-reviewed-plan", "argv": terraform + ["apply", "range.tfplan"]},
            {"phase": "destroy", "argv": terraform + ["destroy", variables]},
        ]
    if entry["cloud"] == "oci":
        common = ["oci", "--profile", "<OCI_PROFILE>", "--region", "<OCI_REGION>"]
        return [
            {"phase": "create-stack", "argv": common + [
                "resource-manager", "stack", "create", "--compartment-id", "<LAB_COMPARTMENT_OCID>",
                "--config-source", "artifacts/oci-stack.zip", "--variables", "file://target.variables.json",
                "--display-name", "<RUN_ID>"]},
            {"phase": "plan", "argv": common + ["resource-manager", "job", "create-plan-job", "--stack-id", "<STACK_OCID>"]},
            {"phase": "apply-reviewed-plan", "argv": common + [
                "resource-manager", "job", "create-apply-job", "--stack-id", "<STACK_OCID>",
                "--execution-plan-strategy", "FROM_PLAN_JOB_ID", "--execution-plan-job-id", "<SUCCEEDED_PLAN_JOB_OCID>"]},
            {"phase": "destroy", "argv": common + ["resource-manager", "job", "create-destroy-job", "--stack-id", "<SAME_STACK_OCID>", "--execution-plan-strategy", "AUTO_APPROVED"]},
        ]
    scenario = entry["source"]
    return [
        {"phase": "install-local", "argv": ["python3", "-m", "venv", "runtime/venv"]},
        {"phase": "install-local", "argv": ["runtime/venv/bin/python", "-m", "pip", "install", "-c", "artifacts/cloudgoat-requirements.txt", "./runtime/cloudgoat"]},
        {"phase": "identity-preflight", "argv": ["aws", "sts", "get-caller-identity", "--profile", "<AWS_LAB_PROFILE>"]},
        {"phase": "create", "argv": ["runtime/venv/bin/python", "artifacts/orchestrator/ranges/cloudgoat_adapter.py", "--run", ".", "create"]},
        {"phase": "destroy", "argv": ["runtime/venv/bin/python", "artifacts/orchestrator/ranges/cloudgoat_adapter.py", "--run", ".", "destroy"]},
    ]


def prepare(args, root=ROOT):
    entries = {entry["id"]: entry for entry in catalog(root)}
    if args.scenario not in entries:
        raise RangeError("Unknown scenario")
    if not re.fullmatch(r"[a-z][a-z0-9-]{2,47}", args.run_id):
        raise RangeError("Run ID must be 3–48 lowercase letters, digits, or hyphens")
    if not 0 < args.ttl_hours <= 24:
        raise RangeError("TTL must be greater than zero and at most 24 hours")
    if not math.isfinite(args.budget_usd) or not 0 < args.budget_usd <= 100:
        raise RangeError("Planning budget must be greater than zero and at most $100")
    runs = root / ".ranges/runs"
    runs.mkdir(parents=True, exist_ok=True)
    destination = runs / args.run_id
    if destination.exists():
        raise RangeError("Run already exists; preserving its artifacts and state")
    staging = Path(tempfile.mkdtemp(prefix=".prepare-", dir=runs))
    staging.chmod(0o700)
    try:
        entry = entries[args.scenario]
        artifacts = staging / "artifacts"
        artifacts.mkdir()
        orchestrator = artifacts / "orchestrator/ranges"
        orchestrator.mkdir(parents=True)
        orchestrator_names = ["__init__.py", "run.py", "object_probe.py"]
        if entry["cloud"] == "aws":
            orchestrator_names.append("cloudgoat_adapter.py")
        for name in orchestrator_names:
            shutil.copyfile(root / "ranges" / name, orchestrator / name)
        write_json(artifacts / "scenario.json", entry)
        write_json(artifacts / "variant.json", variant(args.seed))
        now = datetime.now(timezone.utc)
        public_manifest = root / "PUBLIC_MANIFEST.json"
        revision = (read_json(public_manifest)["source_revision"] if public_manifest.is_file()
                    else subprocess.check_output(
                        ["git", "rev-parse", "HEAD"], cwd=root, text=True).strip())
        if not isinstance(revision, str) or not re.fullmatch(r"[0-9a-f]{40,64}", revision):
            raise RangeError("Source revision must be a Git object hash")
        source = {"repository_revision": revision,
                  "snapshot": "working-tree files; artifact hashes are authoritative"}
        if entry["cloud"] in {"aws", "azure"}:
            lock = read_json(root / "ranges/sources.lock.json")["cloudgoat"]
            if args.source_archive:
                with Path(args.source_archive).open("rb") as stream:
                    archive = stream.read(MAX_ARCHIVE_BYTES + 1)
            else:
                with urlopen(lock["archive_url"], timeout=30) as response:
                    archive = response.read(MAX_ARCHIVE_BYTES + 1)
            extract_source(archive, artifacts / "cloudgoat", lock["archive_sha256"])
            expected = artifacts / "cloudgoat/cloudgoat/scenarios" / entry["cloud"] / entry["source"]
            if not (expected / "manifest.yml").is_file():
                raise RangeError("Scenario missing from pinned source")
            source["upstream"] = lock
            shutil.copyfile(root / "ranges/cloudgoat-requirements.txt", artifacts / "cloudgoat-requirements.txt")
            # Editable copy holds mutable CloudGoat state; never write into baseline.
            shutil.copytree(artifacts / "cloudgoat", staging / "runtime/cloudgoat")
            target = {"profile": "REPLACE_WITH_LAB_PROFILE", "expected_account_id": "REPLACE_WITH_12_DIGITS",
                      "region": "us-east-1", "allowed_cidr": "REPLACE_WITH_YOUR_PUBLIC_IP/32",
                      "isolated_lab": True}
            if entry["cloud"] == "azure":
                target = {"subscription_id": "REPLACE_WITH_LAB_SUBSCRIPTION_ID",
                          "location": "East US", "cgid": digest(args.run_id.encode())[:12]}
        else:
            snapshot_oci(root, artifacts / "oci-module")
            with zipfile.ZipFile(artifacts / "oci-stack.zip", "w", zipfile.ZIP_DEFLATED) as archive:
                for path in sorted((artifacts / "oci-module").rglob("*")):
                    if path.is_file():
                        archive.write(path, path.relative_to(artifacts / "oci-module"))
            target = {"expected_tenancy_ocid": "REPLACE_WITH_DISPOSABLE_TENANCY_OCID",
                      "compartment_ocid": "REPLACE_WITH_NON_ROOT_LAB_COMPARTMENT_OCID",
                      "region": "us-ashburn-1", "run_id": args.run_id,
                      "expires_at": (now + timedelta(hours=args.ttl_hours)).isoformat(),
                      "lab_mode": True, "secure_mode": False}
        write_json(artifacts / "commands.json", render_commands(entry))
        write_json(staging / "target.example.json", target)
        files = inventory(artifacts)
        manifest = {
            "schema_version": 1, "run_id": args.run_id, "scenario_id": args.scenario,
            "cloud": entry["cloud"], "created_at": now.isoformat(),
            "expires_at": (now + timedelta(hours=args.ttl_hours)).isoformat(),
            "planning_budget_usd": args.budget_usd,
            "budget_enforced": False, "ttl_enforced": False,
            "source": source, "files": files,
            "artifact_digest": digest(json.dumps(files, sort_keys=True).encode()),
        }
        write_json(staging / "run.json", manifest)
        write_json(staging / "evidence.json", {
            "schema_version": 1, "run_id": args.run_id,
            "artifact_digest": manifest["artifact_digest"],
            "checks": {gate: {"status": "pending", "artifacts": []} for gate in GATES},
        })
        (staging / "evidence").mkdir()
        staging.rename(destination)
        return destination
    except BaseException:
        shutil.rmtree(staging)
        raise


def resolve_run(run_id, root=ROOT):
    if not re.fullmatch(r"[a-z][a-z0-9-]{2,47}", run_id):
        raise RangeError("Invalid run ID")
    path = root / ".ranges/runs" / run_id
    if not path.is_dir() or path.is_symlink():
        raise RangeError("Run not found")
    return path


def inspect_run(path):
    manifest = read_json(path / "run.json")
    files = inventory(path / "artifacts")
    if files != manifest["files"] or digest(json.dumps(files, sort_keys=True).encode()) != manifest["artifact_digest"]:
        raise RangeError("Baseline artifacts changed; prepare a new run")
    return manifest


def assess(path):
    manifest = inspect_run(path)
    if (path / "evidence").is_symlink():
        raise RangeError("Evidence directory cannot be a symlink")
    evidence = read_json(path / "evidence.json")
    if (evidence.get("schema_version") != 1 or evidence.get("run_id") != manifest["run_id"]
            or evidence.get("artifact_digest") != manifest["artifact_digest"]):
        raise RangeError("Evidence does not belong to this run baseline")
    checks = evidence.get("checks", {})
    if set(checks) != set(GATES):
        raise RangeError("Evidence must include every lifecycle gate")
    incomplete = []
    for gate in GATES:
        check = checks[gate]
        if check.get("status") not in {"pending", "pass", "fail"}:
            raise RangeError(f"Invalid status for {gate}")
        refs = check.get("artifacts", [])
        if check["status"] != "pass" or not refs:
            incomplete.append(gate)
        for ref in refs:
            relative = PurePosixPath(ref["path"])
            if relative.is_absolute() or ".." in relative.parts or not relative.parts or relative.parts[0] != "evidence":
                raise RangeError("Evidence files must live under this run's evidence directory")
            file = path.joinpath(*relative.parts)
            if not file.resolve().is_relative_to((path / "evidence").resolve()) or file.is_symlink():
                raise RangeError("Evidence path escapes the run")
            if not file.is_file() or file.stat().st_size == 0 or digest(file.read_bytes()) != ref["sha256"]:
                raise RangeError(f"Missing or changed evidence for {gate}")
    return {"run_id": manifest["run_id"], "evidence_complete": not incomplete,
            "incomplete_gates": incomplete, "baseline_certified": False,
            "note": "Checks artifact completeness and integrity, not whether reported results are true. Live review is required."}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("list", help="List candidate scenarios, OCI first")
    p = commands.add_parser("prepare", help="Create a local run bundle; never deploy")
    p.add_argument("scenario")
    p.add_argument("--run-id", required=True)
    p.add_argument("--seed", type=int, default=1)
    p.add_argument("--ttl-hours", type=float, default=4)
    p.add_argument("--budget-usd", type=float, required=True)
    p.add_argument("--source-archive", help="Use an existing archive matching sources.lock.json")
    for command in ("inspect", "commands", "assess"):
        p = commands.add_parser(command)
        p.add_argument("run_id")
    args = parser.parse_args(argv)
    try:
        if args.command == "list":
            result = catalog()
        elif args.command == "prepare":
            result = {"prepared": str(prepare(args)), "deployed": False}
        else:
            path = resolve_run(args.run_id)
            result = inspect_run(path)
            if args.command == "commands":
                result = {"cwd": str(path), "templates_only": True,
                          "steps": read_json(path / "artifacts/commands.json")}
                for step in result["steps"]:
                    step["display"] = shlex.join(step["argv"])
            elif args.command == "assess":
                result = assess(path)
        print(json.dumps(result, indent=2))
        if args.command == "assess" and not result["evidence_complete"]:
            return 2
        return 0
    except (RangeError, OSError, ValueError, KeyError, TypeError, tarfile.TarError,
            subprocess.CalledProcessError) as error:
        print(f"range: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
