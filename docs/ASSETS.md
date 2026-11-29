# Animal art and supplied assets

## Editing the racers

The eight runners have original pixel geometry in `tools/art/draw_racers.py`. The generator draws a separate bust for the race card so the eye, ears, antlers and markings read at small sizes. Each species has a four-color coat palette and a shared dark contour. To change a pose, edit the vertices in the appropriate species branch. Coordinates are native pixels with the origin at the upper left.

Run `python tools/art/draw_racers.py` with Python 3 and Pillow to rebuild the PNGs in `art/racers/`. Godot imports the committed images directly. Use nearest-neighbor filtering for both the race view and the race cards.

| File suffix | Dimensions | Presentation |
| --- | --- | --- |
| `_portrait.png` | 48 × 48 | Transparent head and shoulders for a colored panel |
| `_run.png` | 192 × 32 | Four 48 × 32 frames in a single row, facing right |

The filenames start with the campaign species key. The eight keys are `fox`, `hare`, `badger`, `stag`, `hedgehog`, `boar`, `squirrel` and `wolf`. The head and shoulders move one pixel between phases, while the legs alternate rear thrust, gather, reach and suspension. Anchor the strip frames at their bottom center to keep the animal in its lane.

## Uploaded libraries

The supplied Minifantasy packs each contain a CommercialLicense.txt. They permit inclusion and adaptation within a commercial game, reserve redistribution of the original and altered artwork as standalone assets or images, and require an in-game credit to Krishna Palacio and a project link on completion when used. The Portrait Generator also names Pixel_Pincher as its application developer.

For a later private production pass, Wildlife includes walking fox, badger, hedgehog and squirrel animations. Creatures includes wolves. Magic and Sorcery includes buff effects. UI Overhaul includes panels, buttons and cursors. These packs were inspected in the upload directory. The committed racer PNGs are generated from the original polygon definitions in this repository.

The supplied chiptune WAV archive exceeded the 32 MiB attachment transfer limit. Its tracks and license were unavailable for inspection. The current score comes from the project's own composition.
