import contextlib
import importlib.util
import io
import json
import os
import subprocess
import sys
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
    def test_apm_claude_target_is_not_a_profile_destination(self):
        self.assertNotIn(".claude", module.PROFILES)
        home = Path(tempfile.gettempdir()) / "apm-test-home"
        with mock.patch.object(module.Path, "home", return_value=home), mock.patch.object(
            module, "sync"
        ) as sync:
            module.main()
        sync.assert_called_once_with(
            home / ".claude" / "skills", [home / name for name in module.PROFILES]
        )

    def test_linked_profile_and_skills_roots_do_not_block_other_profiles(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "source"
            (source / "sample").mkdir(parents=True)
            (source / "sample" / "SKILL.md").write_text("source")
            actual = root / "actual"
            actual.mkdir()
            linked_profile = root / "linked-profile"
            linked_skills = root / "linked-skills"
            linked_skills.mkdir()
            for dest in (linked_profile, linked_skills / "skills"):
                subprocess.run(
                    ["cmd.exe", "/d", "/c", "mklink", "/J", str(dest), str(actual)],
                    check=True,
                    stdout=subprocess.DEVNULL,
                )
            valid = root / "valid"
            valid.mkdir()
            module.sync(source, [linked_profile, linked_skills, valid])
            self.assertTrue((valid / "skills" / "sample").is_junction())
            self.assertFalse((actual / "sample").exists())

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

    def test_invalid_local_skill_does_not_block_other_skills_or_profiles(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "source"
            for name in ("a", "b", "c"):
                (source / name).mkdir(parents=True)
                (source / name / "SKILL.md").write_text(name)
            first, second = root / "first", root / "second"
            (first / "skills" / "b").mkdir(parents=True)
            second.mkdir()
            with self.assertRaises(RuntimeError):
                module.sync(source, [first, second])
            for name in ("a", "c"):
                self.assertTrue((first / "skills" / name).is_junction())
            for name in ("a", "b", "c"):
                self.assertTrue((second / "skills" / name).is_junction())
            self.assertFalse((first / "skills" / "b" / "SKILL.md").exists())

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

    def test_replaced_directory_detaches_old_ownership(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            for name in ("sample", "keep"):
                (source / name).mkdir(parents=True)
                (source / name / "SKILL.md").write_text(name)
            profile.mkdir()
            module.sync(source, [profile])
            dest = profile / "skills" / "sample"
            os.rmdir(dest)
            dest.mkdir()
            (dest / "SKILL.md").write_text("local")
            module.sync(source, [profile])
            (dest / "SKILL.md").unlink()
            dest.rmdir()
            subprocess.run(
                [
                    "cmd.exe",
                    "/d",
                    "/c",
                    "mklink",
                    "/J",
                    str(dest),
                    str(source / "sample"),
                ],
                check=True,
                stdout=subprocess.DEVNULL,
            )
            (source / "sample").rename(root / "moved")
            module.sync(source, [profile])
            self.assertTrue(dest.is_junction())

    def test_interrupted_prune_recovers_on_next_sync(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            (source / "sample").mkdir(parents=True)
            (source / "sample" / "SKILL.md").write_text("source")
            profile.mkdir()
            module.sync(source, [profile])
            (source / "sample").rename(root / "moved")
            with (
                mock.patch.object(module.os, "rmdir", side_effect=OSError("busy")),
                self.assertRaises(OSError),
            ):
                module.sync(source, [profile])
            staged = profile / module.STATE / ".prune-sample"
            self.assertTrue(staged.is_junction())
            module.sync(source, [profile])
            self.assertFalse(os.path.lexists(staged))
            self.assertEqual((root / "moved" / "SKILL.md").read_text(), "source")

    def test_interrupted_marker_write_never_claims_the_link(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            (source / "sample").mkdir(parents=True)
            (source / "sample" / "SKILL.md").write_text("source")
            profile.mkdir()
            rename = os.rename

            def fail_marker_rename(src, dst):
                if Path(src).name.startswith(".marker-"):
                    raise OSError("busy")
                rename(src, dst)

            with (
                mock.patch.object(module.os, "rename", side_effect=fail_marker_rename),
                self.assertRaises(OSError),
            ):
                module.sync(source, [profile])
            dest = profile / "skills" / "sample"
            self.assertTrue(dest.is_junction())
            self.assertFalse((profile / module.STATE / "sample.owned-v3").exists())
            module.sync(source, [profile])
            self.assertTrue(dest.is_junction())

    def test_interrupted_prune_restores_link_if_source_returns(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            (source / "sample").mkdir(parents=True)
            (source / "sample" / "SKILL.md").write_text("source")
            profile.mkdir()
            module.sync(source, [profile])
            (source / "sample").rename(root / "moved")
            with (
                mock.patch.object(module.os, "rmdir", side_effect=OSError("busy")),
                self.assertRaises(OSError),
            ):
                module.sync(source, [profile])
            (root / "moved").rename(source / "sample")
            module.sync(source, [profile])
            self.assertTrue((profile / "skills" / "sample").is_junction())
            self.assertFalse(os.path.lexists(profile / module.STATE / ".prune-sample"))

    def test_interrupted_prune_with_local_replacement_recovers(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            for name in ("sample", "keep"):
                (source / name).mkdir(parents=True)
                (source / name / "SKILL.md").write_text(name)
            profile.mkdir()
            module.sync(source, [profile])
            (source / "sample").rename(root / "moved")
            with (
                mock.patch.object(module.os, "rmdir", side_effect=OSError("busy")),
                self.assertRaises(OSError),
            ):
                module.sync(source, [profile])
            (root / "moved").rename(source / "sample")
            dest = profile / "skills" / "sample"
            dest.mkdir()
            (dest / "SKILL.md").write_text("local")
            module.sync(source, [profile])
            self.assertEqual((dest / "SKILL.md").read_text(), "local")
            self.assertFalse(os.path.lexists(profile / module.STATE / ".prune-sample"))
            (dest / "SKILL.md").unlink()
            dest.rmdir()
            module.sync(source, [profile])
            (source / "sample").rename(root / "moved")
            module.sync(source, [profile])
            self.assertFalse(os.path.lexists(dest))

    def test_recreated_junction_to_same_source_is_not_removed(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            for name in ("sample", "keep"):
                (source / name).mkdir(parents=True)
                (source / name / "SKILL.md").write_text(name)
            profile.mkdir()
            module.sync(source, [profile])
            dest = profile / "skills" / "sample"
            os.rmdir(dest)
            subprocess.run(
                [
                    "cmd.exe",
                    "/d",
                    "/c",
                    "mklink",
                    "/J",
                    str(dest),
                    str(source / "sample"),
                ],
                check=True,
                stdout=subprocess.DEVNULL,
            )
            (source / "sample").rename(root / "moved")
            module.sync(source, [profile])
            self.assertTrue(dest.is_junction())

    def test_junction_identity_is_stable_across_processes(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            (source / "sample").mkdir(parents=True)
            (source / "sample" / "SKILL.md").write_text("source")
            profile.mkdir()
            module.sync(source, [profile])
            marker = profile / module.STATE / "sample.owned-v3"
            record = json.loads(marker.read_text(encoding="utf-8"))
            command = (
                "import os,sys; s=os.lstat(sys.argv[1]); print(s.st_dev, s.st_ino)"
            )
            identity = subprocess.check_output(
                [
                    sys.executable,
                    "-I",
                    "-c",
                    command,
                    str(profile / "skills" / "sample"),
                ],
                text=True,
            ).strip()
            self.assertEqual(identity, f"{record['device']} {record['inode']}")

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

    def test_unicode_paths_work_with_non_unicode_output(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "日本語"
            source, profile = root / "source", root / "profile"
            (source / "sample").mkdir(parents=True)
            (source / "sample" / "SKILL.md").write_text("source")
            profile.mkdir()
            with (
                io.TextIOWrapper(io.BytesIO(), encoding="cp1252") as output,
                contextlib.redirect_stdout(output),
                contextlib.redirect_stderr(output),
            ):
                module.sync(source, [profile])
            self.assertTrue((profile / "skills" / "sample").is_junction())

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

    def test_manual_junction_created_before_publish_is_not_adopted(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            (source / "sample").mkdir(parents=True)
            (source / "sample" / "SKILL.md").write_text("source")
            profile.mkdir()
            dest = profile / "skills" / "sample"
            run = subprocess.run

            def create_competing_junction(*args, **kwargs):
                result = run(*args, **kwargs)
                run(
                    [
                        "cmd.exe",
                        "/d",
                        "/c",
                        "mklink",
                        "/J",
                        str(dest),
                        str(source / "sample"),
                    ],
                    check=True,
                    stdout=subprocess.DEVNULL,
                )
                return result

            with (
                mock.patch.object(
                    module.subprocess, "run", side_effect=create_competing_junction
                ),
                self.assertRaises(FileExistsError),
            ):
                module.sync(source, [profile])
            self.assertTrue(dest.is_junction())
            self.assertFalse((profile / module.STATE / "sample.owned-v3").exists())
            self.assertFalse(any((profile / module.STATE).glob(".create-*")))

    def test_replacement_before_recording_keeps_original_identity(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            for name in ("keep", "sample"):
                (source / name).mkdir(parents=True)
                (source / name / "SKILL.md").write_text(name)
            profile.mkdir()
            dest = profile / "skills" / "sample"
            mark_owned = module.mark_owned

            def replace_before_recording(marker, skill, info):
                if skill.name == "sample":
                    os.rmdir(dest)
                    subprocess.run(
                        ["cmd.exe", "/d", "/c", "mklink", "/J", str(dest), str(skill)],
                        check=True,
                        stdout=subprocess.DEVNULL,
                    )
                mark_owned(marker, skill, info)

            with mock.patch.object(
                module, "mark_owned", side_effect=replace_before_recording
            ):
                module.sync(source, [profile])
            (source / "sample").rename(root / "moved")
            module.sync(source, [profile])
            self.assertTrue(dest.is_junction())

    def test_failed_creation_can_be_retried(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            (source / "sample").mkdir(parents=True)
            (source / "sample" / "SKILL.md").write_text("source")
            profile.mkdir()
            with mock.patch.object(module.subprocess, "run") as run:
                run.return_value.returncode = 1
                run.return_value.stderr = b"access denied"
                with self.assertRaisesRegex(RuntimeError, "access denied"):
                    module.sync(source, [profile])
            module.sync(source, [profile])
            self.assertTrue((profile / "skills" / "sample").is_junction())

    def test_failed_creation_does_not_adopt_a_manual_junction(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source, profile = root / "source", root / "profile"
            for name in ("a", "keep"):
                (source / name).mkdir(parents=True)
                (source / name / "SKILL.md").write_text(name)
            profile.mkdir()
            with mock.patch.object(module.subprocess, "run") as run:
                run.return_value.returncode = 1
                run.return_value.stderr = b"access denied"
                with self.assertRaises(RuntimeError):
                    module.sync(source, [profile])
            (profile / module.STATE / "a.managed").write_text(
                module.path_key(source / "a"), encoding="utf-8"
            )
            manual = profile / "skills" / "a"
            subprocess.run(
                ["cmd.exe", "/d", "/c", "mklink", "/J", str(manual), str(source / "a")],
                check=True,
                stdout=subprocess.DEVNULL,
            )
            module.sync(source, [profile])
            (source / "a").rename(root / "moved")
            module.sync(source, [profile])
            self.assertTrue(manual.is_junction())


if __name__ == "__main__":
    unittest.main()
