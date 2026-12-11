extends CanvasLayer

## LUZOR Cinematic Asynchronous Loading Screen (Autoload: LoadingScreen)
## Eliminates ALL black screens during scene transitions (Menu -> Race, Restart, Race -> Menu)
## using ResourceLoader.load_threaded_request + GT7-style vector track outline + live progress bar.

const TrackDatabase = preload("res://scripts/data/track_database.gd")
const TrackOutlineView = preload("res://scripts/ui/components/track_outline_view.gd")

const TIPS := [
	"ASTUCE : Appuyez sur [C] ou [Y] manette pour changer de vue (Intérieur • Normale • Éloignée).",
	"ASTUCE : Anticipez les virages en déclenchant un drift contrôlé pour recharger votre Nitro.",
	"ASTUCE : Tirez vos pouvoirs vers l'arrière avec [V] pour contrer un poursuivant.",
	"ASTUCE : En mode LAN, utilisez le bouton 1-clic 'Débloquer LAN' si Windows bloque le salon.",
]

var _root: Control
var _eyebrow_lbl: Label
var _title_lbl: Label
var _sub_lbl: Label
var _status_lbl: Label
var _pct_lbl: Label
var _tip_lbl: Label
var _bar_fill: ColorRect
var _outline_view: Control

var _is_loading: bool = false
var _target_path: String = ""
var _visual_progress: float = 0.0
var _phase_frames: int = 0
var _fading_out: bool = false
var _use_direct_load: bool = false
var _load_elapsed: float = 0.0
var _awaiting_scene_ready: bool = false
var _scene_ready_elapsed: float = 0.0


func set_assembly_progress(ratio: float, status_text: String) -> void:
	if not _is_loading:
		return
	_visual_progress = maxf(_visual_progress, clampf(ratio, 0.0, 0.99))
	_update_progress_ui(_visual_progress, status_text)


func finish_loading() -> void:
	if not _is_loading or _fading_out:
		return
	_awaiting_scene_ready = false
	_update_progress_ui(1.0, "PRÊT")
	_begin_fade_out()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func transition_to_scene(scene_path: String, custom_title: String = "") -> void:
	if _is_loading:
		return
	_is_loading = true
	_fading_out = false
	_target_path = scene_path
	_visual_progress = 0.08
	_phase_frames = 0
	_load_elapsed = 0.0
	_awaiting_scene_ready = false
	_scene_ready_elapsed = 0.0
	# WebGL single-thread export cannot run ResourceLoader.load_threaded_request (hangs at 50%!)
	_use_direct_load = OS.has_feature("web")

	get_tree().paused = false
	_populate_metadata(scene_path, custom_title)

	visible = true
	_root.modulate.a = 1.0
	_update_progress_ui(0.15, "INITIALISATION DU MOTEUR 3D…")

	if not _use_direct_load:
		var err := ResourceLoader.load_threaded_request(scene_path)
		if err != OK:
			_use_direct_load = true


