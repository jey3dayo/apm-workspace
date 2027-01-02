import importlib.util
import os
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPT = (
    Path(__file__).resolve().parents[1] / "scripts" / "claude-profile-skills-windows.py"
)
spec = importlib.util.spec_from_file_location("profile_skills_windows", SCRIPT)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


@unittest.skipUnless(os.name == "nt", "Windows junctions are required")
class WindowsSyncTests(unittest.TestCase):
    def test_sync_preserves_existing_skills_and_links_new_ones(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            for name in ("existing", "new"):
                (source / name).mkdir(parents=True)
                (source / name / "SKILL.md").write_text(name)
            (profile / "skills" / "existing").mkdir(parents=True)
            (profile / "skills" / "existing" / "SKILL.md").write_text("local")
            module.sync(source, [profile])
            module.sync(source, [profile])
            self.assertEqual(
                (profile / "skills" / "existing" / "SKILL.md").read_text(), "local"
            )
            self.assertTrue((profile / "skills" / "new").is_junction())
            self.assertEqual(
                (profile / "skills" / "new" / "SKILL.md").read_text(), "new"
            )
            (source / "new" / "SKILL.md").write_text("updated")
            self.assertEqual(
                (profile / "skills" / "new" / "SKILL.md").read_text(), "updated"
            )

    def test_empty_source_does_not_create_profile_skills(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            source.mkdir()
            profile.mkdir()
            with self.assertRaises(RuntimeError):
                module.sync(source, [profile])
            self.assertFalse((profile / "skills").exists())

    def test_invalid_existing_skill_is_preserved_and_reported(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            (source / "sample").mkdir(parents=True)
            (source / "sample" / "SKILL.md").write_text("source")
            (profile / "skills" / "sample").mkdir(parents=True)
            with self.assertRaises(RuntimeError):
                module.sync(source, [profile])
            self.assertTrue((profile / "skills" / "sample").is_dir())

    def test_removed_skills_prune_only_managed_junctions(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            for name in ("managed", "manual"):
                (source / name).mkdir(parents=True)
                (source / name / "SKILL.md").write_text(name)
            (profile / "skills" / "manual").mkdir(parents=True)
            (profile / "skills" / "manual" / "SKILL.md").write_text("local")
            module.sync(source, [profile])
            (source / "managed").rename(root / "moved-managed")
            (source / "manual").rename(root / "moved-manual")
            module.sync(source, [profile])
            self.assertFalse(os.path.lexists(profile / "skills" / "managed"))
            self.assertEqual(
                (root / "moved-managed" / "SKILL.md").read_text(), "managed"
            )
            self.assertEqual(
                (profile / "skills" / "manual" / "SKILL.md").read_text(), "local"
            )

    def test_replaced_junction_is_not_removed(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            (source / "sample").mkdir(parents=True)
            (source / "sample" / "SKILL.md").write_text("source")
            profile.mkdir()
            module.sync(source, [profile])
            dest = profile / "skills" / "sample"
            os.rmdir(dest)
            manual = root / "manual"
            manual.mkdir()
            (manual / "SKILL.md").write_text("manual")
            subprocess.run(
                ["cmd.exe", "/d", "/c", "mklink", "/J", str(dest), str(manual)],
                check=True,
                stdout=subprocess.DEVNULL,
            )
            (source / "sample").rename(root / "moved")
            module.sync(source, [profile])
            self.assertTrue(dest.is_junction())
            self.assertEqual((dest / "SKILL.md").read_text(), "manual")

    def test_unicode_paths_work_with_utf8_mode(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "日本語"
            source, profile = root / "source", root / "profile"
            (source / "sample").mkdir(parents=True)
            (source / "sample" / "SKILL.md").write_text("source")
            profile.mkdir()
            module.sync(source, [profile])
            self.assertEqual(
                (profile / "skills" / "sample" / "SKILL.md").read_text(), "source"
            )

    def test_manually_created_junction_is_never_adopted(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            for name in ("manual", "managed"):
                (source / name).mkdir(parents=True)
                (source / name / "SKILL.md").write_text(name)
            (profile / "skills").mkdir(parents=True)
            manual = profile / "skills" / "manual"
            subprocess.run(
                [
                    "cmd.exe",
                    "/d",
                    "/c",
                    "mklink",
                    "/J",
                    str(manual),
                    str(source / "manual"),
                ],
                check=True,
                stdout=subprocess.DEVNULL,
            )
            module.sync(source, [profile])
            (source / "manual").rename(root / "moved-manual")
            module.sync(source, [profile])
            self.assertTrue(manual.is_junction())
            self.assertFalse(manual.exists())

    def test_failed_creation_can_be_retried(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            (source / "sample").mkdir(parents=True)
            (source / "sample" / "SKILL.md").write_text("source")
            profile.mkdir()
            with mock.patch.object(module.subprocess, "run") as run:
                run.return_value.returncode = 1
                with self.assertRaises(RuntimeError):
                    module.sync(source, [profile])
            module.sync(source, [profile])
            self.assertTrue((profile / "skills" / "sample").is_junction())


if __name__ == "__main__":
    unittest.main()
