"""Share deployed Claude skills with local profiles, preserving profile overrides."""

import errno
import os
import secrets
import sys
from contextlib import ExitStack, suppress
from pathlib import Path


PROFILES = (".claude-glimmer", ".claude-qwen4", ".claude-nexus", ".claude-glimmer-dmix", ".claude-magnitude")
STATE = ".apm-claude-profile-skills"
DIRECTORY = os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW


def link_target(skills_fd, name):
    try:
        return os.readlink(name, dir_fd=skills_fd)
    except OSError as exc:
        if exc.errno not in (errno.EINVAL, errno.ENOENT):
            raise
        return None


def remove_empty_slot(state_fd, slot):
    try:
        os.rmdir(slot, dir_fd=state_fd)
    except OSError as exc:
        if exc.errno != errno.ENOTEMPTY:
            raise


def entry_identity(directory_fd, name):
    info = os.stat(name, dir_fd=directory_fd, follow_symlinks=False)
    return info.st_dev, info.st_ino, info.st_mtime_ns


def prune_link(skills_fd, state_fd, profile, name, target):
    try:
        candidate = entry_identity(skills_fd, name)
    except FileNotFoundError:
        return False
    if link_target(skills_fd, name) != target:
        return False

    # Capture the entry before unlinking so a replacement at its public path survives.
    slot = secrets.token_hex(16)
    os.mkdir(slot, mode=0o700, dir_fd=state_fd)
    with ExitStack() as stack:
        stack.callback(remove_empty_slot, state_fd, slot)
        slot_fd = os.open(slot, DIRECTORY, dir_fd=state_fd)
        stack.callback(os.close, slot_fd)
        try:
            os.rename(name, name, src_dir_fd=skills_fd, dst_dir_fd=slot_fd)
        except FileNotFoundError:
            return False
        if entry_identity(slot_fd, name) != candidate or link_target(slot_fd, name) != target:
            sys.exit(f"error: changed during pruning, preserved at {profile / STATE / slot / name}")
        os.unlink(name, dir_fd=slot_fd)
        return True


def sync_profile(profile, source):
    # Pin both directories so a concurrent replacement cannot redirect writes.
    with ExitStack() as stack:
        root = profile / "skills"
        try:
            profile_fd = os.open(profile, DIRECTORY)
            stack.callback(os.close, profile_fd)
            with suppress(FileExistsError):
                os.mkdir("skills", dir_fd=profile_fd)
            skills_fd = os.open("skills", DIRECTORY, dir_fd=profile_fd)
            stack.callback(os.close, skills_fd)
            with suppress(FileExistsError):
                os.mkdir(STATE, mode=0o700, dir_fd=profile_fd)
            state_fd = os.open(STATE, DIRECTORY, dir_fd=profile_fd)
            stack.callback(os.close, state_fd)
        except OSError as exc:
            if exc.errno not in (errno.ELOOP, errno.ENOTDIR):
                raise
            print(f"warning: skipping {root}: expected plain directories", file=sys.stderr)
            return

        # App-owned symlinks such as ego-browser may resolve outside HOME.
        eligible = {
            skill.name
            for skill in source.iterdir()
            if not skill.name.startswith(".") and not skill.is_symlink() and (skill / "SKILL.md").is_file()
        }
        linked = removed = 0
        for name in sorted(eligible | set(os.listdir(skills_fd))):
            if name.startswith("."):
                continue
            # Use a reserved path component to distinguish our links from manual ones.
            direct = os.path.relpath(source / name, root)
            target = f"../{STATE}/{direct}"
            if name not in eligible:
                removed += prune_link(skills_fd, state_fd, profile, name, target)
                continue
            try:
                os.symlink(target, name, dir_fd=skills_fd)
                linked += 1
            except FileExistsError:
                if link_target(skills_fd, name) not in (target, direct):
                    print(f"warning: keeping existing {root / name}", file=sys.stderr)
        print(f"{root}: linked {linked} new skills, removed {removed} stale links")


def main():
    home = Path.home()
    source = home / ".claude/skills"
    for name in PROFILES:
        profile = home / name
        if not os.path.lexists(profile):
            continue
        if not source.is_dir():
            sys.exit(f"error: missing Claude skills directory: {source}")
        sync_profile(profile, source)


if __name__ == "__main__":
    main()
