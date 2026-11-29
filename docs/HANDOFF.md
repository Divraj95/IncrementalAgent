# Clover Downs development handoff

Clover Downs is a single-player Godot 4 game for desktop. The player runs a fictional woodland race book. The product goal is a compact, paid Steam game with an approximately two-hour first campaign, inspired by the cadence of Digseum. All stakes and payouts are fictional currency. There are no purchases, cash prizes, or network requirements.

## Original brief

Build a playable Godot game, use readable and documented code, make incremental Git commits, investigate commercial positioning, and preserve enough context to resume work after a usage reset. The user supplied Minifantasy art and a WAV collection as options.

## Architecture

The main scene is game/dashboard.tscn. Race presentation, campaign rules, storage, and sound each have a separate owner in game/. Use the existing checkout in cloud tasks. Keep generated imports and desktop binaries out of source control.

## Resuming

Read this file, README.md, and the recent Git history. Check the working tree for in-progress changes. Run the documented checks before extending the campaign. No account or online service is required to play.

## Playable milestone

The game is playable from the first ticket through the Crown Championship. Four distinct courses change the tactical value of grit and line calls. Four tours change which performances earn bonuses. Three facilities, tour prestige, race commissions, a ticket ledger and eight illustrated runners supply the progression. The gold-ribbon collection persists between tours. Completing the final championship unlocks a confirmed replay and archives the last champion.

Source lives on the main branch of Divraj95/IncrementalAgent. The user has asked for incremental commits and GitHub pushes as development proceeds. Keep this handoff current when a decision or milestone changes. The original audio, racers, venues and interface are reproducible from the files in this repository.

## Evidence and release status

* Godot 4.7.2 imported and ran a fresh copy of the committed source. Run `tools/check.sh` to reproduce the headless suite with disposable saves.
* The rules audit completed 96 accelerated careers. Mixed play projected 114–126 minutes including an assumed 13 seconds between heats. Passive play can take approximately three hours. The player-time assumptions are recorded in [BALANCE.md](BALANCE.md).
* The dashboard test drives real controls through a wager, tactical call, result, upgrade, reload, prestige, final trophy and confirmed replay. Separate tests cover a truncated save journal and duplicate stud book rewards. The README contains screenshots from the native game.
* `tools/export_desktop.sh` produces Windows and Linux x86_64 ZIPs in `build/`. The [export guide](EXPORT.md) describes how to rebuild them and prepare depots. The Windows package needs a native Windows playtest. The two-hour experience still needs first-time human playtests.
* The [Steam brief](STEAM.md) records the source and limitations behind the proposed US$2.99 test price. Store listing creation, age/content survey, pricing approval and release belong to the future Steamworks submission.

## Godot scene and pixel-art update

The editable scene library under `scenes/` includes the racing field, runner instances, betting cards, ticket slip, live timing, navigation, sound players and credits. The ordered runner definitions live in `data/runners/roster.tres`. Campaign rules and the v1 save format continue to live in `game/`.

Rebuild the licensed art on this machine with `python3 tools/art/prepare_packs.py --packs /workspace/attachments`. A fresh machine needs the five Minifantasy ZIPs to reproduce the licensed artwork. Prepared textures stay outside Git; productions should use `CLOVER_REQUIRE_PACKS=1 tools/export_desktop.sh`. The committed pixel-art fallbacks keep source-only development available.
