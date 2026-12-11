extends RefCounted
class_name ShowroomCameraController
## Diegetic multi-angle 3D showroom camera + handheld breathing sway + drag orbit.

var cam_yaw: float = 0.52
var cam_dist: float = 6.2
var cam_height: float = 1.62
var is_dragging: bool = false


func step(delta: float, mode_key: String, cam_pivot: Node3D, camera: Camera3D) -> void:
	if cam_pivot == null or camera == null:
		return
	if not is_dragging:
		var rot_spd := 0.22 if mode_key == "HOME" else (0.15 if mode_key == "GARAGE" else 0.10)
		cam_yaw += delta * rot_spd

	var target_dist := 6.2
	var target_h := 1.62
	var look_x := 1.05
	var look_y := 0.68
	match mode_key:
		"HOME":
			target_dist = 6.0; target_h = 1.52; look_x = 1.25; look_y = 0.66
		"GARAGE":
			target_dist = 5.1; target_h = 1.42; look_x = 0.55; look_y = 0.62
		"CAREER", "CIRCUITS":
			target_dist = 6.9; target_h = 2.45; look_x = -0.35; look_y = 0.55
		"MULTI":
			target_dist = 5.8; target_h = 1.30; look_x = -0.25; look_y = 0.72
		_:
			target_dist = 7.4; target_h = 2.05; look_x = 0.0; look_y = 0.70

	cam_dist = lerpf(cam_dist, target_dist, minf(1.0, delta * 3.8))
	cam_height = lerpf(cam_height, target_h, minf(1.0, delta * 3.8))
	var t_sec := Time.get_ticks_msec() * 0.001
	var sway_x := sin(t_sec * 0.65) * 0.055
	var sway_y := cos(t_sec * 0.48) * 0.035
	cam_pivot.rotation.y = cam_yaw
	camera.position = Vector3(sway_x, cam_height + sway_y, cam_dist)
	camera.look_at(Vector3(look_x, look_y, 0.0), Vector3.UP)
