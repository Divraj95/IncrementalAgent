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

| File | Responsibility |
| --- | --- |
| `game/campaign.gd` | Seeded race cards, finish order, live calls, payouts, venues and prestige |
| `game/dashboard.gd` | Input, navigation, race presentation and saving after player actions |
| `game/racecourse.gd` | Illustrated venues and animated runners |
| `game/storage.gd` | Checksummed saves and interrupted-write recovery |
| `game/club_audio.gd` | Original music, action cues and sound preference |

See [the handoff](docs/HANDOFF.md) for project status, [the commercial brief](docs/STEAM.md) for price research, and [asset notes](docs/ASSETS.md) for artwork and provenance.

[Campaign pacing and rules](docs/BALANCE.md) · [Building Windows and Linux releases](docs/EXPORT.md) · [Live race screenshot](docs/screenshots/live-call.png)
