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

Prepare all five packs by placing the original ZIPs in a directory and running the following from the project root. The search includes subdirectories. Python 3 and Pillow are required only for this preparation step.

```sh
python3 tools/art/prepare_packs.py --packs /path/to/owned-packs
python3 tools/art/verify_packs.py
godot --headless --import
```

The prepared game uses Wildlife for fox, badger, squirrel and hedgehog, Creatures for the wolf, Magic and Sorcery for live-call and finishing sparkles, UI Overhaul for nine-patch control skins, and the Portrait Generator for the race steward. Hare, boar, stag, course backgrounds and the club emblems use original pixel art. The importer reads selected PNG layers from the portrait application and produces a single portrait. It does not run the application.

All 14 prepared textures and their checksum manifest live under the ignored `art/minifantasy/` directory. An ordinary Git checkout includes original pixel-art alternatives. Production exports should use `CLOVER_REQUIRE_PACKS=1` to verify the pack before exporting. In-game credits are available from the handbook. The commercial license calls for sending Krishna Palacio a project link on completion.

The supplied chiptune WAV archive exceeded the 32 MiB attachment transfer limit. Its tracks and license were unavailable for inspection. The current score comes from the project's own composition.

## Clubhouse controls and typography

The dashboard uses a stepped pixel frame and a raised button cut from the licensed Minifantasy UI Overhaul v1.0 Classic sheet. The private import extracts two 48 × 48 source regions and reduces each to 24 × 24. A six-color mask retains the corner pixel pattern. At startup the theme maps those bands to the club palette for each control state. Six-pixel nine-patch margins keep the corners intact as buttons expand.

To rebuild the licensed UI locally, run `python tools/art/import_ui.py "/path/to/Minifantasy_UI _Overhaul_v1.0.zip"` and import the project in Godot. The private textures live under the ignored `art/minifantasy/ui/` directory. With no argument the importer regenerates the committed original skin fallbacks, the twelve HUD glyphs and the application crest. An ordinary clone can run directly with these fallback assets.

The interface uses Jersey 25 for headings and Pixelify Sans for body text, distributed under the accompanying SIL Open Font Licenses in `art/fonts/`.
