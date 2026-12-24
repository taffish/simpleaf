#!/usr/bin/env python3
"""Install explicit, checksum-pinned reference files; never replace old resources."""
import argparse
import ctypes
import errno
import fcntl
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
import uuid
sys.path.insert(0, "/opt/simpleaf/share")
from resource_validation import SCHEMA, VERSION, FILES, recipe_check, open_dir, list_names, file_identity, verify_fd, verify_member, verify_root


def write_new(fd, name, content):
    f = os.open(name, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o644, dir_fd=fd)
    with os.fdopen(f, "wb") as stream:
        stream.write(content)
        stream.flush()
        os.fsync(stream.fileno())
        os.fchmod(stream.fileno(), 0o644)


def ensure_parent(path):
    # Resolve an existing alias once, then descend with O_NOFOLLOW; never chmod parents.
    physical = path.resolve(strict=False)
    fd = open_dir("/")
    try:
        for name in physical.parts[1:]:
            try:
                child = open_dir(name, fd)
            except FileNotFoundError:
                os.mkdir(name, 0o755, dir_fd=fd)
                child = open_dir(name, fd)
                os.fchmod(child, 0o755)
            os.close(fd)
            fd = child
        return fd, physical
    except BaseException:
        os.close(fd)
        raise


def same_location(fd, path):
    check = open_dir(path)
    try:
        if (os.fstat(check).st_dev, os.fstat(check).st_ino) != (
                os.fstat(fd).st_dev, os.fstat(fd).st_ino):
            raise ValueError("resource parent changed; diagnostics retained")
    finally:
        os.close(check)


def rename_no_replace(parent, source, target_fd, target):
    # Linux-only installation; host-side verification is portable Python.
    libc = ctypes.CDLL(None, use_errno=True)
    rename = libc.renameat2
    rename.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint]
    rename.restype = ctypes.c_int
    if rename(parent, os.fsencode(source), target_fd, os.fsencode(target), 1) != 0:
        err = ctypes.get_errno()
        raise OSError(err, "atomic no-replace promotion refused: " + os.strerror(err))


