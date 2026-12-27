# World 2: The Crystal Caves

Demo build scope: **w2l1 only**. `w2l2` and `w2l3` are unfinished drafts (not verified, not for release).

## w2l1 Crystal Path (105 tokens, 24 crates, 3 checkpoints)
Double-jump gap and bats, high step, crystal platforms (blink and chime before vanishing),
bounce pad, two bats over a narrow bridge, climbing crystal stair, shuttle, final step to the exit.

| Relic | Location | Return |
|---|---|---|
| 0 | Right of the second wide ledge (z -85), amber ledge via one crystal platform | same crystal |
| 1 | Left at z -150, high perch above the bounce pad | drop back to the path |
| 2 | Right at z -219, amber ledge via a shuttle | same shuttle |

Test: `godot --headless --path . --fixed-fps 60 -s tests/run_tests.gd -- --only=levels_w2`
