#!/usr/bin/env python3
"""Verify that Git LFS assets are materialized before opening Godot."""

import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
POINTER = b"version https://git-lfs.github.com/spec/v1"


def main() -> int:
    if not shutil.which("git-lfs"):
        print("Git LFS manca. Installalo e inizializzalo con git lfs install.", file=sys.stderr)
        return 1
    result = subprocess.run(
        ["git", "lfs", "ls-files", "--name-only"],
        cwd=ROOT, text=True, capture_output=True,
    )
    if result.returncode:
        print(result.stderr, file=sys.stderr)
        return 1
    paths = result.stdout.splitlines()
    invalid = []
    for name in paths:
        path = ROOT / name
        try:
            with path.open("rb") as asset:
                if asset.read(len(POINTER)) == POINTER:
                    invalid.append(name)
        except OSError:
            invalid.append(name)
    if invalid:
        print("Godot non va aperto: mancano asset Git LFS o sono ancora puntatori.", file=sys.stderr)
        for name in invalid:
            print(f"  {name}", file=sys.stderr)
        print("Esegui git lfs pull, poi ripeti il controllo.", file=sys.stderr)
        return 1
    print(f"Asset Git LFS pronti ({len(paths)} file).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
