import importlib.util
import os
import tempfile
import unittest
from pathlib import Path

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


if __name__ == "__main__":
    unittest.main()
