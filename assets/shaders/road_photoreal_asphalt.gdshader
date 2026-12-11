shader_type spatial;
render_mode specular_schlick_ggx;

// ============================================================================
// LUZOR Photorealistic Multi-Layer Asphalt & Crisp Markings Shader (Godot 4.6)
// Strictly physical dielectric PBR (METALLIC = 0.0 for asphalt, paint & water)
// ============================================================================

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_tex : filter_linear_mipmap_anisotropic, repeat_enable;

// Road world dimensions (UV.x in [0..1] across road width, UV.y in meters along road)
uniform float road_width_m : hint_range(4.0, 40.0) = 14.0;
uniform float tile_size_m : hint_range(1.0, 12.0) = 3.2;

// Asphalt calibration
uniform vec4 asphalt_tint : source_color = vec4(0.46, 0.48, 0.52, 1.0);
uniform float roughness_min : hint_range(0.20, 0.95) = 0.54;
uniform float roughness_max : hint_range(0.30, 1.00) = 0.92;
uniform float normal_strength : hint_range(0.0, 2.0) = 0.85;
uniform float macro_variation : hint_range(0.0, 0.45) = 0.22;
uniform float tire_wear_strength : hint_range(0.0, 1.0) = 0.48;

// Weather / Puddles (strictly dielectric water IOR 1.33 -> specular ~0.55, roughness ~0.03)
uniform float wetness : hint_range(0.0, 1.0) = 0.25;
uniform float puddle_scale : hint_range(0.02, 1.0) = 0.14;

// Crisp road markings (analytical + grain-chipped wear)
uniform bool enable_markings = true;
uniform vec4 marking_white : source_color = vec4(0.84, 0.84, 0.82, 1.0);
uniform vec4 marking_yellow : source_color = vec4(0.88, 0.66, 0.14, 1.0);
uniform bool center_is_yellow = false;
uniform float dash_length_m : hint_range(1.0, 10.0) = 3.2;
uniform float dash_gap_m : hint_range(1.0, 12.0) = 4.8;
uniform float line_width_m : hint_range(0.06, 0.40) = 0.16;
uniform float paint_wear : hint_range(0.0, 0.7) = 0.24;
uniform float crosswalk_z_m = 16.0;
uniform bool enable_crosswalk = true;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 3; i++) {
		v += vnoise(p) * amp;
		p = p * 2.07 + vec2(17.3, 9.1);
		amp *= 0.5;
	}
	return v;
}

float band_mask(float coord, float center, float half_w) {
	float fw = max(fwidth(coord) * 1.25, 0.008);
	return 1.0 - smoothstep(half_w - fw, half_w + fw, abs(coord - center));
}

