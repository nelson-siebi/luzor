extends RefCounted
class_name LuzorFocusManager
## Centralized Gamepad & Keyboard Focus Manager for LUZOR menus (zero soft-lock).


static func focus_first_in(container: Control) -> bool:
	if container == null or not is_instance_valid(container):
		return false
	var target := _find_first_focusable(container)
	if target != null:
		target.grab_focus()
		return true
	return false


static func recover_if_lost(vp: Viewport, active_page: Control, event: InputEvent) -> bool:
	if vp == null or active_page == null or vp.gui_get_focus_owner() != null:
		return false
	var nav_pressed: bool = (
		event is InputEventJoypadButton
		and event.pressed
		and (event as InputEventJoypadButton).button_index in [
			JOY_BUTTON_DPAD_UP,
			JOY_BUTTON_DPAD_DOWN,
			JOY_BUTTON_DPAD_LEFT,
			JOY_BUTTON_DPAD_RIGHT,
			JOY_BUTTON_A,
		]
	) or (
		event is InputEventKey
		and event.pressed
		and (event as InputEventKey).keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_TAB]
	)
	if nav_pressed:
		return focus_first_in(active_page)
	return false


static func _find_first_focusable(node: Node) -> Control:
	if node is Control:
		var c := node as Control
		if not c.visible:
			return null
		if c.focus_mode == Control.FOCUS_ALL and (c is Button or c is HSlider or c is LineEdit):
			if not (c is BaseButton and (c as BaseButton).disabled):
				return c
	for ch in node.get_children():
		var found := _find_first_focusable(ch)
		if found != null:
			return found
	return null
