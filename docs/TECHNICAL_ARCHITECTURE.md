# Technical Architecture

Godot 4.7.1, GDScript, GL Compatibility renderer (OpenGL ES 3.0). No external art:
meshes are generated in code (`scripts/art`), audio is synthesised (`tools/gen_audio.py`).

## Autoloads
| Name | File | Role |
|---|---|---|
| SaveManager | scripts/save | versioned JSON + checksum + backup; `data` dictionary |
| SettingsManager | scripts/core | settings, graphics profiles; `get_value/set_value`, `changed` |
| InputManager | scripts/input | builds InputMap, remote/gamepad detection, rumble, `prompt()` |
| AudioManager | scripts/audio | `play(name)`, `play_at(name,parent,pos)`, `music(name)` |
| GameManager | scripts/core | health, lives, tokens, crates, relics, checkpoint; signals |
| LevelManager | scripts/levels | level list, unlocks, `goto_level(id)`, `goto_menu(page)` |

## Scenes
`scenes/main/boot.tscn` → `scenes/ui/main_menu.tscn` → `scenes/levels/<id>.tscn`.
A level scene is one Node3D with a script `extends LevelKit` (which extends LevelBase) that sets
`level_id`, `theme_name`, `spawn`, `kill_y` in `_init()` and overrides `build()`.
LevelBase creates environment, sun, PlayerController, CameraController and GameUI.

## Rules
- Gameplay reads InputMap actions only (move_*, jump, spin, special, pause, camera_*, ui_*).
- All meshes use `MeshKit.material()` or `glow_material()`; scenery goes through `deco()` (MultiMesh).
- No allocations per frame in gameplay loops where avoidable; no extra dynamic lights.

## Collision layers
1 world · 2 player · 4 enemy · 8 trigger · 16 crate · 32 hazard
(constants `PlayerController.LAYER_*`). The player body collides with world and crate only.
Enemies, pickups and hazards use an Area3D with `collision_mask = LAYER_PLAYER`.

## Player interaction contract
Player: group `player`; `take_damage(from_pos, amount=1)`, `kill()`, `bounce(vy)`, `is_spinning()`,
`dead`, `velocity`, `global_position` (feet). The spin area calls `on_spin_hit(player)` on bodies or
areas in layers enemy/crate/hazard. Landing on a solid body calls `on_stomped(player)`; hitting it
from below calls `on_head_bumped(player)`. Enemy stomps are detected by the enemy's own Area3D
(player falling and feet above the enemy's middle) because enemy bodies do not block the player.
Nodes in group `resettable` get `reset()` when the player respawns.

## LevelKit helper API (scripts/levels/level_kit.gd) — used by all level scripts
`pos` is the bottom centre (ground contact) unless stated.
- token(pos) · token_line(from, to, n) · token_arc(from, to, height, n)
- relic(id 0..2, pos)
- crate(pos, kind="wood"|"token"|"tnt"|"bounce"|"life") · crate_stack(pos, count, kind)
- beetle(a, b) · spitter(pos) · boar(pos, charge_range=10.0) · bat(a, b) · crab(a, b)
- checkpoint(pos) · finish(pos) · sign_post(pos, text)  ({jump} {spin} are replaced by prompts)
- moving_platform(a, b, size: Vector2, speed=3.0, style="wood")  (a, b = top-surface centres)
- falling_platform(top, size: Vector2)
- spikes(pos, width, length, timed=false) · rotator(pos, arm_length, speed_deg)
- crusher(pos, phase=0.0) · bounce_pad(pos)
- switch_gate(switch_pos, gate_pos, gate_width, gate_height)  (gate_pos = bottom centre)
- guardian(arena_center, arena_radius) -> Guardian  (spawns the finish when defeated)

## Audio names
sfx: jump land step spin hurt death token relic extra_life crate_break explosion tnt_beep bounce
stomp enemy_pop spit boar_charge checkpoint switch gate crumble boss_roar boss_slam boss_hit
boss_defeat level_complete ui_move ui_select ui_back
music (looping ogg): menu jungle ruins caves boss

## Tests
`godot --headless --path . -s tests/run_tests.gd`; files `tests/test_*.gd` extend `tests/test_case.gd`.
Screenshots: see `tools/shot.gd`.