func _process(delta: float) -> void:
	if not _is_loading or _fading_out:
		return

	if _awaiting_scene_ready:
		_scene_ready_elapsed += delta
		# Safety watchdog: never trap the player on the loading screen forever
		if _scene_ready_elapsed > 14.0:
			finish_loading()
		return

	_load_elapsed += delta
	var is_race_scene := ("main.tscn" in _target_path)
	if _use_direct_load:
		_phase_frames += 1
		if _phase_frames == 1:
			_update_progress_ui(0.32, "PRÉPARATION DU CIRCUIT…")
		elif _phase_frames == 2:
			_update_progress_ui(0.45, "OUVERTURE DE LA SCÈNE DE COURSE…" if is_race_scene else "CHARGEMENT DU MENU…")
		elif _phase_frames >= 3:
			if is_race_scene:
				_awaiting_scene_ready = true
				_scene_ready_elapsed = 0.0
				get_tree().change_scene_to_file(_target_path)
			else:
				get_tree().change_scene_to_file(_target_path)
				_update_progress_ui(1.0, "PRÊT")
				_begin_fade_out()
		return

	var prog: Array = []
	var status := ResourceLoader.load_threaded_get_status(_target_path, prog)

	var real_p := 0.15
	if not prog.is_empty():
		real_p = clampf(float(prog[0]), 0.0, 1.0)

	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS and _load_elapsed < 4.5:
		var cap := 0.42 if is_race_scene else 0.82
		_visual_progress = move_toward(_visual_progress, maxf(_visual_progress, real_p * cap), delta * 1.4)
		var msg := "CHARGEMENT DES TEXTURES PBR & MODÈLES 3D…" if _visual_progress < 0.30 else "PRÉPARATION DU CIRCUIT & DES SHADERS…"
		_update_progress_ui(_visual_progress, msg)
	elif status == ResourceLoader.THREAD_LOAD_LOADED:
		_visual_progress = move_toward(_visual_progress, 0.48 if is_race_scene else 0.96, delta * 3.2)
		_update_progress_ui(_visual_progress, "ASSEMBLAGE PROGRESSIF DE LA SCÈNE…" if is_race_scene else "ASSEMBLAGE DE LA SCÈNE…")
		_phase_frames += 1
		if _phase_frames >= 2:
			var packed := ResourceLoader.load_threaded_get(_target_path) as PackedScene
			if is_race_scene:
				_awaiting_scene_ready = true
				_scene_ready_elapsed = 0.0
				if packed != null:
					get_tree().change_scene_to_packed(packed)
				else:
					get_tree().change_scene_to_file(_target_path)
			else:
				if packed != null:
					get_tree().change_scene_to_packed(packed)
				else:
					get_tree().change_scene_to_file(_target_path)
				_update_progress_ui(1.0, "PRÊT")
				_begin_fade_out()
	else:
		# Watchdog timeout or non-threaded fallback -> guarantees ZERO freeze!
		if is_race_scene:
			_awaiting_scene_ready = true
			_scene_ready_elapsed = 0.0
			get_tree().change_scene_to_file(_target_path)
		else:
			get_tree().change_scene_to_file(_target_path)
			_update_progress_ui(1.0, "PRÊT")
			_begin_fade_out()


func _begin_fade_out() -> void:
	_fading_out = true
	# Wait 3 rendered frames in the newly loaded scene so shaders & Forward+ frame are visible underneath
	for _i in range(3):
		if is_inside_tree():
			await get_tree().process_frame
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		visible = false
		_is_loading = false
		_fading_out = false
	)


func _populate_metadata(scene_path: String, custom_title: String) -> void:
	var is_race := ("main.tscn" in scene_path)
	var t_spec: Dictionary = TrackDatabase.get_track(GameState.selected_track_id) if GameState != null else TrackDatabase.TRACKS[0]

	if is_race:
		_eyebrow_lbl.text = str(t_spec.get("region", "LUZOR RACING")).to_upper()
		_title_lbl.text = (custom_title if custom_title != "" else str(t_spec.get("name", "CIRCUIT"))).to_upper()
		var tod := str(GameState.selected_time_of_day) if GameState != null else "DAY"
		var tod_fr := "JOUR" if tod == "DAY" else ("COUCHER DE SOLEIL" if tod == "SUNSET" else "NUIT")
		var mode := str(GameState.game_mode) if GameState != null else "QUICK_RACE"
		_sub_lbl.text = "%s   •   %s   •   %s" % [mode.replace("_", " "), tod_fr, str(t_spec.get("subtitle", ""))]
		if _outline_view != null and _outline_view.has_method("set_track_spec"):
			_outline_view.visible = true
			_outline_view.call("set_track_spec", t_spec, true)
	else:
		_eyebrow_lbl.text = "NELSIUS STUDIO • LUZOR"
		_title_lbl.text = (custom_title if custom_title != "" else "RETOUR AU MENU PRINCIPAL").to_upper()
		_sub_lbl.text = "Chargement du showroom 3D et de votre garage…"
		if _outline_view != null:
			_outline_view.visible = false

	_tip_lbl.text = TIPS[randi() % TIPS.size()]


