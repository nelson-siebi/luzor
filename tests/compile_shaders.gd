extends SceneTree
# Automated headless shader compile check (from godot-shaders Pattern 4)

func _initialize() -> void:
	var paths := _find("res://", "gdshader")
	for path in paths:
		print("compiling ", path)
		var shader := load(path) as Shader
		if shader == null:
			push_error("Failed to load shader: " + path)
			quit(1)
			return
		shader.get_shader_uniform_list()
	print("Compiled %d shaders" % paths.size())
	quit(0)

func _find(dir: String, ext: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == ext:
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			found.append_array(_find(dir.path_join(sub), ext))
	return found