void fragment() {
	// Metric coordinates: x_m in [-road_width_m/2 .. +road_width_m/2], z_m along road
	float x_m = (UV.x - 0.5) * road_width_m;
	float z_m = UV.y;
	vec2 world_uv = vec2(x_m, z_m);

	// Dual-scale texture sampling to kill tiling repetition
	vec2 uv_fine = world_uv / tile_size_m;
	vec2 uv_macro = world_uv / (tile_size_m * 4.3) + vec2(0.37, 0.71);

	vec3 alb_fine = texture(albedo_tex, uv_fine).rgb;
	vec3 alb_macro = texture(albedo_tex, uv_macro).rgb;
	float rough_fine = texture(roughness_tex, uv_fine).r;
	float rough_macro = texture(roughness_tex, uv_macro).r;

	vec3 nor_fine = texture(normal_tex, uv_fine).rgb;
	vec3 nor_macro = texture(normal_tex, uv_macro).rgb;

	// Low-frequency asphalt patch / tar repair variation
	float macro_n = fbm(world_uv * 0.085);
	float micro_n = vnoise(world_uv * 2.6);
	vec3 alb = mix(alb_fine, alb_macro, 0.28) * asphalt_tint.rgb;
	alb *= mix(1.0 - macro_variation, 1.0 + macro_variation * 0.6, macro_n);

	// Subtle roadside dust/sand accumulation near curbs (very realistic for Douala streets)
	float edge_dist = abs(UV.x - 0.5) * 2.0; // 0 center -> 1 curb
	float curb_dust = smoothstep(0.76, 0.99, edge_dist) * (0.45 + 0.55 * macro_n);
	vec3 dust_col = vec3(0.34, 0.29, 0.23);
	alb = mix(alb, dust_col, curb_dust * 0.48);

	// Tire wear bands along the two main lanes (left lane -0.25, right lane +0.25)
	float lane_l_1 = exp(-pow((x_m + road_width_m * 0.25 - 0.85) / 0.55, 2.0));
	float lane_l_2 = exp(-pow((x_m + road_width_m * 0.25 + 0.85) / 0.55, 2.0));
	float lane_r_1 = exp(-pow((x_m - road_width_m * 0.25 - 0.85) / 0.55, 2.0));
	float lane_r_2 = exp(-pow((x_m - road_width_m * 0.25 + 0.85) / 0.55, 2.0));
	float tire_wear = clamp((lane_l_1 + lane_l_2 + lane_r_1 + lane_r_2) * tire_wear_strength, 0.0, 1.0);
	alb *= mix(1.0, 0.82, tire_wear);

	// Physical roughness base
	float rough = mix(roughness_min, roughness_max, clamp(mix(rough_fine, rough_macro, 0.25), 0.0, 1.0));
	rough = mix(rough, rough * 0.76, tire_wear);
	rough = mix(rough, 0.94, curb_dust * 0.55);

	// Analytical anti-aliased road markings with realistic asphalt-grain chipping
	float paint_mask = 0.0;
	vec3 paint_col = marking_white.rgb;
	if (enable_markings) {
		float half_lw = line_width_m * 0.5;
		// Solid edge lines (0.55m inside each curb)
		float edge_offset = road_width_m * 0.5 - 0.55;
		float left_edge = band_mask(x_m, -edge_offset, half_lw);
		float right_edge = band_mask(x_m, edge_offset, half_lw);

		// Dashed center divider
		float cycle = dash_length_m + dash_gap_m;
		float z_mod = mod(z_m, cycle);
		float dash_fw = max(fwidth(z_m) * 1.2, 0.02);
		float dash_on = smoothstep(0.0, dash_fw, z_mod) * (1.0 - smoothstep(dash_length_m - dash_fw, dash_length_m + dash_fw, z_mod));
		float center_line = band_mask(x_m, 0.0, half_lw * 1.1) * dash_on;

		// Crosswalk zebra stripes at crosswalk_z_m
		float crosswalk = 0.0;
		if (enable_crosswalk) {
			float cw_z = band_mask(z_m, crosswalk_z_m, 1.65);
			float stripe_cycle = 1.0;
			float stripe_x = mod(x_m + road_width_m * 0.5, stripe_cycle);
			float x_fw = max(fwidth(x_m) * 1.2, 0.015);
			float stripe_on = smoothstep(0.18 - x_fw, 0.18 + x_fw, stripe_x) * (1.0 - smoothstep(0.68 - x_fw, 0.68 + x_fw, stripe_x));
			float inside_edges = step(abs(x_m), edge_offset - 0.35);
			crosswalk = cw_z * stripe_on * inside_edges;
			// Stop bar before crosswalk
			float stop_bar = band_mask(z_m, crosswalk_z_m - 2.6, 0.22) * step(0.15, x_m) * step(x_m, edge_offset - 0.2);
			crosswalk = max(crosswalk, stop_bar);
		}

		float white_m = max(max(left_edge, right_edge), crosswalk);
		float center_m = center_line;

		// Asphalt aggregate pokes through worn paint naturally
		float grain_chip = smoothstep(0.28, 0.74, rough_fine * 0.65 + micro_n * 0.35);
		float wear_factor = 1.0 - paint_wear * (0.45 + 0.55 * tire_wear) * grain_chip;

		if (center_is_yellow && center_m > white_m) {
			paint_col = marking_yellow.rgb;
		}
		paint_mask = clamp(max(white_m, center_m) * wear_factor, 0.0, 0.94);
		alb = mix(alb, paint_col, paint_mask);
		rough = mix(rough, 0.68, paint_mask * 0.75);
	}

	// Physical dampness & puddles (accumulates in low spots & tire tracks, strictly dielectric)
	float puddle_noise = fbm(world_uv * puddle_scale + vec2(3.1, 7.4));
	float damp = clamp(wetness * 1.15, 0.0, 1.0);
	float puddle = smoothstep(0.62 - wetness * 0.30, 0.78 - wetness * 0.22, puddle_noise + tire_wear * 0.12) * smoothstep(0.05, 0.25, wetness);

	// Wet porous asphalt darkens strongly because water fills micro-cavities
	alb *= mix(1.0, 0.62, damp * 0.55);
	alb *= mix(1.0, 0.55, puddle);

	rough = mix(rough, rough * 0.52, damp * 0.6);
	rough = mix(rough, 0.035, puddle);

	// Blend normal maps and flatten inside standing water puddles
	vec3 blended_nor = normalize(mix(nor_fine, nor_macro, 0.25));
	ALBEDO = alb;
	METALLIC = 0.0; // Strictly dielectric!
	ROUGHNESS = clamp(rough, 0.03, 0.96);
	SPECULAR = mix(0.46, 0.62, max(damp * 0.4, puddle));
	NORMAL_MAP = blended_nor;
	NORMAL_MAP_DEPTH = mix(normal_strength * mix(1.0, 0.65, paint_mask), 0.02, puddle);
}