func _update_progress_ui(ratio: float, status_text: String) -> void:
	var r := clampf(ratio, 0.0, 1.0)
	if _status_lbl != null:
		_status_lbl.text = status_text
	if _pct_lbl != null:
		_pct_lbl.text = "%d%%" % int(round(r * 100.0))
	if _bar_fill != null:
		_bar_fill.anchor_right = r


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# Deep Night background (#080A0E)
	var bg := ColorRect.new()
	bg.color = Color(0.031, 0.039, 0.055, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)

	# Top Electric hairline accent (#22E64A)
	var top_line := ColorRect.new()
	top_line.color = Color(0.133, 0.902, 0.290, 0.9)
	top_line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_line.offset_bottom = 3
	_root.add_child(top_line)

	# Center content layout
	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 72
	hbox.offset_right = -72
	hbox.offset_top = 120
	hbox.offset_bottom = -160
	hbox.add_theme_constant_override("separation", 48)
	_root.add_child(hbox)

	var left_v := VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.alignment = BoxContainer.ALIGNMENT_CENTER
	left_v.add_theme_constant_override("separation", 12)
	hbox.add_child(left_v)

	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.add_theme_font_size_override("font_size", 14)
	_eyebrow_lbl.add_theme_color_override("font_color", Color(0.133, 0.902, 0.290))
	left_v.add_child(_eyebrow_lbl)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 46)
	_title_lbl.add_theme_color_override("font_color", Color(0.949, 0.961, 0.973))
	left_v.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.add_theme_font_size_override("font_size", 16)
	_sub_lbl.add_theme_color_override("font_color", Color(0.553, 0.600, 0.682))
	left_v.add_child(_sub_lbl)

	# Right side: GT7-style vector track outline card
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(340, 260)
	right_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.078, 0.094, 0.125, 0.85)
	rsb.border_color = Color(0.553, 0.600, 0.682, 0.22)
	rsb.set_border_width_all(1)
	rsb.corner_radius_top_left = 10
	rsb.corner_radius_top_right = 10
	rsb.corner_radius_bottom_left = 10
	rsb.corner_radius_bottom_right = 10
	rsb.set_content_margin_all(20)
	right_panel.add_theme_stylebox_override("panel", rsb)
	hbox.add_child(right_panel)

	_outline_view = TrackOutlineView.new()
	_outline_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_outline_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_child(_outline_view)

	# Bottom progress dock
	var bot_v := VBoxContainer.new()
	bot_v.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_v.offset_left = 72
	bot_v.offset_right = -72
	bot_v.offset_top = -125
	bot_v.offset_bottom = -34
	bot_v.add_theme_constant_override("separation", 8)
	_root.add_child(bot_v)

	var stat_row := HBoxContainer.new()
	bot_v.add_child(stat_row)

	_status_lbl = Label.new()
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", Color(0.949, 0.961, 0.973))
	stat_row.add_child(_status_lbl)

	_pct_lbl = Label.new()
	_pct_lbl.add_theme_font_size_override("font_size", 15)
	_pct_lbl.add_theme_color_override("font_color", Color(0.133, 0.902, 0.290))
	stat_row.add_child(_pct_lbl)

	# Progress bar track & Electric fill
	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0.12, 0.145, 0.19, 1.0)
	bar_bg.custom_minimum_size = Vector2(0, 6)
	bot_v.add_child(bar_bg)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.133, 0.902, 0.290, 1.0)
	_bar_fill.anchor_left = 0.0
	_bar_fill.anchor_top = 0.0
	_bar_fill.anchor_bottom = 1.0
	_bar_fill.anchor_right = 0.06
	bar_bg.add_child(_bar_fill)

	_tip_lbl = Label.new()
	_tip_lbl.add_theme_font_size_override("font_size", 12)
	_tip_lbl.add_theme_color_override("font_color", Color(0.553, 0.600, 0.682))
	bot_v.add_child(_tip_lbl)
