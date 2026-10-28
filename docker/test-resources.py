#!/usr/bin/env python3
"""Synthetic resource contract tests, usable through an actual TAFFISH wrapper."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import shlex
import signal
import subprocess
import tempfile


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--wrapper")
    p.add_argument("--work-root", type=Path)
    a = p.parse_args()
    base = Path(tempfile.mkdtemp(prefix="simpleaf resources ", dir=a.work_root))
    prefix = [a.wrapper, "simpleaf-resources"] if a.wrapper else ["simpleaf-resources"]
    count = 0
    def restore_file(path, content):
        # Replace with a complete new inode, including on shared VM filesystems.
        temporary = path.with_name(path.name + ".restored")
        with temporary.open("xb") as stream:
            stream.write(content)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, path)
    def run(label, *args, ok=True):
        nonlocal count
        values = list(map(str, args))
        if a.wrapper:
            values = list(map(shlex.quote, values))
        r = subprocess.run(prefix + values, cwd=base, text=True,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90)
        (base / (label + ".log")).write_text(r.stdout)
        if (r.returncode == 0) != ok:
            raise AssertionError(f"{label}: rc={r.returncode}\n{r.stdout}")
        count += 1
        print(f"RESOURCE_CASE_PASS {label} rc={r.returncode}", flush=True)
        return r
    data = base / "permit with spaces.txt"
    data.write_bytes(b"AAAAAAAAAAAAAAAA\nCCCCCCCCCCCCCCCC\n")
    notice = base / "license.txt"
    notice.write_text("Synthetic fixture created for TAFFISH tests; CC0-1.0.\n")
    recipe = base / "recipe.json"
    rec = {"id": "synthetic-v1", "version": "1", "kind": "permit-list",
        "url": "https://example.invalid/synthetic-v1.txt",
        "size": data.stat().st_size, "sha256": hashlib.sha256(data.read_bytes()).hexdigest(),
        "license": "CC0-1.0", "license_url": "https://creativecommons.org/publicdomain/zero/1.0/",
        "attribution": "TAFFISH synthetic fixture, not a biological reference", "sharing": "redistributable"}
    recipe.write_text(json.dumps(rec))
    root = base / "prepared root"
    setup = ["--resource-root", root, "--recipe", recipe, "--source", data,
             "--license-file", notice, "--confirm-license", "--system-wide"]
    run("help", "--help")
    run("dry-run", *setup, "--dry-run")
    assert not root.exists()
    run("install", *setup)
    saved = {q.name: q.read_bytes() for q in (root / rec["id"]).iterdir()}
    run("verify", "--resource-root", root, "--verify")
    run("idempotent", *setup)
    assert saved == {q.name: q.read_bytes() for q in (root / rec["id"]).iterdir()}
    alias = base / "root alias"
    alias.symlink_to(root)
    run("valid-alias", "--resource-root", alias, "--verify")
    run("valid-alias-reuse", "--resource-root", alias, *setup[2:])
    dangling = base / "dangling"
    dangling.symlink_to(base / "does-not-exist")
    run("dangling-alias", "--resource-root", dangling, *setup[2:], ok=False)
    assert dangling.is_symlink() and not dangling.exists()
    # An invalid unrelated member must prevent installing or reusing any member.
    broken = root / "broken"
    broken.mkdir()
    run("bad-sibling-verify", "--resource-root", root, "--verify", ok=False)
    run("bad-sibling-reuse", *setup, ok=False)
    broken.rmdir()
    installed = root / rec["id"] / "data"
    installed.write_bytes(b"")
    run("zero-byte-member", *setup, ok=False)
    restore_file(installed, saved["data"])
    run("repair-retry", *setup)
    outside = base / "outside"
    outside.write_bytes(b"KEEP\n")
    installed.unlink()
    installed.symlink_to(outside)
    run("payload-symlink", *setup, ok=False)
    assert outside.read_bytes() == b"KEEP\n"
    installed.unlink()
    installed.write_bytes(saved["data"])
    recovery = base / ".prepared root.simpleaf-stage-old"
    recovery.mkdir()
    (recovery / "keep").write_bytes(b"old-stage\n")
    run("old-stage-preserved", *setup)
    assert (recovery / "keep").read_bytes() == b"old-stage\n"
    # Failed installs retain diagnostics and cannot replace the existing member.
    rec["id"] = "second-v1"
    recipe.write_text(json.dumps(rec))
    data.write_bytes(b"")
    run("bad-source", *setup, ok=False)
    assert not (root / "second-v1").exists()
    assert (root / "synthetic-v1" / "data").read_bytes() == saved["data"]
    restore_file(data, saved["data"])
    run("failed-recovery", *setup)
    run("recovered-idempotent", *setup)
    # Metadata corruption, extra files and changed identities fail closed.
    (root / "second-v1" / "extra").write_text("bad")
    run("extra-file", "--resource-root", root, "--verify", ok=False)
    (root / "second-v1" / "extra").unlink()
    rec["version"] = "2"
    recipe.write_text(json.dumps(rec))
    run("identity-conflict", *setup, ok=False)
    run("all-members-final", "--resource-root", root, "--verify")
    if os.geteuid() == 0:
        # Non-root refusal is tested by the separate non-root and shared-wrapper matrix.
        pass
    print(f"SIMPLEAF_RESOURCE_TEST_PASS {count} evidence={base}", flush=True)
    # Keep wrapper receipts on the host; direct ephemeral smoke removes only its own root.
    if not a.wrapper:
        shutil.rmtree(base)


if __name__ == "__main__":
    main()