def install(args, rec):
    requested = args.resource_root.absolute()
    if requested.is_symlink() and not requested.is_dir():
        raise ValueError("invalid/dangling root alias; nothing was changed")
    root = requested.resolve(strict=False)
    if root == Path("/") or root == Path.home() or not root.name:
        raise ValueError("choose a dedicated versioned resource directory")
    parent, physical = ensure_parent(root.parent)
    rootfd = lockfd = privatefd = stagefd = None
    stage = None
    promoted = False
    old_umask = os.umask(0o022)
    try:
        # Flock lifetime is the descriptor; an interrupted process leaves no stale held lock.
        # The persistent lock inode is intentionally never unlinked (avoids split-lock races).
        lockname = "." + root.name + ".simpleaf-install.lock"
        lockfd = os.open(lockname, os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW, 0o600, dir_fd=parent)
        import stat
        st = os.fstat(lockfd)
        if not stat.S_ISREG(st.st_mode) or st.st_nlink != 1 or st.st_uid != os.geteuid():
            raise ValueError("unsafe/foreign installation lock")
        try:
            fcntl.flock(lockfd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise ValueError("another installer holds the lock; retry when it exits")
        print("SIMPLEAF_RESOURCE_STAGE locked", flush=True)
        try:
            rootfd = open_dir(root.name, parent)
        except FileNotFoundError:
            os.mkdir(root.name, 0o755, dir_fd=parent)
            rootfd = open_dir(root.name, parent)
            os.fchmod(rootfd, 0o755)
        verify_fd(rootfd, allow_empty=True)
        if rec["id"] in list_names(rootfd):
            verify_member(rootfd, rec["id"], rec)
            print("SIMPLEAF_RESOURCE_ALREADY_READY " + rec["id"], flush=True)
            return
        free = os.fstatvfs(parent).f_bavail * os.fstatvfs(parent).f_frsize
        if free < rec["size"] + 64 * 1024 * 1024:
            raise ValueError("insufficient space for payload plus 64 MiB reserve")
        same_location(parent, physical)
        # The outer directory stays private even if killed during promotion.
        # Only its complete inner member will ever cross the visibility boundary.
        name = "." + root.name + ".simpleaf-stage-" + uuid.uuid4().hex
        os.mkdir(name, 0o700, dir_fd=parent)
        stage = name
        privatefd = open_dir(stage, parent)
        st = os.fstat(privatefd)
        if st.st_uid != os.geteuid() or stat.S_IMODE(st.st_mode) & 0o777 != 0o700:
            raise ValueError("storage must support private staging directories (0700)")
        os.mkdir("member", 0o700, dir_fd=privatefd)
        stagefd = open_dir("member", privatefd)
        print("SIMPLEAF_RESOURCE_STAGE preparing " + str(physical / stage), flush=True)
        if args.source:
            source = args.source.resolve(strict=True)
            sfd = os.open(source, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
            with os.fdopen(sfd, "rb") as inp:
                if not stat.S_ISREG(os.fstat(inp.fileno()).st_mode):
                    raise ValueError("source must be a regular file")
                outfd = os.open("data", os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW,
                                0o644, dir_fd=stagefd)
                with os.fdopen(outfd, "wb") as out:
                    shutil.copyfileobj(inp, out, 1024 * 1024)
                    out.flush()
                    os.fsync(out.fileno())
                    os.fchmod(out.fileno(), 0o644)
        else:
            if not args.allow_network:
                raise ValueError("network disabled: use --source FILE or explicit --allow-network")
            outfd = os.open("data", os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW,
                            0o644, dir_fd=stagefd)
            with os.fdopen(outfd, "wb") as out:
                child = subprocess.Popen(["curl", "--fail", "--location", "--proto", "=https",
                    "--proto-redir", "=https", "--connect-timeout", "20", "--max-time", "7200",
                    rec["url"]], stdout=out)
                try:
                    code = child.wait()
                finally:
                    if child.poll() is None:
                        child.terminate()
                        try:
                            child.wait(timeout=5)
                        except subprocess.TimeoutExpired:
                            child.kill()
                            child.wait(timeout=5)
                out.flush()
                os.fsync(out.fileno())
                os.fchmod(out.fileno(), 0o644)
            if code:
                raise ValueError("download failed with curl exit " + str(code))
        if file_identity(stagefd, "data") != {"size": rec["size"], "sha256": rec["sha256"]}:
            raise ValueError("payload checksum/size mismatch; old resources untouched")
        write_new(stagefd, "recipe.json", (json.dumps(rec, sort_keys=True, indent=2) + "\n").encode())
        notice = args.license_file.read_bytes()
        if not notice.strip() or len(notice) > 1024 * 1024:
            raise ValueError("license notice must be nonempty and at most 1 MiB")
        write_new(stagefd, "LICENSE.txt", notice)
        ready = {"schema": SCHEMA, "simpleaf": VERSION,
                 "files": {name: file_identity(stagefd, name) for name in FILES - {"READY.json"}}}
        write_new(stagefd, "READY.json", (json.dumps(ready, sort_keys=True, indent=2) + "\n").encode())
        os.fsync(stagefd)
        same_location(parent, physical)
        same_location(rootfd, root)
        # Revalidate the entire existing root before publishing a new member.
        verify_fd(rootfd, allow_empty=True)
        os.fchmod(stagefd, 0o755)
        print("SIMPLEAF_RESOURCE_STAGE promoting " + rec["id"], flush=True)
        rename_no_replace(privatefd, "member", rootfd, rec["id"])
        promoted = True
        os.fsync(rootfd)
        verify_fd(rootfd)
        # Never recurse or remove an older attempt. A late error can leave
        # an empty private directory alongside the already published member.
        same_location(privatefd, physical / stage)
        os.rmdir(stage, dir_fd=parent)
        print("SIMPLEAF_RESOURCE_READY " + str(root / rec["id"]), flush=True)
    finally:
        try:
            if stage is not None and not promoted:
                try:
                    print("SIMPLEAF_RESOURCE_DIAGNOSTICS retained " + str(physical / stage) +
                          "; check the target before retrying; no old files are deleted", file=sys.stderr, flush=True)
                except OSError:
                    pass  # A closed diagnostics pipe must not keep the installation lock held.
        finally:
            for fd in (stagefd, privatefd, rootfd, lockfd, parent):
                if fd is not None:
                    os.close(fd)
            os.umask(old_umask)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--resource-root", type=Path, required=True)
    p.add_argument("--recipe", type=Path, help="one explicit member with URL, size, SHA256 and license")
    p.add_argument("--source", type=Path, help="authorized local payload, used without network")
    p.add_argument("--license-file", type=Path, help="full resource license/attribution notice")
    p.add_argument("--allow-network", action="store_true")
    p.add_argument("--confirm-license", action="store_true", help="confirm applicable resource terms, not a license grant")
    p.add_argument("--system-wide", action="store_true", help="require recipe sharing scope internal or redistributable")
    p.add_argument("--verify", action="store_true")
    p.add_argument("--dry-run", action="store_true", help="exact plan only; no writes or network")
    a = p.parse_args()
    if a.verify:
        print(json.dumps(verify_root(a.resource_root), indent=2))
        print("SIMPLEAF_RESOURCE_VERIFY_PASS")
        return
    if not a.recipe:
        p.error("--recipe is required; no implicit selection or whole-catalog download")
    rec = recipe_check(json.loads(a.recipe.read_text()))
    if a.system_wide and rec["sharing"] == "personal":
        p.error("this resource is not permitted for system-wide sharing")
    if a.dry_run:
        print(json.dumps({"schema": SCHEMA, "simpleaf": VERSION, "resource": rec,
            "root": str(a.resource_root), "network": bool(a.allow_network and not a.source),
            "required_free_bytes": rec["size"] + 64 * 1024 * 1024,
            "replacement": "never", "resume": "retry from fresh private stage; old diagnostics retained"}, indent=2))
        return
    if not a.confirm_license or not a.license_file:
        p.error("review applicable terms, provide --license-file and --confirm-license before installation")
    install(a, rec)


if __name__ == "__main__":
    def interrupted(sig, _frame):
        raise SystemExit(128 + sig)
    for sig in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
        signal.signal(sig, interrupted)
    try:
        main()
    except (ValueError, OSError) as exc:
        print("SIMPLEAF_RESOURCE_ERROR " + str(exc), file=sys.stderr, flush=True)
        sys.exit(2)
