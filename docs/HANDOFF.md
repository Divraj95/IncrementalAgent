# Clover Downs development handoff

Clover Downs is a single-player Godot 4 game for desktop. The player runs a fictional woodland race book. The product goal is a compact, paid Steam game with an approximately two-hour first campaign, inspired by the cadence of Digseum. All stakes and payouts are fictional currency. There are no purchases, cash prizes, or network requirements.

## Original brief

Build a playable Godot game, use readable and documented code, make incremental Git commits, investigate commercial positioning, and preserve enough context to resume work after a usage reset. The user supplied Minifantasy art and a WAV collection as options.

## Architecture

The main scene is game/dashboard.tscn. Race presentation, campaign rules, storage, and sound each have a separate owner in game/. Use the existing checkout in cloud tasks. Keep generated imports and desktop binaries out of source control.

## Resuming

Read this file, README.md, and the recent Git history. Check the working tree for in-progress changes. Run the documented checks before extending the campaign. No account or online service is required to play.
