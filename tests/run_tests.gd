extends SceneTree
## godot --headless --path . -s tests/run_tests.gd [-- --only=movement]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var save: Node = root.get_node("SaveManager")
	# Never touch the real save.
	save.path = "user://test_save.json"
	save.backup = "user://test_save.bak"
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	var total := 0
	var failed := 0
	var files := Array(DirAccess.get_files_at("res://tests"))
	files.sort()
	for f in files:
		if not f.begins_with("test_") or not f.ends_with(".gd") or f == "test_case.gd":
			continue
		if only != "" and not f.contains(only):
			continue
		var script: GDScript = load("res://tests/" + f)
		if script == null or not script.can_instantiate():
			print("FAIL  %s does not compile" % f)
			failed += 1
			continue
		for m in script.get_script_method_list():
			if not m.name.begins_with("test_"):
				continue
			DirAccess.remove_absolute(save.path)
			DirAccess.remove_absolute(save.backup)
			save.load_game()
			var t = script.new()
			t.tree = self
			await t.call(m.name)
			t.release_all()
			total += 1
			if t.failures.is_empty():
				print("ok    %s:%s" % [f, m.name])
			else:
				failed += 1
				print("FAIL  %s:%s\n      %s" % [f, m.name, "\n      ".join(t.failures)])
	print("%d tests, %d failed" % [total, failed])
	quit(1 if failed > 0 else 0)
