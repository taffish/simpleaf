#!/usr/bin/env python3
"""Offline identity checks shared by automatic mounts and resource installation."""
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import sys
import time
from urllib.parse import urlsplit

SCHEMA = "taffish.simpleaf.resources.v1"
VERSION = "0.32.0"
SAFE = re.compile(r"[A-Za-z0-9][A-Za-z0-9._-]{0,120}\Z")
FILES = {"recipe.json", "data", "LICENSE.txt", "READY.json"}


def recipe_check(rec):
    if not isinstance(rec, dict):
        raise ValueError("recipe must be an object")
    for key in ("id", "version", "kind", "url", "sha256", "license", "license_url", "attribution", "sharing"):
        if not isinstance(rec.get(key), str) or not rec[key].strip():
            raise ValueError("missing recipe field: " + key)
    if not SAFE.fullmatch(rec["id"]) or not SAFE.fullmatch(rec["version"]):
        raise ValueError("unsafe member ID/version")
    if rec["kind"] not in {"permit-list", "sample-list", "probe-set", "reference"}:
        raise ValueError("unknown resource kind")
    if rec["sharing"] not in {"personal", "internal", "redistributable"}:
        raise ValueError("unknown sharing scope")
    if not re.fullmatch(r"[0-9a-f]{64}", rec["sha256"]):
        raise ValueError("expected lowercase SHA256")
    if type(rec.get("size")) is not int or rec["size"] <= 0:
        raise ValueError("recipe must specify an exact positive byte count")
    for key in ("url", "license_url"):
        u = urlsplit(rec[key])
        if u.scheme != "https" or not u.netloc or u.username or u.password or u.fragment:
            raise ValueError(key + " must be HTTPS without credentials or fragment")
    return rec


def open_dir(path, parent=None):
    return os.open(path, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=parent)


def list_names(fd):
    # A fresh open-file description avoids stale tmpfs directory cookies after rename.
    # Opening "." relative to the pinned descriptor does not re-traverse parent paths.
    fresh = open_dir(".", fd)
    try:
        return sorted(os.listdir(fresh))
    finally:
        os.close(fresh)


def snapshot(fd, name, max_size=None, digest_only=False):
    def stamp(st):
        return (st.st_dev, st.st_ino, st.st_size, st.st_mtime_ns, st.st_ctime_ns,
                st.st_mode, st.st_uid, st.st_gid, st.st_nlink)
    for attempt in range(3):
        f = os.open(name, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=fd)
        with os.fdopen(f, "rb") as stream:
            before = os.fstat(stream.fileno())
            if not stat.S_ISREG(before.st_mode) or before.st_nlink != 1:
                raise ValueError("expected a regular, non-hardlinked file: " + name)
            if max_size is not None and before.st_size > max_size:
                raise ValueError("metadata too large: " + name)
            if digest_only:
                h = hashlib.sha256()
                for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                    h.update(chunk)
                result = {"size": before.st_size, "sha256": h.hexdigest()}
            else:
                result = stream.read()
            after = os.fstat(stream.fileno())
            entry = os.stat(name, dir_fd=fd, follow_symlinks=False)
        if stamp(before) == stamp(after) == stamp(entry):
            return result
        # Shared-filesystem metadata may settle after a write. Reopen and reread
        # completely; never accept a changed read or retry a checksum mismatch.
        if attempt < 2:
            time.sleep(0.1 * (attempt + 1))
    raise ValueError("file changed during validation: " + name +
                     "; before=" + repr(stamp(before)) + "; after=" + repr(stamp(after)) +
                     "; entry=" + repr(stamp(entry)))


def read_file(fd, name, max_size=None):
    return snapshot(fd, name, max_size=max_size)


def file_identity(fd, name):
    return snapshot(fd, name, digest_only=True)


def verify_member(fd, name, expected=None):
    if not SAFE.fullmatch(name):
        raise ValueError("invalid member name: " + name)
    member = open_dir(name, fd)
    try:
        if set(list_names(member)) != FILES:
            raise ValueError("unexpected/missing files: " + name)
        rec = recipe_check(json.loads(read_file(member, "recipe.json", 65536)))
        if rec["id"] != name or (expected is not None and rec != expected):
            raise ValueError("member identity differs: " + name)
        ready = json.loads(read_file(member, "READY.json", 65536))
        if ready.get("schema") != SCHEMA or ready.get("simpleaf") != VERSION:
            raise ValueError("incompatible resource schema/version: " + name)
        if set(ready.get("files", {})) != FILES - {"READY.json"}:
            raise ValueError("incomplete ready inventory: " + name)
        for item, identity in ready["files"].items():
            if file_identity(member, item) != identity:
                raise ValueError("checksum/size mismatch: " + name + "/" + item)
        if ready["files"]["data"] != {"size": rec["size"], "sha256": rec["sha256"]}:
            raise ValueError("payload does not match recipe: " + name)
        if not read_file(member, "LICENSE.txt", 1024 * 1024).strip():
            raise ValueError("empty license notice: " + name)
        return rec
    finally:
        os.close(member)


def verify_fd(fd, allow_empty=False):
    names = list_names(fd)
    if not names and not allow_empty:
        raise ValueError("empty resource root")
    result = [verify_member(fd, name) for name in names]
    if list_names(fd) != names:
        raise ValueError("resource membership changed during validation")
    return result


def verify_root(path):
    # Root aliases may be valid symlinks, but no member or file may be a link.
    physical = Path(path).resolve(strict=True)
    fd = open_dir(physical)
    try:
        return verify_fd(fd)
    finally:
        os.close(fd)


if __name__ == "__main__":
    try:
        if len(sys.argv) != 2:
            raise ValueError("usage: resource_validation.py ROOT")
        verify_root(sys.argv[1])
    except (ValueError, OSError) as exc:
        print("SIMPLEAF_RESOURCE_ERROR " + str(exc), file=sys.stderr)
        sys.exit(2)
