# Nepozvani

Hidden-identity party game at a village wedding for 1 to 4 people, each with a phone.

- 24 guests, 12 kinds of looks, two guests of each kind. The phone tells a player only the kind
  ("Teta v zltom"), so they have to move and spot themselves on the TV.
- Everybody walks and acts through the same functions in `wedding_sim.gd`. Never give players another speed,
  animation or reaction: the only giveaway has to be behaviour. Until a player touches the controls, the
  computer keeps playing the guest and earns no points for them.
- Three secret tasks per phone (`TASKS`), replaced when done. Stealing an envelope looks the same as leaving
  one, but the TV announces it a second later.
- Slap: right +3 and victim -1, wrong -1. Both are shown and get a new disguise. Ready after 10 s, then every 15 s.
- Polka: everybody dances. Photo: everybody stands still. A few guests ignore each call on purpose.
- Computer opponents slap whoever collected suspicion (`Guest.odd`) that people can see as well; they never
  read who belongs to whom.

| File | What |
|---|---|
| `scripts/nepozvani/wedding_sim.gd` | rules, crowd and computer players, 30 steps/s, no graphics |
| `scripts/nepozvani/wedding_guest.gd` | one guest = one mesh = one draw call; limbs move in the vertex shader |
| `scripts/nepozvani/wedding_hall.gd` | hall, food, camera |
| `scripts/nepozvani/nepozvani_game.gd` | lobby, HUD, sounds, phone cards |
| `tests/test_nepozvani.gd` | rules, whole matches, cards |

The hall is textured (`MeshKit.skin`), guests are not: their plain colours are how players find themselves.

Cost on Low/Standard: about 47 draw calls and 54 000 triangles with the HUD.
