extends Control
class_name TrackPreviewMontage

## LUZOR Cinematic City Video-Montage Player (Ken Burns Zoom/Pan + Crossfade)
## Cycles smoothly through real city/circuit shots with zero video-codec overhead
## and pairs cleanly with a live white vector TrackOutlineView in the corner.

const TrackOutlineView = preload("res://scripts/ui/components/track_outline_view.gd")

const SLIDE_DURATION := 3.6
const FADE_DURATION := 0.85

var _tex_a: TextureRect
var _tex_b: TextureRect
var _outline_card: PanelContainer
var _outline_view: Control
var _live_badge: Label

var _slides: Array[Texture2D] = []
var _slide_idx: int = 0
var _timer: float = 0.0
var _using_a: bool = true
var _current_track_id: String = ""


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_tex_a = _make_slide_rect()
	_tex_b = _make_slide_rect()
	_tex_b.modulate.a = 0.0
	add_child(_tex_a)
	add_child(_tex_b)

	# Top-left discreet "APERÇU VILLE" live montage badge
	var badge_box := PanelContainer.new()
	badge_box.offset_left = 24; badge_box.offset_top = 18
	badge_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.03, 0.04, 0.06, 0.72)
	bsb.border_color = Color(0.133, 0.902, 0.290, 0.65)
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(4)
	bsb.content_margin_left = 10; bsb.content_margin_right = 10
	bsb.content_margin_top = 4; bsb.content_margin_bottom = 4
	badge_box.add_theme_stylebox_override("panel", bsb)
	add_child(badge_box)

	_live_badge = Label.new()
	_live_badge.text = "●  MONTAGE VILLE — APERÇU DU PARCOURS"
	_live_badge.add_theme_font_size_override("font_size", 11)
	_live_badge.add_theme_color_override("font_color", Color(0.133, 0.902, 0.290))
	badge_box.add_child(_live_badge)

	# Top-right prominent crisp white vector Circuit Schematic paired with the city montage!
	_outline_card = PanelContainer.new()
	_outline_card.anchor_left = 1.0; _outline_card.anchor_right = 1.0
	_outline_card.anchor_top = 0.0; _outline_card.anchor_bottom = 0.0
	_outline_card.offset_left = -244; _outline_card.offset_right = -24
	_outline_card.offset_top = 18; _outline_card.offset_bottom = 178
	_outline_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var osb := StyleBoxFlat.new()
	osb.bg_color = Color(0.03, 0.04, 0.06, 0.72)
	osb.border_color = Color(0.133, 0.902, 0.290, 0.55)
	osb.set_border_width_all(1)
	osb.set_corner_radius_all(8)
	osb.set_content_margin_all(12)
	_outline_card.add_theme_stylebox_override("panel", osb)
	add_child(_outline_card)

	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 4)
	ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_outline_card.add_child(ov)

	var o_lbl := Label.new()
	o_lbl.text = "SCHÉMA DU CIRCUIT"
	o_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	o_lbl.add_theme_font_size_override("font_size", 10)
	o_lbl.add_theme_color_override("font_color", Color(0.55, 0.62, 0.70))
	ov.add_child(o_lbl)

	_outline_view = TrackOutlineView.new()
	_outline_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_outline_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ov.add_child(_outline_view)


func _make_slide_rect() -> TextureRect:
	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func set_track(track_id: String, points: Array) -> void:
	if _outline_view != null and _outline_view.has_method("set_track_spec"):
		_outline_view.call("set_track_spec", {"points": points}, true)

	if track_id == _current_track_id and not _slides.is_empty():
		return
	_current_track_id = track_id
	_slides.clear()

	# Load all available city/circuit montage shots for this track
	for idx in range(1, 5):
		for ext in ["png", "webp", "jpg"]:
			var path := "res://assets/ui/tracks/%s_%d.%s" % [track_id, idx, ext]
			if ResourceLoader.exists(path):
				var t := load(path) as Texture2D
				if t != null:
					_slides.append(t)
				break

	_slide_idx = 0
	_timer = 0.0
	_using_a = true
	if not _slides.is_empty():
		_tex_a.texture = _slides[0]
		_tex_a.modulate.a = 1.0
		_tex_a.scale = Vector2.ONE
		_tex_b.modulate.a = 0.0
		if _live_badge != null:
			_live_badge.text = "●  MONTAGE VILLE — VUE 1/%d" % _slides.size()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _slides.is_empty():
		return

	_timer += delta
	var u := clampf(_timer / SLIDE_DURATION, 0.0, 1.0)
	var active_rect := _tex_a if _using_a else _tex_b
	var prev_rect := _tex_b if _using_a else _tex_a

	# Smooth Ken Burns cinematic zoom + slight pan
	active_rect.pivot_offset = size * 0.5
	var sc := lerpf(1.02, 1.10, u)
	active_rect.scale = Vector2(sc, sc)

	# Crossfade transition at the start of each new shot
	if _timer < FADE_DURATION and _slides.size() > 1:
		var ft := clampf(_timer / FADE_DURATION, 0.0, 1.0)
		active_rect.modulate.a = ft
		prev_rect.modulate.a = 1.0 - ft
	else:
		active_rect.modulate.a = 1.0
		prev_rect.modulate.a = 0.0

	if _timer >= SLIDE_DURATION and _slides.size() > 1:
		_timer = 0.0
		_slide_idx = (_slide_idx + 1) % _slides.size()
		_using_a = not _using_a
		var next_rect := _tex_a if _using_a else _tex_b
		next_rect.texture = _slides[_slide_idx]
		next_rect.scale = Vector2(1.02, 1.02)
		next_rect.modulate.a = 0.0
		if _live_badge != null:
			_live_badge.text = "●  MONTAGE VILLE — VUE %d/%d" % [_slide_idx + 1, _slides.size()]
