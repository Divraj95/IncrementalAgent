# Desktop builds

Use Godot 4.7.2 stable and matching Godot export templates to produce both
Windows x86_64 and Linux x86_64 releases from a Linux development machine.
The release template includes the runtime. A player only needs to extract the
entire ZIP and launch the executable beside its PCK. Linux desktops need an
OpenGL 3.3-capable graphics driver. The game stores progress in the Godot user
data directory under `Clover Downs`.

## Build the two ZIPs

From the project root, use a shell with Git, Bash, zip and unzip installed.
Install both export templates through Godot's template manager, then run:

```sh
tools/export_desktop.sh
```

Alternatively download the official standard template archive for Godot
4.7.2 stable and pass its absolute path:

```sh
tools/export_desktop.sh /path/to/Godot_v4.7.2-stable_export_templates.tpz
```

For a release with the supplied Minifantasy art, prepare the licensed assets
in this checkout and require the complete set during export:

```sh
CLOVER_REQUIRE_PACKS=1 tools/export_desktop.sh /path/to/Godot_v4.7.2-stable_export_templates.tpz
```

The required-pack mode needs Python 3. It checks the preparation manifest and
its texture hashes, then loads the credits scene and each prepared PNG from
both exported PCKs. A standard checkout without the prepared art can export
the original-art fallback. An existing preparation manifest is always validated.

The archive mode also needs `sha512sum`. It checks the archive against the
digest from Godot's `SHA512-SUMS.txt` and extracts the two release templates
in the ignored project editor cache. Set `GODOT_BIN` to use another path
to the 4.7.2 executable. The source for that pinned release and checksum is
the [Godot 4.7.2 release](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable).

The script writes `build/CloverDowns-windows-x86_64.zip` and
`build/CloverDowns-linux-x86_64.zip`. Both contain game data and the
matching engine's license, bundled component attributions, art credits, and
both font licenses.
The separate PCK simplifies depot updates. Presets omit development tools,
tests, documentation and build outputs.

## Prepare Steam depots

Extract each ZIP into a separate depot content directory and preserve the Linux
executable bit. Select the `CloverDowns.exe` launch target for Windows and
`CloverDowns.x86_64` for Linux. Retain the accompanying notices in both
depots. Test the release through Steam on each target OS before setting it live.
Store configuration, App ID, depot IDs, publishing permissions and any signing
credential belong to the Steamworks account holder. These builds currently
use a local save file and need no Steamworks credentials to play.
