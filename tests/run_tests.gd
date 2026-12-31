extends SceneTree
## Runs every tests/unit and tests/integration "*_test.gd". Exit code 1 on failure.
## Use: godot --headless --path . -s res://tests/run_tests.gd [-- --only=name]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	var total := 0
	var failed := 0
	for dir in ["res://tests/unit", "res://tests/integration"]:
		var files := Array(DirAccess.get_files_at(dir))
		files.sort()
		for file: String in files:
			if not file.ends_with("_test.gd") or (only != "" and not only in file):
				continue
			var script: GDScript = load(dir.path_join(file))
			if script == null or not script.can_instantiate():
				print("FAIL %s: does not compile" % file)
				failed += 1
				continue
			for method in script.get_script_method_list():
				if not method.name.begins_with("test_"):
					continue
				var test: TestCase = script.new()
				test.tree = self
				await test.call(method.name)
				total += 1
				if test.failures.is_empty():
					print("ok   %s %s" % [file, method.name])
				else:
					failed += 1
					print("FAIL %s %s" % [file, method.name])
					for f in test.failures:
						print("       " + f)
	print("%d tests, %d failed" % [total, failed])
	quit(1 if failed > 0 or total == 0 else 0)
