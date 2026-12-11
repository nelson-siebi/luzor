extends RefCounted
class_name LuzorTheme

# LUZOR Official Racing Cinematic Theme (Night / Graphite / Electric / Silver / Steel)
const COL_NIGHT := Color(0.031, 0.039, 0.055)    # #080A0E
const COL_GRAPHITE := Color(0.078, 0.094, 0.125) # #141820
const COL_TEXT := Color(0.949, 0.961, 0.973)     # #F2F5F8 (Silver)
const COL_MUTED := Color(0.553, 0.600, 0.682)    # #8D99AE (Steel)
const COL_SUBTLE := Color(0.40, 0.45, 0.53)
const COL_ACCENT := Color(0.133, 0.902, 0.290)   # #22E64A (Electric — CTAs, active & perf only)
const COL_CYAN := COL_ACCENT                     # Backwards-compat alias unified to Electric
const COL_GLASS_BG := Color(0.078, 0.094, 0.125, 0.72)
const COL_GLASS_BORDER := Color(0.553, 0.600, 0.682, 0.22)


static func make_frosted_backdrop() -> ColorRect:
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur_strength : hint_range(0.0, 1.0) = 1.0;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 7.0 * blur_strength;
	vec4 col = textureLod(screen_tex, SCREEN_UV, 3.2 * blur_strength) * 0.36;
	col += textureLod(screen_tex, SCREEN_UV + vec2(px.x, 0.0), 2.6 * blur_strength) * 0.16;
	col += textureLod(screen_tex, SCREEN_UV - vec2(px.x, 0.0), 2.6 * blur_strength) * 0.16;
	col += textureLod(screen_tex, SCREEN_UV + vec2(0.0, px.y), 2.6 * blur_strength) * 0.16;
	col += textureLod(screen_tex, SCREEN_UV - vec2(0.0, px.y), 2.6 * blur_strength) * 0.16;
	vec3 dark_glass = mix(col.rgb * 0.42, vec3(0.03, 0.04, 0.06), 0.56);
	COLOR = vec4(dark_glass, blur_strength);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	return rect


static func make_glass_panel(highlighted: bool = false, bg_alpha: float = 0.68, radius: int = 10, pad: int = 24) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	if highlighted:
		st.bg_color = Color(0.10, 0.12, 0.16, clampf(bg_alpha + 0.16, 0.0, 0.90))
		st.border_color = Color(0.133, 0.902, 0.290, 0.55)
	else:
		st.bg_color = Color(0.078, 0.094, 0.125, clampf(bg_alpha + 0.10, 0.48, 0.84))
		st.border_color = Color(0.553, 0.600, 0.682, 0.20)
	st.set_border_width_all(1)
	st.set_corner_radius_all(radius)
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	st.shadow_size = 20
	st.shadow_offset = Vector2(0, 8)
	st.content_margin_left = pad
	st.content_margin_right = pad
	st.content_margin_top = pad - 4
	st.content_margin_bottom = pad - 4
	return st


static func attach_button_juice(btn: Button) -> void:
	if btn.has_meta("_luzor_juice"):
		return
	btn.set_meta("_luzor_juice", true)
	var scale_to := func(target: Vector2):
		if not is_instance_valid(btn) or not btn.is_inside_tree():
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", target, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	btn.mouse_entered.connect(func(): scale_to.call(Vector2(1.035, 1.035)))
	btn.focus_entered.connect(func(): scale_to.call(Vector2(1.035, 1.035)))
	btn.mouse_exited.connect(func():
		if not btn.has_focus():
			scale_to.call(Vector2.ONE)
	)
	btn.focus_exited.connect(func(): scale_to.call(Vector2.ONE))


static func make_primary_cta(txt: String, min_sz: Vector2 = Vector2(280, 52), font_sz: int = 15) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = min_sz
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", Color(0.02, 0.05, 0.08))
	btn.add_theme_color_override("font_hover_color", Color(0.01, 0.03, 0.05))
	btn.add_theme_color_override("font_pressed_color", Color(0.01, 0.03, 0.05))
	btn.add_theme_color_override("font_focus_color", Color(0.01, 0.03, 0.05))
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.133, 0.902, 0.290, 0.98)
	n.skew = Vector2(-0.14, 0.0)
	n.set_corner_radius_all(6)
	n.shadow_color = Color(0.133, 0.902, 0.290, 0.22)
	n.shadow_size = 14
	n.shadow_offset = Vector2(0, 4)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.24, 0.96, 0.38, 1.0)
	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = Color(0.09, 0.72, 0.22, 1.0)
	var f := n.duplicate() as StyleBoxFlat
	f.bg_color = Color(0.949, 0.961, 0.973, 1.0)
	f.border_color = Color(0.133, 0.902, 0.290, 1.0)
	f.set_border_width_all(2)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("focus", f)
	attach_button_juice(btn)
	return btn


