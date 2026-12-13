extends Node
## Developer live preview. Run with `-- --live`: every half second this checks the project's
## .gd and .tscn files, and when one changes it reloads that code and restarts the current
## screen, so design edits appear in the open window right away.
## Does nothing in normal play or in exported builds.

const INTERVAL := 0.5

var active := false
var times := {}   # res:// path -> modified time
var acc := 0.0

func _ready() -> void:
	active = OS.get_cmdline_user_args().has("--live") and not OS.has_feature("template")
	set_process(active)
	if active:
		_scan()
		print("[live] watching for changes...")
		_snapshot()

func _process(delta: float) -> void:
	acc += delta
	if acc < INTERVAL:
		return
	acc = 0.0
	var changed := _scan()
	if not changed.is_empty():
		_reload.call_deferred(changed)

## Returns the files whose modified time changed since the last scan.
func _scan() -> Array:
	var out := []
	for p in _list("res://"):
		var m := FileAccess.get_modified_time(p)
		if times.has(p) and times[p] != m:
			out.append(p)
		times[p] = m
	return out

func _list(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if not sub.begins_with(".") and sub != "docs":
			out.append_array(_list(dir.path_join(sub)))
	return out

func _reload(changed: Array) -> void:
	var tree := get_tree()
	var scene := tree.current_scene
	var path := scene.scene_file_path if scene else "res://scenes/MainMenu.tscn"
	# Free the screen first: a script can only be recompiled when nothing is using it.
	if scene:
		scene.free()
	var ok := true
	for p in changed:
		if p.begins_with("res://autoload/"):
			print("[live] %s is a global script: restart the preview to see this change" % p)
		elif p.ends_with(".tscn"):
			ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_REPLACE)
	# Recompile every loaded game script, changed ones first: scripts that call into a
	# changed script (e.g. Player -> Look) must be rebuilt too to pick up the new code.
	var order: Array = changed.duplicate()
	for p in times.keys():
		if not order.has(p):
			order.append(p)
	for p in order:
		if not p.ends_with(".gd") or p.begins_with("res://autoload/") or not ResourceLoader.has_cached(p):
			continue
		var s := load(p) as GDScript
		if s == null:
			continue
		s.source_code = FileAccess.get_file_as_string(p)
		var err := s.reload(false)
		if err != OK:
			ok = false
			print("[live] could not reload %s (error %d), fix the script and save again" % [p, err])
	var packed := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene
	if packed:
		tree.change_scene_to_packed(packed)
	print("[live] reloaded %s%s" % [", ".join(changed.map(func(x): return x.get_file())), "" if ok else " (with errors)"])
	_snapshot()

## Saves what the window shows to user://live_preview.png (so changes can be checked).
func _snapshot() -> void:
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png("user://live_preview.png")
	print("[live] snapshot: %s" % ProjectSettings.globalize_path("user://live_preview.png"))
