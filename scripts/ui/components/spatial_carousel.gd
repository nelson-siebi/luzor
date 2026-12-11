extends Control
class_name SpatialCarousel

## LUZOR Spatial CoverFlow Carousel (Blur-Inspired UX in Racing Cinematic Electric #22E64A)
## One focused task at center + neighboring cards receding cleanly into depth on left & right.

signal item_activated(item_id: String)
signal selection_changed(item_id: String, title: String)

const COL_BG := Color(0.04, 0.055, 0.08, 0.72)
const COL_BG_ACTIVE := Color(0.05, 0.14, 0.09, 0.78)
const COL_ELECTRIC := Color(0.133, 0.902, 0.290, 1.0)
const COL_SILVER := Color(0.949, 0.961, 0.973, 1.0)
const COL_STEEL := Color(0.553, 0.600, 0.682, 1.0)

var items: Array[Dictionary] = []
var selected_idx: int = 0
var _visual_idx: float = 0.0
var _card_rects: Array[Dictionary] = []
var _joy_cooldown: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL


func set_items(new_items: Array[Dictionary], initial_idx: int = 0) -> void:
	items = new_items
	selected_idx = clampi(initial_idx, 0, max(0, items.size() - 1))
	_visual_idx = float(selected_idx)
	queue_redraw()
	if not items.is_empty():
		emit_signal("selection_changed", str(items[selected_idx]["id"]), str(items[selected_idx]["title"]))


func move_selection(delta_idx: int) -> void:
	if items.is_empty():
		return
	selected_idx = posmod(selected_idx + delta_idx, items.size())
	emit_signal("selection_changed", str(items[selected_idx]["id"]), str(items[selected_idx]["title"]))
	queue_redraw()


func activate_current() -> void:
	if items.is_empty():
		return
	emit_signal("item_activated", str(items[selected_idx]["id"]))


func _process(delta: float) -> void:
	if not is_visible_in_tree() or items.is_empty():
		return

	# Shortest circular distance for smooth wrap-around animation
	var n := float(items.size())
	var diff := fposmod(float(selected_idx) - _visual_idx + n * 0.5, n) - n * 0.5
	if absf(diff) > 0.002:
		_visual_idx = fposmod(_visual_idx + diff * minf(1.0, delta * 11.5), n)
		queue_redraw()
	else:
		_visual_idx = float(selected_idx)

	# Gamepad left/right stick & D-pad support
	_joy_cooldown = maxf(0.0, _joy_cooldown - delta)
	var pads := Input.get_connected_joypads()
	if not pads.is_empty() and _joy_cooldown <= 0.0:
		var pad_id: int = pads[0]
		var ax := Input.get_joy_axis(pad_id, JOY_AXIS_LEFT_X)
		var d_left := Input.is_joy_button_pressed(pad_id, JOY_BUTTON_DPAD_LEFT) or ax < -0.55
		var d_right := Input.is_joy_button_pressed(pad_id, JOY_BUTTON_DPAD_RIGHT) or ax > 0.55
		if d_left:
			move_selection(-1)
			_joy_cooldown = 0.22
		elif d_right:
			move_selection(1)
			_joy_cooldown = 0.22


func _gui_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or items.is_empty():
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_LEFT:
			move_selection(-1)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN or mb.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
			move_selection(1)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			var mp := mb.position
			# Check center card first, then side cards
			for entry in _card_rects:
				var r: Rect2 = entry["rect"]
				if r.has_point(mp):
					var idx: int = int(entry["idx"])
					if idx == selected_idx:
						activate_current()
					else:
						selected_idx = idx
						emit_signal("selection_changed", str(items[selected_idx]["id"]), str(items[selected_idx]["title"]))
						queue_redraw()
					accept_event()
					return


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or items.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_LEFT or kc == KEY_A or kc == KEY_Q:
			move_selection(-1)
			get_viewport().set_input_as_handled()
		elif kc == KEY_RIGHT or kc == KEY_D:
			move_selection(1)
			get_viewport().set_input_as_handled()
		elif kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE:
			activate_current()
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and event.pressed:
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_A or jb == JOY_BUTTON_X or jb == JOY_BUTTON_START:
			activate_current()
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_DPAD_LEFT:
			move_selection(-1)
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_DPAD_RIGHT:
			move_selection(1)
			get_viewport().set_input_as_handled()


