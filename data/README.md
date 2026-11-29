# Editing the runner roster

In the Godot FileSystem dock, open `res://data/runners/roster.tres`. In the Inspector, expand **Runners** and click an entry to edit its runner definition. Each entry has four fields.

| Field | Used by |
| --- | --- |
| Species Key | Stable identity in the stud book. The art loader uses this key for the portrait and running strip. |
| Display Name | Name on the race card, in a new ledger entry, and in the stud book. |
| Running Style | The track's preferred style affects starting odds. The card displays the selected style. |
| Collection Note | Text shown beside the runner's portrait after the first sighting. |

Keep the order and species keys of released runners stable. A saved ticket stores a seed and regenerates its field from roster order. Stud-book progress is keyed by species. Editing an existing runner's style can change regenerated odds. Historical ledger entries retain the name recorded at settlement.

The first meet draws from the first three entries. Later venues and tours expand that pool. To introduce an additional runner, append a new **RunnerDefinition**, assign a unique species key, supply art using that key, and check when the expanding pool reaches it. Editing the label **Resource Name** changes what appears in the Inspector's array. **Display Name** controls in-game text.

From the project root, run `bash tools/check.sh` to check seeded careers and save/reload behavior after a roster edit.
