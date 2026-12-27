# Pol kona

Co-op stealing game for two people, each with a phone. They share one horse costume.

- Each half is a body of its own with its own stick. The costume is a spring between them (`SPRING`): same
  direction is fast, one alone drags the other slowly, opposite directions stretch it past `SNAP` and both fall.
- Front: bite / drop, graze. Its phone lists three wanted things and where they are (double pay).
- Rear: kick (crates, apple trees, people), wag. Its phone has a radar with everybody who is looking.
  The TV shows only a "?" or "!" above people, so the two have to talk.
- Suspicion rises only while somebody sees the horse doing something odd: loot in the mouth, stretched, lying.
  Grazing and wagging together, standing still, lowers it. Real horses nearby hide you. Full bar = chase.
- A day lasts 3:30. Five days, each with a higher goal and one more watcher (up to five). Nothing is saved yet.
- One person: the computer plays the rear, a little late and sometimes the wrong way.

| File | What |
|---|---|
| `scripts/pol_kona/horse_sim.gd` | rules, physics, watchers, computer halves; 60 steps/s, no graphics |
| `scripts/pol_kona/village_map.gd` | where everything stands, shared by rules and graphics |
| `scripts/pol_kona/horse_view.gd` | the costume; the vertex shader bends and stretches the body |
| `scripts/pol_kona/village.gd` | one mesh per place, camera, loot models |
| `scripts/pol_kona/pol_kona_game.gd` | lobby, HUD, sounds, phone cards |
| `tests/test_pol_kona.gd` | physics, stealing, watching, whole days played by the computer |

Tall buildings stand only behind the north edge so they never hide the horse. Cost on Low/Standard:
up to 44 draw calls and 27 000 triangles without the HUD.

Textures: `tools/gen_textures.py` paints `assets/textures/detail.png` (grey tiles shared by all games, picked with `MeshKit.skin()`
and multiplied with the vertex colour) and `ground.png` (grass, dirt and the ragged edge between them).
One texture read per pixel. Setting `textures`, also in every pause menu, swaps the shaders while playing.

`tools/art_pol_kona.gd` renders every place, `tools/art_pol_kona_tile.gd` the dashboard picture.
