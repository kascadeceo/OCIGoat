import argparse
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import zipfile

from ranges import release, run


class ReleaseTests(unittest.TestCase):
    def setUp(self):
        scratch = run.ROOT / ".ranges/tests"
        scratch.mkdir(parents=True, exist_ok=True)
        self.tmp = tempfile.TemporaryDirectory(dir=scratch)
        self.root = Path(self.tmp.name)
        for name in release.PUBLIC_FILES:
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes((run.ROOT / name).read_bytes())
        # Exported sources must work without Git metadata or credentials.
        (self.root / "PUBLIC_MANIFEST.json").write_text(json.dumps({"source_revision": "a" * 40}))

    def tearDown(self):
        self.tmp.cleanup()

    def test_excludes_private_material_and_has_matching_hashes(self):
        for name in (".env", "terraform.tfstate", "private.key", "docs/private-fixture.json"):
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("private fixture must stay out")
        result = release.build(self.root)
        with zipfile.ZipFile(result["archive"]) as archive:
            names = set(archive.namelist())
            self.assertEqual(names, {"ocigoat/" + n for n in release.PUBLIC_FILES}
                             | {"ocigoat/PUBLIC_MANIFEST.json"})
            manifest = json.loads(archive.read("ocigoat/PUBLIC_MANIFEST.json"))
            for name, checksum in manifest["files"].items():
                self.assertEqual(run.digest(archive.read("ocigoat/" + name)), checksum)
        self.assertFalse(result["published"])
        self.assertEqual(Path(result["archive"]).stat().st_mode & 0o777, 0o600)

    def test_missing_file_and_symlink_fail_closed(self):
        target = self.root / "README.md"
        target.rename(self.root / "original")
        with self.assertRaises(run.RangeError):
            release.selected_files(self.root)
        target.symlink_to(self.root / "original")
        with self.assertRaises(run.RangeError):
            release.selected_files(self.root)

    def test_secret_failure_redacts_values_and_leaves_no_archive(self):
        secret = "-----BEGIN " + "PRIVATE KEY-----"
        (self.root / "README.md").write_text(secret)
        with self.assertRaises(run.RangeError) as caught:
            release.build(self.root)
        self.assertNotIn(secret, str(caught.exception))
        self.assertFalse((self.root / ".ranges/public/ocigoat-oci-local-preview.zip").exists())

    def test_preserves_existing_output(self):
        first = release.build(self.root)
        before = Path(first["archive"]).read_bytes()
        with self.assertRaises(run.RangeError):
            release.build(self.root)
        self.assertEqual(Path(first["archive"]).read_bytes(), before)

    def test_invalid_source_revision_cannot_enter_manifest(self):
        (self.root / "PUBLIC_MANIFEST.json").write_text(json.dumps({"source_revision": "not-a-hash"}))
        with self.assertRaises(run.RangeError):
            release.build(self.root)

    def test_prepare_refuses_invalid_exported_revision(self):
        (self.root / "PUBLIC_MANIFEST.json").write_text(json.dumps({"source_revision": "not-a-hash"}))
        args = argparse.Namespace(scenario="oci-object-exposure", run_id="bad-provenance",
                                  seed=1, ttl_hours=1, budget_usd=1, source_archive=None)
        with self.assertRaises(run.RangeError):
            run.prepare(args, self.root)
        self.assertFalse((self.root / ".ranges/runs/bad-provenance").exists())

    def test_output_cannot_escape_checkout(self):
        with self.assertRaises(run.RangeError):
            release.build(self.root, self.root.parent / "outside.zip")

    def test_archive_is_repeatable(self):
        a = release.build(self.root, self.root / "first.zip")
        b = release.build(self.root, self.root / "second.zip")
        self.assertEqual(a["sha256"], b["sha256"])

    def test_exported_checkout_prepares_oci_without_git_or_network(self):
        args = argparse.Namespace(scenario="oci-object-exposure", run_id="public-smoke",
                                  seed=1, ttl_hours=1, budget_usd=1, source_archive=None)
        with patch.object(run.subprocess, "check_output", side_effect=AssertionError("Git prohibited")), \
                patch.object(run, "urlopen", side_effect=AssertionError("Network prohibited")):
            path = run.prepare(args, self.root)
        self.assertEqual(run.inspect_run(path)["source"]["repository_revision"], "a" * 40)
        self.assertFalse(run.assess(path)["evidence_complete"])


if __name__ == "__main__":
    unittest.main()
