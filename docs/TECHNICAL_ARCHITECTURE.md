# Technical Architecture

Godot 4.7.1, GDScript, GL Compatibility renderer (OpenGL ES 3.0). No external art:
meshes are generated in code (`scripts/art`), audio is synthesised (`tools/gen_audio.py`).

## Autoloads
| Name | File | Role |
|---|---|---|
| SaveManager | scripts/save | versioned JSON + checksum + backup; `data` dictionary |
| SettingsManager | scripts/core | settings, graphics profiles, automatic resolution |
| InputManager | scripts/input | builds InputMap, remote/gamepad detection, vibration, `prompt()` |
| AudioManager | scripts/audio | `play(name)`, `music(name)` |
| PhoneServer | scripts/phone | phones as gamepads, see PHONES.md |
| GameManager | scripts/core | `goto_dashboard()`, `goto_buchty()`, `goto_nepozvani()`, `goto_pol_kona()`; `running` while a game is played |

## Adding a game
1. A scene under `scenes/<game>/` that sets `GameManager.running` while playing and leaves with
   `GameManager.goto_dashboard()`.
2. A `goto_<game>()` in `scripts/core/game_manager.gd`.
3. An entry in `Dashboard.entries()` with its artwork in `assets/brand/art`.

Meshes use `MeshKit.material()` or `glow_material()`. Games support up to four players on one TV:
remote, gamepads and phones all come from `InputManager.pads()` plus the remote.

## Notes
- The Android package is still called `com.tvplay.wildrun`, after a platformer that was removed in 0.8.
  Renaming it would make the TV treat TVPlay as a different app. The platformer is in git history (0.7).

## Tests
`godot --headless --path . -s tests/run_tests.gd`; files `tests/test_*.gd` extend `tests/test_case.gd`.
Phone tests use the real network, so run them without `--fixed-fps`.
