extends RefCounted
class_name LuzorTransitionManager
## Racing Cinematic page transitions (slide + fade without breaking offset_top anchors).

const BASE_TOP_OFFSET := 74.0


static func _kill_active_tween(page_ctrl: Control) -> void:
	if page_ctrl.has_meta("_luzor_page_tw"):
		var old_tw: Variant = page_ctrl.get_meta("_luzor_page_tw")
		if old_tw is Tween and is_instance_valid(old_tw):
			(old_tw as Tween).kill()
		page_ctrl.remove_meta("_luzor_page_tw")


static func enter_page(host: Node, page_ctrl: Control, animate: bool = true) -> void:
	if page_ctrl == null or not is_instance_valid(page_ctrl):
		return
	_kill_active_tween(page_ctrl)
	page_ctrl.visible = true
	if not animate:
		page_ctrl.modulate.a = 1.0
		page_ctrl.offset_top = BASE_TOP_OFFSET
		return
	page_ctrl.modulate.a = 0.0
	page_ctrl.offset_top = BASE_TOP_OFFSET + 18.0
	var tw := host.create_tween().set_parallel(true)
	page_ctrl.set_meta("_luzor_page_tw", tw)
	tw.tween_property(page_ctrl, "modulate:a", 1.0, 0.26).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tw.tween_property(page_ctrl, "offset_top", BASE_TOP_OFFSET, 0.28).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(page_ctrl) and page_ctrl.has_meta("_luzor_page_tw"):
			page_ctrl.remove_meta("_luzor_page_tw")
	)


static func hide_page(page_ctrl: Control) -> void:
	if page_ctrl == null or not is_instance_valid(page_ctrl):
		return
	_kill_active_tween(page_ctrl)
	page_ctrl.visible = false
	page_ctrl.modulate.a = 1.0
	page_ctrl.offset_top = BASE_TOP_OFFSET