static func make_glass_button(txt: String, min_sz: Vector2 = Vector2(200, 44), font_sz: int = 13, active: bool = false) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = min_sz
	btn.add_theme_font_size_override("font_size", font_sz)
	set_glass_button_active(btn, active)
	attach_button_juice(btn)
	return btn


static func set_glass_button_active(btn: Button, active: bool) -> void:
	var n := StyleBoxFlat.new()
	n.skew = Vector2(-0.12, 0.0)
	n.set_corner_radius_all(6)
	n.set_border_width_all(1)
	if active:
		# Solid crisp white pill with dark text (zero AI colored borders!)
		n.bg_color = Color(0.94, 0.96, 0.98, 0.96)
		n.border_color = Color(1.0, 1.0, 1.0, 0.0)
		btn.add_theme_color_override("font_color", Color(0.05, 0.06, 0.09))
		btn.add_theme_color_override("font_hover_color", Color(0.03, 0.04, 0.06))
		btn.add_theme_color_override("font_pressed_color", Color(0.03, 0.04, 0.06))
		btn.add_theme_color_override("font_focus_color", Color(0.03, 0.04, 0.06))
	else:
		n.bg_color = Color(1.0, 1.0, 1.0, 0.05)
		n.border_color = Color(1.0, 1.0, 1.0, 0.09)
		btn.add_theme_color_override("font_color", Color(0.84, 0.88, 0.93))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_pressed_color", Color.WHITE)
		btn.add_theme_color_override("font_focus_color", Color.WHITE)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(1.0, 1.0, 1.0, 1.0) if active else Color(1.0, 1.0, 1.0, 0.12)
	h.border_color = Color(1.0, 1.0, 1.0, 0.0) if active else Color(1.0, 1.0, 1.0, 0.22)
	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = Color(0.84, 0.87, 0.91, 1.0) if active else Color(1.0, 1.0, 1.0, 0.18)
	var f := n.duplicate() as StyleBoxFlat
	f.bg_color = Color(0.949, 0.961, 0.973, 1.0) if active else Color(0.133, 0.902, 0.290, 0.14)
	f.border_color = Color(0.133, 0.902, 0.290, 1.0)
	f.set_border_width_all(2)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("focus", f)


static func make_nav_tab(txt: String) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(118, 38)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
	set_nav_tab_active(btn, false)
	return btn


static func set_nav_tab_active(btn: Button, active: bool) -> void:
	var st := StyleBoxFlat.new()
	st.skew = Vector2(-0.14, 0.0)
	st.set_corner_radius_all(5)
	if active:
		st.bg_color = Color(0.133, 0.902, 0.290, 0.14)
		st.border_color = Color(0.133, 0.902, 0.290, 0.95)
		st.border_width_bottom = 2
		btn.add_theme_color_override("font_color", COL_TEXT)
	else:
		st.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		btn.add_theme_color_override("font_color", COL_MUTED)
	var h := st.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.133, 0.902, 0.290, 0.20) if active else Color(0.949, 0.961, 0.973, 0.07)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", st)


static func make_slider(initial_val: float) -> HSlider:
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = initial_val
	sl.custom_minimum_size = Vector2(240, 26)
	var rail := StyleBoxFlat.new()
	rail.bg_color = Color(1.0, 1.0, 1.0, 0.14)
	rail.set_corner_radius_all(4)
	rail.content_margin_top = 4
	rail.content_margin_bottom = 4
	var fill := StyleBoxFlat.new()
	fill.bg_color = COL_ACCENT
	fill.set_corner_radius_all(4)
	var fill_hi := StyleBoxFlat.new()
	fill_hi.bg_color = Color(0.96, 0.98, 1.0, 0.96)
	fill_hi.set_corner_radius_all(4)
	sl.add_theme_stylebox_override("slider", rail)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill_hi)
	sl.focus_entered.connect(func():
		rail.border_color = Color(1.0, 1.0, 1.0, 0.78)
		rail.set_border_width_all(1)
	)
	sl.focus_exited.connect(func():
		rail.set_border_width_all(0)
	)
	return sl


static func make_progress_bar(max_val: float = 10.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = max_val
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(140, 8)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1.0, 1.0, 1.0, 0.10)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = COL_CYAN
	fg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	return bar


static func make_hairline() -> ColorRect:
	var r := ColorRect.new()
	r.custom_minimum_size = Vector2(0, 1)
	r.color = Color(1.0, 1.0, 1.0, 0.10)
	return r