func _draw() -> void:
	_card_rects.clear()
	if items.is_empty():
		return

	var w := size.x
	var h := size.y
	var cx := w * 0.5
	var cy := h * 0.52
	var n := items.size()
	var font := ThemeDB.fallback_font

	# Build draw order from farthest (-2, +2) to center (0) so center card renders on top!
	var draw_list: Array[Dictionary] = []
	for i in range(n):
		var rel := fposmod(float(i) - _visual_idx + float(n) * 0.5, float(n)) - float(n) * 0.5
		if absf(rel) <= 2.6:
			draw_list.append({"idx": i, "rel": rel, "dist": absf(rel)})
	draw_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) > float(b["dist"]))

	var base_card := minf(212.0, minf(w * 0.19, h * 0.42))

	for entry in draw_list:
		var idx: int = int(entry["idx"])
		var rel: float = float(entry["rel"])
		var dist: float = float(entry["dist"])
		var item: Dictionary = items[idx]

		var sc := clampf(1.0 - dist * 0.24, 0.46, 1.0)
		var alpha := clampf(1.0 - dist * 0.36, 0.16, 1.0)
		var is_center := dist < 0.35

		var card_w := base_card * sc * (1.0 - dist * 0.08) # Subtle foreshortening like 3D coverflow
		var card_h := base_card * sc
		var x_pos := cx + rel * (base_card * 1.08) - signf(rel) * (dist * dist * 16.0)
		var y_pos := cy + dist * 8.0
		var rect := Rect2(x_pos - card_w * 0.5, y_pos - card_h * 0.5, card_w, card_h)

		# Store hit rect (center card prepended so clicks prioritize center)
		if is_center:
			_card_rects.push_front({"idx": idx, "rect": rect})
		else:
			_card_rects.append({"idx": idx, "rect": rect})

		# Outer soft glow on active center card
		if is_center:
			var glow_r := rect.grow(10.0)
			draw_rect(glow_r, Color(COL_ELECTRIC.r, COL_ELECTRIC.g, COL_ELECTRIC.b, 0.14 * alpha), true)

		# Translucent dark-glass tile
		var bg_c := COL_BG_ACTIVE if is_center else COL_BG
		bg_c.a *= alpha
		draw_rect(rect, bg_c, true)

		# Crisp border (Electric Green on center, muted steel on neighbors)
		var border_c := COL_ELECTRIC if is_center else COL_STEEL
		border_c.a = (0.95 if is_center else 0.35) * alpha
		draw_rect(rect, border_c, false, 2.4 if is_center else 1.2)

		# Bottom luminous accent bar on center card (signature Blur touch!)
		if is_center:
			var bar_r := Rect2(rect.position.x + 12.0, rect.end.y - 5.0, rect.size.x - 24.0, 3.5)
			draw_rect(bar_r, Color(COL_ELECTRIC.r, COL_ELECTRIC.g, COL_ELECTRIC.b, 0.95), true)

		# Crisp vector icon inside tile
		var icon_col := COL_ELECTRIC if is_center else Color(0.75, 0.84, 0.90)
		icon_col.a = (0.98 if is_center else 0.65) * alpha
		_draw_icon(str(item.get("icon", "PLAY")), rect.get_center(), minf(card_w, card_h) * 0.28, icon_col)

		# Title floating directly ABOVE each card (huge & luminous on center, smaller on neighbors)
		var title_txt := str(item.get("title", "")).to_upper()
		var t_size := int(round(28.0 if is_center else (17.0 if dist < 1.5 else 13.0)))
		var t_col := COL_SILVER if is_center else COL_STEEL
		t_col.a = alpha
		var t_pos := Vector2(rect.position.x - 40.0, rect.position.y - (16.0 if is_center else 10.0))
		draw_string(font, t_pos, title_txt, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x + 80.0, t_size, t_col)

		# Subtitle floating cleanly below center card ONLY
		if is_center:
			var sub_txt := str(item.get("subtitle", ""))
			if sub_txt != "":
				var s_pos := Vector2(cx - 260.0, rect.end.y + 34.0)
				draw_string(font, s_pos, sub_txt, HORIZONTAL_ALIGNMENT_CENTER, 520.0, 14, Color(0.84, 0.89, 0.94, 0.90))


