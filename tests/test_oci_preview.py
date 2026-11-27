"""Test the actual OCI-only export boundary without cloud operations."""

import argparse
import ast
import hashlib
import json
from pathlib import Path
import re
import tempfile
import unittest
from unittest.mock import patch
import zipfile

from ranges import compose, release, run


class OciPreviewTests(unittest.TestCase):
    def setUp(self):
        scratch = run.ROOT / ".ranges/tests"
        scratch.mkdir(parents=True, exist_ok=True)
        self.tmp = tempfile.TemporaryDirectory(dir=scratch)
        self.root = Path(self.tmp.name)
        for name, data in release.selected_files(run.ROOT).items():
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        (self.root / "PUBLIC_MANIFEST.json").write_text(json.dumps({"source_revision": "a" * 40}))

    def tearDown(self):
        self.tmp.cleanup()

    def args(self, scenario="oci-object-exposure", run_id="oci-test"):
        return argparse.Namespace(scenario=scenario, run_id=run_id, seed=1,
                                  ttl_hours=1, budget_usd=1, source_archive=None)

    def test_catalog_is_only_oci_and_refuses_other_providers(self):
        self.assertEqual([e["id"] for e in run.catalog(self.root)], ["oci-object-exposure"])
        for name in ("aws-cloud-breach-s3", "aws-iam-enumeration", "azure-datafactory-secrets"):
            with self.subTest(name=name), patch.object(run, "urlopen", side_effect=AssertionError("Network forbidden")):
                with self.assertRaises(run.RangeError):
                    run.prepare(self.args(name), self.root)
        self.assertFalse((self.root / ".ranges/runs").exists())

    def test_preview_profile_rejects_catalog_expansion(self):
        catalog = run.read_json(self.root / "ranges/catalog.json")
        catalog["scenarios"].append(dict(catalog["scenarios"][0], id="aws-injected", cloud="aws"))
        run.write_json(self.root / "ranges/catalog.json", catalog)
        with self.assertRaises(run.RangeError):
            run.catalog(self.root)

    def test_prepare_works_without_optional_adapter_git_or_network(self):
        with patch.object(run, "urlopen", side_effect=AssertionError("Network forbidden")), \
                patch.object(run.subprocess, "check_output", side_effect=AssertionError("Git forbidden")):
            path = run.prepare(self.args(), self.root)
        self.assertFalse((path / "artifacts/orchestrator/ranges/cloudgoat_adapter.py").exists())
        self.assertFalse((path / "runtime").exists())
        manifest = run.inspect_run(path)
        self.assertFalse(manifest["budget_enforced"])
        self.assertFalse(manifest["ttl_enforced"])
        self.assertEqual(run.assess(path)["incomplete_gates"], list(run.GATES))
        (path / "state-marker").write_text("preserve")
        with self.assertRaises(run.RangeError):
            run.prepare(self.args(), self.root)
        self.assertEqual((path / "state-marker").read_text(), "preserve")

    def test_oci_commands_use_reviewed_plan_and_original_stack(self):
        commands = run.render_commands(run.catalog(self.root)[0])
        self.assertIn("FROM_PLAN_JOB_ID", commands[2]["argv"])
        self.assertIn("<SAME_STACK_OCID>", commands[3]["argv"])
        self.assertTrue(all(step["argv"][0] == "oci" for step in commands))

    def test_oci_recipe_compiles_without_deploying_or_scoring(self):
        recipe = run.read_json(self.root / "ranges/recipes/oci-local-pilot.json")
        entries = run.catalog(self.root)
        first = compose.compile_recipe(recipe, "local-one", entries)
        self.assertEqual(first, compose.compile_recipe(recipe, "local-one", entries))
        self.assertEqual(len(first["runs"]), 1)
        for field in ("ready_for_live_ctf", "changes_infrastructure", "flags_seeded", "budget_enforced", "ttl_enforced"):
            self.assertFalse(first[field])
        recipe["scenario_ids"] = ["aws-cloud-breach-s3"]
        with self.assertRaises(run.RangeError):
            compose.validate_recipe(recipe, entries)

    def test_export_has_no_optional_runtime_and_only_stdlib_imports(self):
        self.assertFalse(any((self.root / name).exists() for name in (
            "ranges/cloudgoat_adapter.py", "ranges/cloudgoat-requirements.txt",
            "ranges/sources.lock.json", "tests/test_cloudgoat_integration.py",
            "ranges/recipes/oci-aws-pilot.json")))
        import sys
        permitted = set(sys.stdlib_module_names) | {"ranges"}
        for file in self.root.rglob("*.py"):
            tree = ast.parse(file.read_text())
            for node in ast.walk(tree):
                names = ([a.name for a in node.names] if isinstance(node, ast.Import)
                         else [node.module] if isinstance(node, ast.ImportFrom) and node.module else [])
                for name in names:
                    self.assertIn(name.split(".")[0], permitted, str(file.relative_to(self.root)))

    def test_export_doc_links_resolve_and_no_package_install_is_documented(self):
        for file in self.root.rglob("*.md"):
            text = file.read_text()
            self.assertNotRegex(text, r"(?:pip|bun|npm) install|runtime/venv|oci-aws-pilot")
            for target in re.findall(r"\[[^\]]*\]\(([^)]+)\)", text):
                target = target.split("#")[0]
                if target and "://" not in target and not target.startswith("mailto:"):
                    self.assertTrue((file.parent / target).exists(), f"{file.name}: {target}")

    def test_reexport_is_stable_and_catalog_hashes_match(self):
        first = release.build(self.root, self.root / "first.zip")
        second = release.build(self.root, self.root / "second.zip")
        self.assertEqual(first["sha256"], second["sha256"])
        with zipfile.ZipFile(first["archive"]) as z:
            manifest = json.loads(z.read("ocigoat/PUBLIC_MANIFEST.json"))
            self.assertEqual(manifest["release_profile"], "oci-local")
            self.assertEqual(manifest["intended_repository"], "https://github.com/kascadeceo/OCIGoat")
            self.assertFalse(manifest["publication_approved"])
            for name, checksum in manifest["files"].items():
                self.assertEqual(hashlib.sha256(z.read("ocigoat/" + name)).hexdigest(), checksum)
