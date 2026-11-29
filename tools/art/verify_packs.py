#!/usr/bin/env python3
"""Validate the prepared production textures before a desktop release."""
from hashlib import sha256
import json
from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[2] / "art/minifantasy"
SPECIES = ("fox", "badger", "hedgehog", "squirrel", "wolf")
FILES = (
    *(f"racers/{species}_{pose}.png" for species in SPECIES for pose in ("portrait", "run")),
    "effects/call_sparkle.png", "officials/steward.png", "ui/button_mask.png", "ui/panel_mask.png",
)


def texture_hashes(folder: Path) -> dict:
    return {name: sha256((folder / name).read_bytes()).hexdigest() for name in FILES}


def verify(folder: Path) -> None:
    expected = json.loads((folder / "manifest.json").read_text())
    if expected != {"version": 1, "sha256": texture_hashes(folder)}:
        raise ValueError("Prepared texture checksums differ from the manifest. Run prepare_packs.py again.")


if __name__ == "__main__":
    try:
        verify(OUTPUT)
    except (OSError, ValueError) as error:
        raise SystemExit(f"Prepared game art verification failed: {error}")
    print(f"Verified {len(FILES)} prepared Minifantasy textures.")
