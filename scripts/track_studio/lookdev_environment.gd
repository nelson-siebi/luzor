extends RefCounted
class_name LookdevEnvironment

## LUZOR PBR Lighting & Atmosphere Calibrator (Godot 4.6.1 Forward+ / Mobile / Web)
## Single source of truth for physically calibrated HDRI, Sun, AgX Tonemapping,
## SSAO, SSR, Fog (Aerial Perspective), and adaptive hardware tiers.

const HDRI_DOUALA_DAY := "res://assets/hdri/douala_harbor_2k.hdr"
const HDRI_GOLDEN_HOUR := "res://assets/hdri/savane_sunset_2k.hdr"
const HDRI_NIGHT_WET := "res://assets/hdri/tokyo_night_2k.hdr"

const PRESETS := {
	"DOUALA_DAY": {
		"label": "Douala — Midi Tropical",
		"hdri": HDRI_DOUALA_DAY,
		"bg_energy": 1.05,
		"ambient_energy": 0.62,
		"sky_contribution": 0.88,
		"sun_rot_deg": Vector3(-50.0, -36.0, 0.0),
		"sun_color": Color(1.0, 0.95, 0.87),
		"sun_energy": 2.75,
		"sun_angular_deg": 0.65,
		"exposure": 1.0,
		"white_point": 6.5,
		"fog_enabled": true,
		"fog_color": Color(0.68, 0.76, 0.84),
		"fog_density": 0.0022,
		"fog_aerial": 0.72,
		"fog_sky_affect": 0.22,
		"wetness": 0.18,
		"night_lights": 0.0,
		"glow_intensity": 0.28,
		"glow_bloom": 0.06,
		"glow_threshold": 1.15,
	},
	"GOLDEN_HOUR": {
		"label": "Douala — Fin d'après-midi (Golden Hour)",
		"hdri": HDRI_GOLDEN_HOUR,
		"bg_energy": 0.92,
		"ambient_energy": 0.58,
		"sky_contribution": 0.88,
		"sun_rot_deg": Vector3(-16.0, -56.0, 0.0),
		"sun_color": Color(1.0, 0.70, 0.42),
		"sun_energy": 3.05,
		"sun_angular_deg": 1.1,
		"exposure": 1.02,
		"white_point": 7.0,
		"fog_enabled": true,
		"fog_color": Color(0.84, 0.60, 0.42),
		"fog_density": 0.0032,
		"fog_aerial": 0.78,
		"fog_sky_affect": 0.30,
		"wetness": 0.28,
		"night_lights": 0.45,
		"glow_intensity": 0.38,
		"glow_bloom": 0.10,
		"glow_threshold": 1.05,
	},
	"NIGHT_WET": {
		"label": "Douala — Nuit Pluvieuse (Wet Asphalt)",
		"hdri": "",
		"bg_energy": 0.68,
		"ambient_energy": 0.62,
		"sky_contribution": 0.82,
		"sun_rot_deg": Vector3(-38.0, 145.0, 0.0),
		"sun_color": Color(0.62, 0.74, 0.96),
		"sun_energy": 0.78,
		"sun_angular_deg": 1.8,
		"exposure": 1.18,
		"white_point": 5.8,
		"fog_enabled": true,
		"fog_color": Color(0.075, 0.085, 0.125),
		"fog_density": 0.0046,
		"fog_aerial": 0.52,
		"fog_sky_affect": 0.34,
		"wetness": 0.84,
		"night_lights": 1.0,
		"glow_intensity": 0.56,
		"glow_bloom": 0.14,
		"glow_threshold": 0.95,
	}
}