func _draw_icon(icon_type: String, c: Vector2, r: float, col: Color) -> void:
	match icon_type:
		"CAREER":
			# Championship trophy cup
			draw_arc(c + Vector2(0, -r * 0.25), r * 0.58, 0.0, PI, 20, col, 4.5, true)
			draw_line(c + Vector2(-r * 0.58, -r * 0.65), c + Vector2(r * 0.58, -r * 0.65), col, 4.5, true)
			draw_line(c + Vector2(-r * 0.58, -r * 0.65), c + Vector2(-r * 0.58, -r * 0.25), col, 4.5, true)
			draw_line(c + Vector2(r * 0.58, -r * 0.65), c + Vector2(r * 0.58, -r * 0.25), col, 4.5, true)
			draw_line(c + Vector2(0, r * 0.33), c + Vector2(0, r * 0.72), col, 5.0, true)
			draw_line(c + Vector2(-r * 0.42, r * 0.72), c + Vector2(r * 0.42, r * 0.72), col, 5.0, true)
		"RACE":
			# Racing speed chevron / play arrow
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.45, -r * 0.68),
				c + Vector2(r * 0.72, 0.0),
				c + Vector2(-r * 0.45, r * 0.68),
			])
			draw_colored_polygon(pts, col)
		"CIRCUITS":
			# Winding track circuit loop
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.65, r * 0.45),
				c + Vector2(-r * 0.65, -r * 0.45),
				c + Vector2(r * 0.25, -r * 0.65),
				c + Vector2(r * 0.72, -r * 0.10),
				c + Vector2(r * 0.35, r * 0.62),
				c + Vector2(-r * 0.65, r * 0.45),
			])
			draw_polyline(pts, col, 4.5, true)
			draw_circle(c + Vector2(-r * 0.65, 0.0), 5.5, col)
		"GARAGE":
			# Sleek car silhouette
			var body := PackedVector2Array([
				c + Vector2(-r * 0.85, r * 0.25),
				c + Vector2(-r * 0.78, -r * 0.12),
				c + Vector2(-r * 0.35, -r * 0.48),
				c + Vector2(r * 0.32, -r * 0.48),
				c + Vector2(r * 0.72, -r * 0.10),
				c + Vector2(r * 0.88, r * 0.25),
			])
			draw_colored_polygon(body, col)
			draw_circle(c + Vector2(-r * 0.48, r * 0.32), r * 0.22, Color(0.04, 0.05, 0.07, col.a))
			draw_circle(c + Vector2(r * 0.48, r * 0.32), r * 0.22, Color(0.04, 0.05, 0.07, col.a))
		"LAN", "ONLINE":
			# Network / multiplayer globe rings
			draw_arc(c, r * 0.68, 0.0, TAU, 28, col, 4.0, true)
			draw_line(c + Vector2(-r * 0.68, 0), c + Vector2(r * 0.68, 0), col, 3.0, true)
			draw_line(c + Vector2(0, -r * 0.68), c + Vector2(0, r * 0.68), col, 3.0, true)
			draw_arc(c, r * 0.35, 0.0, TAU, 20, col, 2.5, true)
		"PROFILE":
			# Driver silhouette (exact Blur Career/Profile icon!)
			draw_arc(c, r * 0.75, 0.0, TAU, 28, col, 4.0, true)
			draw_circle(c + Vector2(0, -r * 0.22), r * 0.24, col)
			draw_arc(c + Vector2(0, r * 0.42), r * 0.42, PI, TAU, 18, col, 5.5, true)
		"SETTINGS":
			# Precision gear wheel
			draw_arc(c, r * 0.46, 0.0, TAU, 24, col, 5.0, true)
			for k in range(8):
				var ang := float(k) * (TAU / 8.0)
				draw_line(c + Vector2(cos(ang), sin(ang)) * (r * 0.52), c + Vector2(cos(ang), sin(ang)) * (r * 0.76), col, 5.0, true)
		"QUIT":
			# Clean power icon (exact Blur Quit icon!)
			draw_arc(c, r * 0.56, -PI * 0.28, PI * 1.28, 24, col, 5.0, true)
			draw_line(c + Vector2(0, -r * 0.75), c + Vector2(0, -r * 0.08), col, 5.5, true)
		_:
			draw_circle(c, r * 0.45, col)
