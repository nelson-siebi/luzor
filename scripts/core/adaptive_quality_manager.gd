extends Node
## Real-time Adaptive Quality & Network Manager (PC, Web, Android).
## Respects explicit user override ("LOW", "MEDIUM", "HIGH"/"ULTRA") or runs dynamically in "AUTO".

signal quality_profile_applied(tier: String, reason: String)

var last_reason: String = "Initialisation"
var _net_timer: float = 0.0


func _ready() -> void:
	if ContentManager:
		ContentManager.network_tier_changed.connect(_on_network_tier_changed)
	# Smart GPU auto-detection: keep HIGH on dedicated GPUs (RTX/RX), use smooth MEDIUM on Intel HD / integrated / Web
	if GameState.graphics_quality == "AUTO":
		if OS.has_feature("web") or OS.has_feature("android") or GameState.is_integrated_gpu():
			GameState.adaptive_tier = "MEDIUM"
		else:
			GameState.adaptive_tier = "HIGH"


func _process(delta: float) -> void:
	if GameState.graphics_quality != "AUTO":
		return
	_net_timer += delta
	if _net_timer >= 25.0:
		_net_timer = 0.0
		if ContentManager:
			ContentManager.measure_network_speed()


func get_effective_tier() -> String:
	if GameState.graphics_quality == "AUTO":
		return GameState.adaptive_tier
	return GameState.graphics_quality


func apply_to_scene(env: Environment, sun: DirectionalLight3D = null, vp: Viewport = null) -> void:
	GameState.apply_graphics_to_env(env, sun, vp)
	var eff := get_effective_tier()
	var mode_lbl := "Adaptatif (AUTO)" if GameState.graphics_quality == "AUTO" else "Manuel (%s)" % eff
	emit_signal("quality_profile_applied", eff, mode_lbl)


func should_load_hd_assets() -> bool:
	var mode := GameState.graphics_quality
	if mode == "HIGH" or mode == "ULTRA":
		return true
	if mode == "LOW":
		return false
	# In AUTO: desktop always allows HD; Web/Android uses HD only when network is FAST and FPS is healthy
	if not OS.has_feature("web") and not OS.has_feature("android"):
		return true
	return ContentManager != null and ContentManager.network_tier == "FAST" and GameState.adaptive_tier != "LOW"


func _on_network_tier_changed(net_tier: String, _kbps: float) -> void:
	if GameState.graphics_quality != "AUTO":
		return
	last_reason = "Réseau %s" % net_tier
	if OS.has_feature("web") and net_tier == "FAST" and ContentManager:
		var hd_info := ContentManager.get_pack_info("textures_hd")
		if not hd_info.is_empty() and not ContentManager.is_pack_installed("textures_hd", str(hd_info.get("version", ""))):
			ContentManager.download_and_mount_pack("textures_hd")
