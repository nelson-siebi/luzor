extends RefCounted
class_name CinematicButton
## Factory wrapper for Racing Cinematic buttons (skew, micro-scale, Electric focus).


static func primary(text: String, min_size: Vector2 = Vector2(280, 48), font_size: int = 14) -> Button:
	return LuzorTheme.make_primary_cta(text, min_size, font_size)


static func secondary(text: String, min_size: Vector2 = Vector2(200, 42), font_size: int = 12, active: bool = false) -> Button:
	return LuzorTheme.make_glass_button(text, min_size, font_size, active)


static func nav_tab(text: String) -> Button:
	return LuzorTheme.make_nav_tab(text)
