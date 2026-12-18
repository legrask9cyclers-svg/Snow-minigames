# Ice Angler judging

The game calls `begin(rows, mode)` on `judging.gd` after attaching the control to its results layer. The caller owns the end whistle and listens for `replay_requested`. The board works in a 1280 × 720 design area and centers itself in the available landscape viewport.

- **Most fish** counts each catch individually, showing the species and the accumulated count.
- **Total weight** tips the wicker basket over a scale. Each fish lands on the tray before its mass joins the reading in kilograms. At most 15 overlapping fish are drawn at once, and the reading includes every landed fish.
- **Market value** shows each catch's price and a running total. All totals use integer cents, grams or counts until display.

A local tone marks each catch. The reveal runs from the bottom row to the top. The final panel explicitly names the winner or all tied winners. A single participant gets a practice summary. **Show results** skips the reveal. **Play again** returns control to the host game. Enter or Space also advances.

The control accepts one to five rows sorted by the tournament. It preserves the supplied ranks and never breaks a tie. Each row contains `seat`, `name`, `rank`, `score` and a `fish` array of objects with `species`, `grams` and `cents`. It writes the last result to `user://ice_angler_results.json`, with `schema_version` 1, `mode` and `rows`. This local file includes display names. Review names before sharing a recording. The game does not upload the file.

## Editable judging sequence

The separate `remotion` directory is excluded from Godot imports. With Node and npm installed, run `npm install` and `npm run studio` in that directory. The 1920 × 1080, 30 fps composition is **IceAnglerJudging**. Its two-person default data is labeled as a staged demo. Each basket has its own named sequence. The final four seconds show the result. The duration adjusts to the number of catches.

To use an actual match, copy its JSON to a private local path. Pass the full file as input props, for example `npm run judging -- --props="C:/Private/ice_angler_results.json"`. On desktop Windows the default game data directory is `%APPDATA%/Godot/app_userdata/Ice Angler/`. The Remotion graphics are silent and leave room for recorded commentary.

## Verification

In an isolated, fresh Windows APPDATA directory containing `ice-judging-godot-appdata`, run Godot 4.7 with `--headless --fixed-fps 60 --script res://tests/judging.gd` from the game folder. Omit `--headless` to capture mode and shared-first-place frames. The scripted test checked the first fish, partial and complete totals across five rows, shared ranks, replay dispatch, empty practice and the last-result export. Headless and rendered tests passed. A local Remotion still confirmed the per-fish price and running total in Market value. The fixtures do not represent a live tournament.
