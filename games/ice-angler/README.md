# Ice Angler

Open [project.godot](project.godot) in Godot 4.7 and press F5. The game is an independently runnable prototype for landscape screens. No public service, storefront, price or release date is configured.

## On the lake

Choose **Solo practice**, **Public match**, **Create private match** or **Join with code**. Pick most fish, combined weight or market value. Joining by code inherits the host's rule. The angler selector changes the practice character. Multiplayer assigns each seat its own member of the approved five-person cast.

Watch the float. At the bite, press **Space** or the large **HOOK** button. Hold to reel, release to lower tension, and press again to resume. Keep the upper bar green. Red means the line is near breaking. Slack lets the fish escape. The lower bar shows progress toward landing. A new cast follows each catch or miss. The whistle locks the baskets at 120 seconds. Equal scores share the win. Choose **Show results** to skip ahead or **Play again** to return to the lake.

A [dedicated server](network/README.md) runs public queues and private rooms locally. Run `godot --headless --script res://network/server.gd` in this folder. Use the default loopback address on the same machine. Only the private creator starts a room with 2–5 players. Public queues open a ten-second window at two and start immediately at five. There are no artificial competitors. The server simulates all catches from button changes and a shared seed. A disconnect cancels an active room.

## Source and evidence

- [Fishing](core/fishing.gd) exposes a landed signal, input and snapshots independently of [ranking and the clock](core/tournament.gd). The [four fish](core/species.json) have configurable frequencies, weights in grams, fight strength and game prices in cents per kilogram. Prices are balancing values.
- The Chapter 1 spear interaction was reviewed before finalizing the rod system. Its tracked 4.25-second swim, visible approach, recessed water, chip geometry and filtered fracture texture inform this lake. Rod play uses a timed hook and a tension fight. The spear, campaign XP and cold-hands penalty stay in Northern Frontier.
- See [asset permissions](ASSET_PROVENANCE.md), [shoreline source](tools/shore/PROVENANCE.md), [the revised art reference](reference/frosted-lake.png) and [judging and editable Remotion results](presentation/README.md). The reference is concept art. The in-engine cast uses static seated meshes, pivoting rods, moving lines and animated fish paths. Hands and spools do not yet articulate.
- Godot 4.7 rendered [the practice test](tests/lake_play.gd) with keyboard and injected screen-touch controls. It simulated 7,200 steps per mode, checked landed fish and score locks at the whistle and exercised replay. Use an isolated APPDATA path containing `angler-godot-appdata` with `--fixed-fps 60 --script res://tests/lake_play.gd`. The [five-seat scene check](tests/match_scene.gd) requires `ice-match-scene-godot-appdata`. It passed five independent game views over loopback, host start, weight standings and replay. The room tests passed all three rules with five simulated clients and shared wins. Judging also passed a separate rendered fixture. These checks do not measure human play or physical phones.
- Desktop and Web export presets use Godot 4.7 release templates. Create release and web-release directories first. Use `--headless --export-release "Windows Desktop" release/IceAngler.exe` or `--headless --export-release "Web Mobile and Desktop" web-release/index.html`. Serve all browser files together over HTTP. Generated packages are local only.

Physical Android performance, a native Android package, real remote matches, production TLS, security and capacity review, and store submission remain open. No competition rod mode has been added to the campaign. The separate enhanced campaign integration is a subsequent milestone.


[Five-seat staging capture in Godot at 844×390](reference/godot-five-seats.jpg). The same rendered practice regression passed at 1280×720 and 844×390. The Windows 4.7 executable passed a headless start and a web package was exported. A Windows root-certificate-store warning and intermittent shutdown object warnings remain visible in this test environment.