static func apply_preset(
	preset_name: String,
	world_env: WorldEnvironment,
	sun: DirectionalLight3D,
	quality_tier: String = "HIGH"
) -> Dictionary:
	var cfg: Dictionary = PRESETS.get(preset_name, PRESETS["DOUALA_DAY"])
	var env := world_env.environment
	if env == null:
		env = Environment.new()
		world_env.environment = env

	# 1. Sky & HDRI IBL
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var hdri_path: String = str(cfg.get("hdri", ""))
	if hdri_path != "" and ResourceLoader.exists(hdri_path):
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = load(hdri_path) as Texture2D
		pano.energy_multiplier = 1.0
		sky.sky_material = pano
	else:
		# Authentic Douala humid night sky: deep indigo zenith + warm amber-blue city glow on horizon
		var proc := ProceduralSkyMaterial.new()
		proc.sky_top_color = Color(0.035, 0.055, 0.115)
		proc.sky_horizon_color = Color(0.16, 0.135, 0.155)
		proc.sky_curve = 0.22
		proc.ground_bottom_color = Color(0.025, 0.03, 0.045)
		proc.ground_horizon_color = Color(0.11, 0.095, 0.115)
		proc.ground_curve = 0.15
		sky.sky_material = proc
	sky.radiance_size = Sky.RADIANCE_SIZE_512 if quality_tier in ["HIGH", "ULTRA"] else Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.background_energy_multiplier = float(cfg["bg_energy"])

	# 2. Ambient IBL (calibrated from Sky, never flat grey; slightly lifted on LOW/Web/Mobile for clarity)
	var is_light_hw := OS.has_feature("web") or OS.has_feature("android") or quality_tier in ["LOW", "MEDIUM"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = float(cfg["sky_contribution"])
	env.ambient_light_energy = float(cfg["ambient_energy"]) * (1.14 if is_light_hw else 1.0)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# 3. Tonemapping: AgX (industry standard for automotive highlights without hue shift)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = float(cfg["exposure"]) * (1.05 if is_light_hw and preset_name == "NIGHT_WET" else 1.0)
	env.tonemap_white = float(cfg["white_point"])

	# 4. Aerial Perspective Fog (gives real-world scale & depth to streets/landscapes)
	env.fog_enabled = bool(cfg["fog_enabled"])
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = cfg["fog_color"] as Color
	env.fog_density = float(cfg["fog_density"])
	env.fog_aerial_perspective = float(cfg["fog_aerial"])
	env.fog_sky_affect = float(cfg["fog_sky_affect"])

	# 5. Controlled Filmic Glow (only hot speculars & headlights/signs bloom)
	env.glow_enabled = quality_tier != "LOW"
	env.glow_normalized = true
	env.glow_intensity = float(cfg["glow_intensity"]) * (0.75 if is_light_hw else 1.0)
	env.glow_bloom = float(cfg["glow_bloom"])
	env.glow_hdr_threshold = float(cfg["glow_threshold"])
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	# 6. Forward+ Contact Realism (SSAO + SSR + Subtle Color Grading)
	var is_desktop_high := (not OS.has_feature("web") and not OS.has_feature("android")) and quality_tier in ["HIGH", "ULTRA"]
	env.ssao_enabled = is_desktop_high
	if env.ssao_enabled:
		env.ssao_radius = 1.35
		env.ssao_intensity = 1.65
		env.ssao_power = 1.45
		env.ssao_detail = 0.65
		env.ssao_horizon = 0.08
	env.ssr_enabled = is_desktop_high and quality_tier == "ULTRA"
	if env.ssr_enabled:
		env.ssr_max_steps = 48
		env.ssr_fade_in = 0.15
		env.ssr_fade_out = 1.8
		env.ssr_depth_tolerance = 0.25

	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.05

	# 7. Sun DirectionalLight3D with 4-cascade crisp shadows
	if sun != null:
		sun.rotation_degrees = cfg["sun_rot_deg"] as Vector3
		sun.light_color = cfg["sun_color"] as Color
		sun.light_energy = float(cfg["sun_energy"])
		sun.light_angular_distance = float(cfg["sun_angular_deg"])
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if quality_tier in ["HIGH", "ULTRA"] else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = 140.0
		sun.directional_shadow_blend_splits = true
		sun.shadow_bias = 0.03
		sun.shadow_normal_bias = 1.4
		sun.shadow_blur = 1.2

	return cfg
