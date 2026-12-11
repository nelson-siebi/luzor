extends RefCounted
class_name LuzorTransitionManager
## Racing Cinematic page transitions (slide + fade without breaking offset_top anchors).

const BASE_TOP_OFFSET := 98.0


static func enter_page(host: Node, page_ctrl: Control, animate: bool = true) -> void:
	if page_ctrl == null or not is_instance_valid(page_ctrl):
		return
	page_ctrl.visible = true
	if not animate:
		page_ctrl.modulate.a = 1.0
		page_ctrl.offset_top = BASE_TOP_OFFSET
		return
	page_ctrl.modulate.a = 0.0
	page_ctrl.offset_top = BASE_TOP_OFFSET + 16.0
	var tw := host.create_tween().set_parallel(true)
	tw.tween_property(page_ctrl, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	tw.tween_property(page_ctrl, "offset_top", BASE_TOP_OFFSET, 0.24).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)


static func hide_page(page_ctrl: Control) -> void:
	if page_ctrl == null or not is_instance_valid(page_ctrl):
		return
	page_ctrl.visible = false
	page_ctrl.modulate.a = 1.0
	page_ctrl.offset_top = BASE_TOP_OFFSET
