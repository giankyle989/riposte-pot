extends SceneTree
## Loads every script under res://scripts and res://tests; exits 1 if any fail to compile.

const ROOTS: Array[String] = ["res://scripts", "res://tests"]


## Runs in _initialize, not _init: autoloads (RunState, Meta) exist only after start-up, and in
## _init a script that reads an autoload variable or method fails with "Identifier not found".
func _initialize() -> void:
	var paths: Array[String] = []
	for root: String in ROOTS:
		_collect(root, paths)
	var failed: int = 0
	for path: String in paths:
		var script: GDScript = load(path) as GDScript
		if script == null or not script.can_instantiate():
			printerr("compile_all: FAILED %s" % path)
			failed += 1
	if failed > 0:
		print("compile_all: %d of %d scripts FAILED" % [failed, paths.size()])
		quit(1)
		return
	print("compile_all: %d scripts OK" % paths.size())
	quit(0)


func _collect(dir_path: String, out: Array[String]) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for sub: String in dir.get_directories():
		_collect(dir_path.path_join(sub), out)
	for file: String in dir.get_files():
		if file.get_extension() == "gd":
			out.append(dir_path.path_join(file))
