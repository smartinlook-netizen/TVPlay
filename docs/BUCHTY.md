# Buchty

Top-down party brawler for 1 to 4 players on one TV. Knock the other buns off the kitchen table.
First to three rounds wins. Free-for-all, or people together against the computer.

- **Controls:** move; tap = punch; hold = grab, release = throw. While held, tap quickly to wriggle free.
  TV remote (arrows + OK), any gamepad (stick/D-pad + A, X or RB), and WASD + F on a PC.
- **Dizziness:** hits fill a bar; at 100 the bun is knocked out for 2.8 s and can be carried off.
- **Rolling pin:** from 20 s it sweeps a flashing half of the table, faster every time, so rounds end.

| File | Role |
|---|---|
| `scripts/buchty/buchty_sim.gd` | rules and ragdoll physics, no graphics, fixed 60 Hz |
| `scripts/buchty/buchty_bot.gd` | computer player; produces the same inputs as a person |
| `scripts/buchty/bun_view.gd`, `kitchen.gd` | visuals |
| `scripts/buchty/buchty_game.gd` | lobby, rounds, score, per-device input, HUD |
| `tests/test_buchty.gd` | rules, bot rounds, real input for two players, a full match |
