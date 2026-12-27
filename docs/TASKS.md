# Tasks and file ownership

Only the listed owner edits a path. Core files (project.godot, scripts/{core,input,save,player,camera},
scripts/levels/{level_base,level_manager}.gd, scripts/art/{mesh_kit,scenery,fx}.gd) belong to the orchestrator.

| Role(s) | Owner | Paths | Status |
|---|---|---|---|
| 1 Design, 2 Architect, 3 Character | Orchestrator | docs, core, player, camera | foundation done |
| 5 Gameplay systems | agent "gameplay" | scripts/{gameplay,enemies,bosses}, scripts/levels/level_kit.gd, tests/test_gameplay.gd | in progress |
| 6 UI/UX | agent "ui" | scripts/ui, scenes/ui, tests/test_ui.gd | in progress |
| 7 Audio | agent "audio" | tools/gen_audio.py, assets/audio, docs/ASSET_CREDITS.md | in progress |
| 4 Environment & levels | agents "jungle", "caves" | scripts/levels/level_w*.gd, scenes/levels/w*.tscn | waiting for gameplay |
| 8 QA & performance | agent "qa" | tests/, docs/BUGS.md | waiting for levels |
| Android export | Orchestrator | export_presets.cfg, android_custom, tools/build_android.sh | pending |
