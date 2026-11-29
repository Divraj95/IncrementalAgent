#!/usr/bin/env python3
"""Prepare all licensed game art. Requires Python 3, Pillow and the five owned ZIPs."""
import argparse
import json
from pathlib import Path
from tempfile import TemporaryDirectory

from import_minifantasy import archive_path, prepare
from import_ui import prepare_local
from verify_packs import FILES, OUTPUT, texture_hashes, verify


def main(packs: Path) -> None:
    # Complete and validate the whole conversion before updating the live
    # textures. Publish the manifest last so interrupted copies are detected.
    with TemporaryDirectory(dir=OUTPUT.parent) as temporary:
        stage = Path(temporary)
        prepare(packs, stage)
        prepare_local(archive_path(packs, "UI"), stage / "ui")
        manifest = {"version": 1, "sha256": texture_hashes(stage)}
        (stage / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
        verify(stage)
        for name in (*FILES, "manifest.json"):
            target = OUTPUT / name
            target.parent.mkdir(parents=True, exist_ok=True)
            (stage / name).replace(target)
    verify(OUTPUT)
    print(f"Prepared {len(FILES)} licensed textures. Open the project in Godot to import them.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--packs", required=True, type=Path, help="Directory containing the supplied ZIPs")
    try:
        main(parser.parse_args().packs)
    except (OSError, ValueError, KeyError) as error:
        raise SystemExit(f"Could not prepare the club's artwork: {error}")
