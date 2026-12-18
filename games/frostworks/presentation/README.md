# Frostworks presentation

Three 1920×1080, 30 fps Remotion compositions. The title is eight seconds. The judging sequence expands to use the full exported standings, revealing lowest rank first and the winner last. The prototype trailer is 22.5 seconds and uses the latest Godot capture sequence and screenshots. Staged QA finale footage is identified on screen.

## Open and render

This project pins Remotion 4.0.547 and React 19.2.0. Use the existing installation if it is linked, or install the dependencies with `npm install` from this folder. Start Studio with `npm run studio`. The output compositions are `FrostworksTitle`, `FrostworksJudging`, and `FrostworksTrailer`.

```powershell
npm run title
npm run judging
npm run trailer
```

For the full editable source, open `src.jsx` and `components.jsx`; the independently timed title, trailer clips and reveal cards have named sequences. The judging layout and category bars are data-driven so changing the exported JSON changes the result order and the duration. In this JSX-based Studio version, edit the default props in `src.jsx` or provide them on the render command line.

## Use actual standings

Godot exports `user://last_match_results.json` after complete multiplayer standings. Copy the file to this presentation folder, then use it directly as Remotion input props. It contains `schema_version` and `contestants` with `rank`, `name`, `total`, `scores`, `feedback` and `source`. When one authoritative standings row includes `award: "Best in Show"` and `award_reason`, the composition appends a separate creativity award reveal. No credentials or network identifiers are needed.

```powershell
npx remotion render src.jsx FrostworksJudging out/actual-match-reveal.mp4 --props=./last_match_results.json
```

The default four-person demo and `data/12-staged-standings.json` are staged presentation test data, not results from a human match. Both are explicitly labeled in the render.

## Captures and sound

`public/captures` contains unaltered Godot screenshots and frame sequences from the prototype. The rolling sequence was captured at 30 fps while real game input moved and stacked a snowball. The staged Godot QA finale sequence contains frames 30–131 of the first elimination, captured at 30 fps from the in-engine scene, including the fall and broken ice. The animated graphics, music motif, countdown tones, victory chime and ice-crack effect are authored locally in this folder, with one existing approved Northern Frontier snow-crunch sound. Run `node sound-design.mjs` to rebuild the authored WAV files. The owner's recorded judge speech can be added later.
