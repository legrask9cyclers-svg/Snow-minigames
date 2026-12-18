# Northern Frontier · Standalone Winter Games

Owner direction, December 17, 2026

Build smaller, original 3D games in Godot using Northern Frontier's winter assets and shared mechanics. Each should work as a complete, focused game on its own and contribute a proven activity back to the campaign. Maintain separate projects and portable gameplay components. The campaign receives the finished activity in its own single-player context.

## Planned games

| Game | Standalone activity | Contribution to Northern Frontier |
| --- | --- | --- |
| Frostworks (Snowman Challenge) | Timed snowman building with human competitors and a judged ice-platform finale. | Roll and grow snowballs, lift, stack, carve and decorate them. Snow sculptures can remain beside discovered shelters and villages. |
| Ice Angler | Choose a fishing hole, read the fish, time the strike and bring in the best catch before the bell. | Improve ice drilling, fishing equipment, fish behavior, line tension, species variety and cooking supplies. |
| Sled Dash | A timed human dog-team race around snowdrifts, narrow turns, short climbs and supply checkpoints. | Refine steering, braking, kick timing, harness contact, dog fatigue, trust, route hazards and sled handling. |
| Snow Fort Challenge | Build a strong snow shelter within the clock and tune the entrance, walls and roof to withstand gusts. | Snow packing, shaping, structural stability, storm shelter placement and insulation. |
| Wilderness Photo Safari | Locate and photograph animals without spooking them, then score clear, interesting and varied images. | Wildlife species, tracks, wind and scent, animal flight, binoculars, camera handling and a field journal. |
| Thin Ice Crossing | Race or navigate an unstable frozen route, reading surface cracks and choosing safe paths. | Ice thickness cues, progressive cracks, breaking platforms, falling through, cold exposure and extraction. |
| Winter Rescue Relay | Find a stranded traveler, choose supplies, manage warmth and transport them back to safety. | Search and rescue, navigation, first aid, emergency shelter, sled patient transport and meaningful weather decisions. |
| Campcraft Trials | Build a shelter, gather and split wood, light a fire, cook and recover before a forecast storm. | Wood collection, shelter quality, fire starting, cooking, warmth, hunger, fatigue and persistent camps. |
| Timber Workshop | Shape, fit and assemble sled or cabin components against a time and material budget. | More interactive crafting, measuring, sawing, joints, fasteners, load-bearing construction and repair. |

Games may vary in format. Where competitive play is appropriate, players compete against other people, with objective scores and a judge where the design calls for one. Campaign activities retain their own story pacing, controls and single-player progression.

## First project · Frostworks — Snowman Challenge

### Match structure

- Quick Match has four human contestants. Grand Match has twelve. A match starts when its selected lobby fills. No computer-controlled contestants.
- A separate free practice area teaches the building and decoration controls.
- Every contestant builds during the same countdown. They decide when to stop growing their snowballs and commit to assembling and decorating.
- Roll snowballs as large as practical. The size gain must be visible and the growing mass should materially change movement and handling. Use the balls the player makes for the base, body and head.
- Time is the primary constraint. A player who spends the full clock on one giant snowball may have no head, eyes or arms. A well-finished smaller snowman can win.
- Decorations use abundant physical supply stations. Pile hundreds of carrots and pinecones into wooden crates, coal and buttons into tin buckets, sticks and brooms into upright barrels, and scarves and hats on a rack. Offer short, long, crooked and pointed carrots, contrasting buttons, several scarf and hat designs, individually shaped, hand-selected branches with distinct bends, forks and lengths, corncob pipes, mittens and other accents. Let players place decorations creatively rather than only on predefined sockets. Use instanced piles and reusable models so supply density remains inexpensive.
- The judge considers overall size, silhouette and proportions, balance, finished body and head, essential face and arm details, decoration quality and creativity. The first prototype allocates 30 points to size, 20 to shape, 15 to design, 15 to balance and 20 to finish. A lone base is capped at 32 points, a two-ball sculpture at 58, a head without eyes at 76 and missing arms at 89. Use objective geometry and attachment measurements for size, completion and stability. The AI judge considers design and explains its scores in short phrases. Award Best in Show separately for a memorable, original concept, where originality competes with finishing and craftsmanship. Gusts visibly wobble top-heavy or off-centre builds, and the same susceptibility contributes to the stability score. Matched branch pairs should be avoided so each arm has its own silhouette. Publish the criteria before play so timing and resource choices are understandable.
- The judging stage uses Northern Frontier's cracking-ice and falling-through sequence. Every entry has its own ice platform. Reveal the ranks from last place first. Each eliminated platform cracks and drops its contestant and entry in a playful splash. Only the winner's platform stays intact.
- Keep dialogue sparse. The owner will record short judge countdown, elimination and winner cues. The interface, cracking ice, splashes, audience reactions and visual rank reveal carry most of the presentation.
- Use Godot for the interactive arena, ice physics and player animations. Use Remotion for an authored opening presentation, editable judging motion graphics driven by the ranked match results, and a trailer from live Godot footage. The scoring sequence reveals the actual match ranking; prototype fixtures must be identified in review material. Favor suitable free Meshy community models and existing approved winter assets. Check topology, textures, licensing, deformation and real scale before integration.

### What transfers to the campaign

Build the snowball, sculpture and decoration components so that they are usable independently of the timer, scoreboard, judge, network lobby and elimination stage. In Northern Frontier, Ryan can create, decorate and revisit a snowman at suitable locations. Use the existing expedition save and streaming approach for placed sculptures when integrating the activity. The standalone match mechanic is the place to tune ball growth, pushing, stacking stability, object placement, snow material and sound first.

## Development order

Start with Frostworks. A playable prototype must be tested before expanding the roster. Once the reusable building interactions are proven, transfer them into the campaign as a separate refinement. Continue with Ice Angler and Sled Dash because the campaign already has corresponding systems. Follow with Thin Ice Crossing and Snow Fort Challenge, then the remaining activities as each shared feature is ready.

Every standalone project owns its menu, networking rules, scoring and competitive presentation. Keep the shared components free of those dependencies. Test controls, saves, physics and performance inside both the smaller game and the campaign after integration. Continue to use approved asset sources and retain attribution with each copied asset.
