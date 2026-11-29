# Clover Downs

A single-player woodland racing game for Godot. Pick a runner, stake club coins, and call the line as the field approaches each bend. Take a small county club through four venues and four tours to the Crown Championship.

![Race board and three woodland runners](docs/screenshots/race-board.png)

## Play

Extract a desktop release ZIP and run Clover Downs. If playing from source, import `project.godot` into Godot 4.7.2 and press **F6** with `game/dashboard.tscn` open, or press **F5** from any scene. From a terminal at the checkout root:

```sh
godot --headless --import
godot
```

Read the prices as decimal odds. A winning 10-coin ticket at 2.5× returns 25 coins including the stake. An appearance fee keeps the club funded even after a loss. During a heat, look for the clear line and watch your grit. Buying a training yard helps your runner, the press tent earns fame, and the tote office improves winning payouts.

Press **1–3** to pick a runner or make a call. **Space** places the ticket or collects the result. **H** opens the handbook and pauses the race. **M** toggles sound. After the final trophy, you can start a new championship and keep the last club's scorecard in Circuits.

The club saves locally. The Godot user-data folder is named `Clover Downs`. It contains alternating campaign journals and the sound preference. No account is needed.

## Develop

Run `tools/check.sh` for a clean import, automated tests, and a headless startup check. The script isolates test saves from real play. Override `GODOT_BIN` if the editor executable has a different name.

Open these resources in the Godot **FileSystem** dock to make changes.

| Resource | What to edit |
| --- | --- |
| `game/dashboard.tscn` | Main scene and clubhouse layout |
| `scenes/dashboard/race_board.tscn` | Course, betting controls, race timing and settlement layout |
| `scenes/race/racecourse.tscn` and `runner.tscn` | Course art, animated competitors and race effects |
| `scenes/race_card/runner_card.tscn` | Portrait, name, trait, odds and selection layout |
| `data/runners/roster.tres` | Runner names, order, styles and collection descriptions |
| `scenes/audio/club_audio.tscn` | Music, cue streams and the two audio players |
| `game/campaign.gd` and `game/storage.gd` | Seeded rules and versioned local saves |

The public source runs with bundled pixel art. To use the supplied Minifantasy artwork in the editor and in desktop exports, run `python3 tools/art/prepare_packs.py --packs /path/to/owned-packs`, then import in Godot. Python 3 and Pillow are required for the converter. For project organization and editing, see the [runner resource guide](data/README.md) and [asset workflow](docs/ASSETS.md).

See [the handoff](docs/HANDOFF.md) for project status, [the commercial brief](docs/STEAM.md) for price research, and [asset notes](docs/ASSETS.md) for artwork and provenance.

[Campaign pacing and rules](docs/BALANCE.md) · [Building Windows and Linux releases](docs/EXPORT.md) · [Live race screenshot](docs/screenshots/live-call.png)
