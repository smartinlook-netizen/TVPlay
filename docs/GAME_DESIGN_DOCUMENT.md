# TVPLAY: Wild Run — Game Design Document (v0.1)

## Pitch
A family-friendly 3D third-person platformer for Android TV. Tavi, an axolotl explorer,
crosses the Lost Jungle and dives into the Crystal Caves to recover the stolen Sunstones.
Playable with a plain TV remote or any gamepad.

## Hero: Tavi
| Aspect | Spec |
|---|---|
| Species | Axolotl explorer (original character) |
| Silhouette | Oversized head, three frilly gills per side, paddle tail, small body |
| Colours | Coral pink skin, magenta gills with amber tips, teal scarf, denim shorts, amber backpack |
| Props | Goggles pushed up on the forehead, bedroll on the backpack |
| Personality | Curious and upbeat; big blinking eyes; cheers on level completion |
| Animations | idle, run, jump, fall, land, spin, hurt, death, victory |

## Core loop
Run → jump/spin through obstacles → collect Sun Tokens and break crates → reach checkpoints
→ finish portal → results screen → next level unlocked.

## Moves
Run, jump (short hop on early release, gamepad only), spin attack (hits enemies and crates),
stomp (land on top), head bump (break crates from below), double jump (unlocked by defeating
the Guardian; then required in the Crystal Caves).

## Design rules for TV and remote play
- Paths run forward (-Z). The camera follows on its own; no camera control is ever required.
- A remote may send only one key at a time: a jump just after releasing a direction keeps
  that direction. OK again in mid-air spins (after the double jump, a third press).
- No required diagonal precision; landing platforms are at least 3 × 3 units.
- Blob shadow under Tavi shows the landing spot on every graphics profile.

## Metrics
Run 8 u/s. Jump height ≈ 2.6 u, flat jump distance ≈ 6 u. With double jump ≈ 4.5 u high, 9 u far.
Required gaps: easy ≤ 3 u, hard ≤ 4.5 u (≤ 7 u with double jump). Required steps up ≤ 1.8 u.

## Health and failure
3 hearts per life, 5 lives per level attempt. Pits are instant loss of a life. Game over restarts
the level. Every 100 tokens gives an extra life; "life" crates give one too.

## Collectibles and completion
- Sun Tokens (60–120 per level).
- 3 Sunstone Relics per level, hidden on optional routes (none in the boss level).
- Crates: wood, token, TNT (3 s fuse when stomped, instant when spun), bounce, life.
- Completion % = 40 for finishing + 20 each for tokens, crates and relics. Best time is kept.

## Enemies
| Enemy | Behaviour | Counter |
|---|---|---|
| Pebble Beetle | Walks a fixed route | Spin or stomp |
| Spit Bloom | Rooted plant; inflates (telegraph), then spits a slow seed | Spin or stomp between shots |
| Bramble Boar | Scrapes the ground (telegraph), charges, then is dazed | Jump the charge, hit while dazed |
| Glow Bat (caves) | Flies a path at head height, dips | Spin |
| Shell Crab (caves) | Armoured patrol | Stomp only |

## Boss: The Guardian (stone jungle colossus)
3 phases of 1 hit each plus a finisher. Attacks: ground slam with expanding shockwave ring
(jump it), thrown boulders with a marked landing circle (move away), arm sweep (phase 2+).
Every telegraph lasts at least 0.8 s. After an attack cycle the Guardian kneels and its crystal
core is open: spin it. Victory: collapse, light burst, finish portal.

## Worlds and levels
| Id | Name | Teaches / features |
|---|---|---|
| w1l1 | Jungle Awakening | move, jump, spin, crates, beetles; signposts |
| w1l2 | Broken Bridges | gaps, moving and falling platforms, spit blooms, TNT |
| w1l3 | Ancient Ruins | spikes, rotating logs, switch-and-gate puzzles, boars, hidden rooms |
| w1boss | The Guardian | first boss; grants double jump |
| w2l1 | Crystal Path | double jump, bats, crystal platforms |
| w2l2 | Underground Machinery | crushers, conveyors of moving platforms, rotators, crabs |
| w2l3 | The Forgotten Chamber | everything combined; final Sunstone |

Difficulty rises within each level: introduce safely → repeat with risk → combine.
