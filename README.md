# Snow Minigames

Original, focused winter games created in Godot. Each game develops an activity that can later be reused in the single-player Northern Frontier adventure.

## First game

[Frostworks — Snowman Challenge](games/frostworks/README.md) is a timed snowman-building competition. Build, decorate and submit a sculpture before the clock runs out. Quick Match holds four human contestants, and Grand Match holds twelve. A full lobby starts automatically. Practice is solo. The end-of-round reveal breaks the ice platforms in reverse rank order until only the winner remains.

The project includes the Godot game, its reusable building module, score rubric, optional host-side AI service, original Remotion presentation source and gameplay captures. The desktop build and responsive browser export are made from the same Godot project. See the game README for controls, export and network instructions.

[Winter Games roadmap](WINTER_GAMES_ROADMAP.md) records the planned games and the specific mechanics each contributes to Northern Frontier.

## Development

Open each game's `project.godot` in Godot 4.7. Keep each game a portable project and retain attribution for free community models and other shared assets. Run its automated checks using an isolated local data directory before adding a new checkpoint. Keep personal recordings, private credentials, build caches and release binaries outside source control.
