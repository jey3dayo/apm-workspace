#!/usr/bin/env python3
"""Kernel-held HOME operation lock and native output protection (Unix only)."""

import fcntl
import hashlib
import os
import re
import stat
import subprocess
import sys
from pathlib import Path


def fail(message):
    raise RuntimeError(message)


def safe_directory(parent, name, *, create=False):
    if create:
        try:
            os.mkdir(name, 0o700, dir_fd=parent)
        except FileExistsError:
            pass
    descriptor = os.open(name, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=parent)
    info = os.fstat(descriptor)
    if info.st_uid != os.geteuid() or info.st_mode & 0o022:
        os.close(descriptor)
        fail(f"unsafe native operation directory: {name}")
    return descriptor


def home_descriptor(home):
    if str(Path(home).resolve(strict=True)) != home:
        fail("native HOME must be its physical absolute path")
    descriptor = os.open(home, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    info = os.fstat(descriptor)
    if info.st_uid != os.geteuid() or info.st_mode & 0o022:
        os.close(descriptor)
        fail("native HOME must be owned by this user and not writable by other users")
    return descriptor


def operation_lock(home, *, create):
    root = home_descriptor(home)
    try:
        cache = safe_directory(root, ".cache", create=create)
    finally:
        os.close(root)
    try:
        flags = os.O_RDWR | os.O_NOFOLLOW
        if create:
            flags |= os.O_CREAT
        descriptor = os.open("apm-native-operation.lock", flags, 0o600, dir_fd=cache)
    finally:
        os.close(cache)
    info = os.fstat(descriptor)
    if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1 or info.st_uid != os.geteuid() or info.st_mode & 0o077:
        os.close(descriptor)
        fail("native operation lock must be an owner-only plain file with one link")
    inherited = os.environ.get("APM_NATIVE_LOCK_FD")
    if inherited:
        if not inherited.isdecimal() or int(inherited) < 3:
            os.close(descriptor)
            fail("invalid inherited native operation lock descriptor")
        inherited_fd = int(inherited)
        inherited_info = os.fstat(inherited_fd)
        if (info.st_dev, info.st_ino) != (inherited_info.st_dev, inherited_info.st_ino):
            os.close(descriptor)
            fail("inherited native operation lock belongs to another HOME")
        os.close(descriptor)
        descriptor = inherited_fd
    elif not create:
        os.close(descriptor)
        fail("native operation lock is not inherited")
    try:
        fcntl.flock(descriptor, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        raw_pid = os.pread(descriptor, 64, 0).decode("ascii", "ignore").strip()
        os.close(descriptor)
        pid = int(raw_pid) if raw_pid.isdecimal() and int(raw_pid) > 0 else None
        command, elapsed = process_details(pid) if pid else ("unknown", "unknown")
        fail(
            f"another native operation is active for {home}: pid={pid or 'unknown'} "
            f"command={command} elapsed={elapsed}; wait for it to finish"
        )
    if not inherited:
        os.ftruncate(descriptor, 0)
        os.lseek(descriptor, 0, os.SEEK_SET)
        os.write(descriptor, f"{os.getpid()}\n".encode("ascii"))
    return descriptor


def clear_operation_owner(descriptor):
    os.ftruncate(descriptor, 0)
    os.lseek(descriptor, 0, os.SEEK_SET)


def mise_cache_directory():
    configured = os.environ.get("MISE_CACHE_DIR")
    if configured:
        return Path(configured).expanduser()
    xdg = os.environ.get("XDG_CACHE_HOME")
    if xdg:
        return Path(xdg).expanduser() / "mise"
    if sys.platform == "darwin":
        return Path.home() / "Library" / "Caches" / "mise"
    return Path.home() / ".cache" / "mise"


def process_details(pid):
    try:
        result = subprocess.run(
            ["ps", "-p", str(pid), "-o", "etime=", "-o", "comm="],
            check=False,
            capture_output=True,
            text=True,
            timeout=1,
        )
    except (OSError, subprocess.TimeoutExpired):
        return "unknown", "unknown"
    line = result.stdout.strip().splitlines()
    if result.returncode != 0 or not line:
        return "unknown", "unknown"
    match = re.match(r"^(\S+)\s+(.+)$", line[0])
    if not match:
        return "unknown", "unknown"
    return Path(match.group(2)).name or "unknown", match.group(1)


def check_mise_install_locks(cache=None):
    directory = Path(cache) if cache else mise_cache_directory()
    lock_directory = directory / "lockfiles"
    if not lock_directory.exists():
        return 0
    if lock_directory.is_symlink() or not lock_directory.is_dir():
        fail(f"unsafe mise lock directory: {lock_directory}")
    active = 0
    for entry in sorted(lock_directory.iterdir()):
        if not re.fullmatch(r"[0-9a-f]{1,16}", entry.name):
            continue
        try:
            descriptor = os.open(entry, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
        except FileNotFoundError:
            continue
        except OSError as error:
            fail(f"cannot inspect mise lock {entry.name}: {error}")
        try:
            info = os.fstat(descriptor)
            if not stat.S_ISREG(info.st_mode):
                continue
            try:
                fcntl.flock(descriptor, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError:
                raw_pid = os.read(descriptor, 64).decode("ascii", "ignore").strip()
                if not raw_pid.isdecimal() or int(raw_pid) < 1:
                    print(
                        f"mise lock active: pid=unknown command=unknown elapsed=unknown lock={entry.name} "
                        "(owner metadata unavailable; distribution is paused)",
                        file=sys.stderr,
                    )
                    active += 1
                    continue
                pid = int(raw_pid)
                command, elapsed = process_details(pid)
                print(
                    f"mise lock active: pid={pid} command={command} "
                    f"elapsed={elapsed} lock={entry.name}",
                    file=sys.stderr,
                )
                active += 1
            else:
                fcntl.flock(descriptor, fcntl.LOCK_UN)
        finally:
            os.close(descriptor)
    if active:
        return 1
    return 0


def check_opencode(home):
    descriptor = home_descriptor(home)
    try:
        for name in (".config", "opencode"):
            try:
                child = safe_directory(descriptor, name)
            except FileNotFoundError:
                return
            os.close(descriptor)
            descriptor = child
        try:
            info = os.stat("AGENTS.md", dir_fd=descriptor, follow_symlinks=False)
        except FileNotFoundError:
            return
        if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1 or info.st_uid != os.geteuid():
            fail("OpenCode guide must be a plain file owned by this user with one link")
    finally:
        os.close(descriptor)


def check_design_rule(home, repository, source_ref, previous_digest=""):
    relative = ".claude/rules/claude-md-design.md"
    target = Path(home) / relative
    if not target.exists() and not target.is_symlink():
        return
    known = subprocess.run(
        ["git", "-C", repository, "cat-file", "-e", f"{source_ref}^{{commit}}"],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False,
    )
    if known.returncode:
        fail(f"cannot check {target}: source commit {source_ref} is not available in {repository}")
    instruction = "catalog/.apm/instructions/claude-md-design.instructions.md"
    listed = subprocess.run(
        ["git", "-C", repository, "ls-tree", source_ref, "--", instruction],
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=False,
    )
    if listed.returncode:
        fail(f"cannot inspect the pinned design instruction at {source_ref}")
    if not listed.stdout:
        return
    for path in (target.parent.parent, target.parent, target):
        if path.is_symlink():
            fail(f"scoped catalog rule must use plain paths: {path}")
    info = target.stat()
    if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
        fail(f"scoped catalog rule must be a plain file with one link: {target}")
    content = target.read_bytes()
    source = subprocess.run(
        ["git", "-C", repository, "show", f"{source_ref}:{instruction}"],
        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=False,
    )
    if source.returncode:
        fail(f"cannot read the pinned design instruction at {source_ref}")
    parts = source.stdout.split(b"---\n", 2)
    scope = b'applyTo: "**/catalog/.apm/instructions/*.instructions.md"'
    if len(parts) != 3 or parts[0] or scope not in parts[1].splitlines():
        fail(f"cannot check {target}: the pinned design instruction has an unsupported scope")
    expected = b'---\npaths:\n  - "**/catalog/.apm/instructions/*.instructions.md"\n---\n\n' + parts[2].lstrip(b"\n")
    # The manual rule at f011e52 predates native instruction delivery; accept only its exact bytes.
    legacy_digest = "a841e2ca8eab805303d65e0acbb4cb6cdee0456120426b6e6e260388acef3fc0"
    digest = hashlib.sha256(content).hexdigest()
    if content == expected or digest in (legacy_digest, previous_digest):
        return
    fail(f"{target} differs from the pinned native rule, the previous deployment and the pristine manual rule; "
         "compare and move it aside before retrying (docs/native-distribution.md). Nothing was overwritten")


def main():
    command, home, *arguments = sys.argv[1:]
    if command == "check-mise-install-locks":
        cache = home if home else None
        return check_mise_install_locks(cache)
    if command == "check-opencode":
        check_opencode(home)
        return 0
    if command == "check-design-rule":
        check_design_rule(home, *arguments)
        return 0
    if command not in ("run", "check"):
        fail("unknown native HOME command")
    owns_lock = command == "run" and not os.environ.get("APM_NATIVE_LOCK_FD")
    descriptor = operation_lock(home, create=command == "run")
    if command == "check":
        return 0
    if not arguments:
        if owns_lock:
            clear_operation_owner(descriptor)
        fail("native operation lock needs a command")
    environment = dict(os.environ, APM_NATIVE_LOCK_FD=str(descriptor))
    try:
        result = subprocess.run(arguments, env=environment, pass_fds=(descriptor,), check=False)
    finally:
        if owns_lock:
            clear_operation_owner(descriptor)
    return result.returncode if result.returncode >= 0 else 128 - result.returncode


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, RuntimeError, ValueError) as error:
        print(f"error: native HOME protection: {error}", file=sys.stderr)
        sys.exit(1)
