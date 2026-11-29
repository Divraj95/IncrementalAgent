#!/usr/bin/env python3
"""Build the club's selected runner, race-effect and steward pixels from owned packs.

Only selected PNG data is read. The portrait generator's embedded images are
composited as ordinary image layers without executing the application's code.
"""
import argparse
import base64
from io import BytesIO
from pathlib import Path
import re
from zipfile import ZipFile

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ANIMALS = {
    "Wildlife": {"fox": "OrangeFox", "badger": "Badger", "hedgehog": "Hedgehog",
                 "squirrel": "Squirrel"},
    "Creatures": {"wolf": "Wolf"},
}
STEWARD_LAYERS = [
    "common_bg_green", "human_brown_base", "human_eyes_brown_round_1",
    "human_brown_nose_rounded", "human_brown_ears_normal", "human_brown_mouth_smile",
    "common_hair_black_short", "common_brows_black_confident", "common_clothes_blue_doublet",
    "common_hat_brown_leather_fedora",
]


def archive_path(packs: Path, fragment: str) -> Path:
    matches = sorted(packs.rglob(f"Minifantasy_{fragment}*.zip"))
    if len(matches) != 1:
        raise ValueError(f"Expected one {fragment} ZIP under {packs}, found {len(matches)}")
    return matches[0]


def member(archive: ZipFile, filename: str) -> bytes:
    matches = [p for p in archive.namelist() if Path(p).name == filename and not p.startswith("__MACOSX/")]
    if len(matches) != 1:
        raise ValueError(f"Expected one {filename} in {archive.filename}")
    return archive.read(matches[0])


def build_runner(sheet: Image.Image, directory: Path, species: str) -> None:
    # Row zero faces right. The source sheets store two, three or four poses.
    # A common bounding box retains authored movement within the 32px cells.
    frame_count = sheet.width // 32
    order = {2: [0, 1, 0, 1], 3: [0, 1, 2, 1], 4: [0, 1, 2, 3]}[frame_count]
    poses = [sheet.crop((i * 32, 0, (i + 1) * 32, 32)) for i in range(frame_count)]
    boxes = [p.getchannel("A").getbbox() for p in poses]
    if not all(boxes):
        raise ValueError(f"Empty pose in {species}")
    box = (min(b[0] for b in boxes), min(b[1] for b in boxes),
           max(b[2] for b in boxes), max(b[3] for b in boxes))
    w, h = box[2] - box[0], box[3] - box[1]
    # Small species keep their natural relative size. Every resize is integral.
    scale = min(4, 46 // w, 30 // h)
    strip = Image.new("RGBA", (192, 32))
    for output_index, source_index in enumerate(order):
        pose = poses[source_index].crop(box).resize((w * scale, h * scale), Image.Resampling.NEAREST)
        strip.alpha_composite(pose, (48 * output_index + (48 - pose.width) // 2, 30 - pose.height))
    strip.save(directory / f"{species}_run.png")
    portrait = Image.new("RGBA", (48, 48))
    profile = poses[0].crop(box)
    zoom = min(46 // w, 44 // h)
    profile = profile.resize((w * zoom, h * zoom), Image.Resampling.NEAREST)
    portrait.alpha_composite(profile, ((48 - profile.width) // 2, (48 - profile.height) // 2))
    portrait.save(directory / f"{species}_portrait.png")


def build_steward(packs: Path, destination: Path) -> None:
    with ZipFile(archive_path(packs, "Portrait_Generator")) as pack:
        html = member(pack, "portrait-generator.html").decode("utf-8")
    # The v1.0 app maps each logical layer filename to an embedded PNG constant.
    references = {Path(name).stem: symbol for name, symbol in
                  re.findall(r'"(images/portraits/[^"]+\.png)":([\w$]+)', html)}
    images = dict(re.findall(r'([\w$]+)="data:image/png;base64,([^"]+)"', html))
    layers = [Image.open(BytesIO(base64.b64decode(images[references[key]], validate=True))).convert("RGBA")
              for key in STEWARD_LAYERS]
    result = layers[0].copy()
    for layer in layers[1:]:
        result.alpha_composite(layer)
    result.save(destination)


def prepare(packs: Path, output: Path) -> None:
    for subdir in ("racers", "effects", "officials"):
        (output / subdir).mkdir(parents=True, exist_ok=True)
    for pack_name, animals in ANIMALS.items():
        with ZipFile(archive_path(packs, pack_name)) as pack:
            for species, source_name in animals.items():
                sheet = Image.open(BytesIO(member(pack, source_name + "Walk.png"))).convert("RGBA")
                build_runner(sheet, output / "racers", species)
    with ZipFile(archive_path(packs, "MagicAndSorcery")) as pack:
        spark = Image.open(BytesIO(member(pack, "Minifanasy_MagicAndSorceryYellowBuff.png")))
        if spark.size != (256, 32):
            raise ValueError("Expected eight 32px buff frames")
        spark.save(output / "effects/call_sparkle.png")
    build_steward(packs, output / "officials/steward.png")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--packs", required=True, type=Path)
    parser.add_argument("--out", type=Path, default=ROOT / "art/minifantasy")
    args = parser.parse_args()
    prepare(args.packs, args.out)
