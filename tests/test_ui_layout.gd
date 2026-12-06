extends SceneTree
# Automated headless layout & gamepad-focus check (from godot-ui-control Pattern 4)
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1536, 720), Vector2i(1280, 864)]

func _initialize() -> void:
	var failed := 0
	for sz in SIZES:
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)
		var menu_scene := load("res://scenes/menu.tscn") as PackedScene
		var ui := menu_scene.instantiate()
		vp.add_child(ui)
		await process_frame
		await process_frame
		await process_frame
		var screen := Rect2(Vector2.ZERO, Vector2(sz)).grow(2.0)
		for node in ui.find_children("*", "Control", true, false):
			var c := node as Control
			if not c.is_visible_in_tree():
				continue
			if c.get_parent() is ScrollContainer:
				continue
			var r := c.get_global_rect()
			if r.size.x <= 0.0 or r.size.y <= 0.0:
				continue
			if not screen.encloses(r):
				failed += 1
				push_error("OFF-SCREEN at %s: %s -> %s" % [sz, ui.get_path_to(c), r])
		if vp.gui_get_focus_owner() == null:
			failed += 1
			push_error("NO GAMEPAD FOCUS at %s" % sz)
		vp.queue_free()
		await process_frame
	print("UI_LAYOUT_CHECK_FAILED=%d" % failed)
	quit(1 if failed > 0 else 0)
