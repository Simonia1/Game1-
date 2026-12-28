shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Authentic Octopath Traveler II Deep Ink-Teal Reflective Water with Golden Specular Sparkles!
// - Deep Prussian blue-green water base matching Canalbrine's dramatic contrast
// - Real 3D subdivided vertex wave swells (damped cleanly at shore edges)
// - Crisp pinpoint golden sunlight sparkles hugging embankments & wave crests (zero harsh strobing!)
uniform vec4 deep_color : source_color = vec4(0.014, 0.055, 0.082, 0.96);
uniform vec4 shallow_color : source_color = vec4(0.038, 0.135, 0.175, 0.94);
uniform vec4 crest_color : source_color = vec4(0.24, 0.44, 0.48, 1.0);
uniform vec4 sky_tint : source_color = vec4(0.26, 0.38, 0.46, 1.0);
uniform vec4 sparkle_color : source_color = vec4(1.0, 0.86, 0.52, 1.0);
uniform vec2 flow_dir = vec2(-1.0, 0.0);
uniform float flow_speed = 0.85;
uniform float wave_amp = 0.085;
uniform float current_strength = 1.0;

varying vec3 world_pos;
varying float v_wave;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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

float physical_swell(vec2 wp, float t, vec2 fdir) {
	vec2 perp = vec2(-fdir.y, fdir.x);
	float along = dot(wp, fdir);
	float across = dot(wp, perp);
	float s1 = sin(along * 0.65 - t * 2.1 + across * 0.28);
	float s2 = sin(along * 1.15 - t * 2.8 - across * 0.55) * 0.55;
	float s3 = cos(across * 0.85 + t * 1.6 + along * 0.32) * 0.35;
	return (s1 + s2 + s3) / 1.9;
}

float ripple_field(vec2 wp, float t, vec2 fdir) {
	vec2 perp = vec2(-fdir.y, fdir.x);
	float along = dot(wp, fdir);
	float across = dot(wp, perp);
	vec2 uv_a = vec2(along * 0.36 - t * 1.30, across * 1.25 + sin(along * 0.45 - t) * 0.25);
	vec2 uv_b = vec2(along * 0.68 - t * 1.85, across * 1.75 - cos(along * 0.38 - t * 0.8) * 0.22);
	float r1 = vnoise(uv_a);
	float r2 = vnoise(uv_b);
	float r3 = sin(along * 1.55 - t * 2.9 + r1 * 3.6) * 0.5 + 0.5;
	return r1 * 0.46 + r2 * 0.32 + r3 * 0.22;
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 fdir = normalize(flow_dir);
	float t = TIME * flow_speed;
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float damp = smoothstep(0.0, 0.08, edge);
	float swell = physical_swell(wp.xz, t, fdir);
	VERTEX.y += swell * wave_amp * damp;
	v_wave = swell;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	vec2 fdir = normalize(flow_dir);
	vec2 perp = vec2(-fdir.y, fdir.x);
	float t = TIME * flow_speed;

	float h = ripple_field(wp, t, fdir);
	float hx = ripple_field(wp + vec2(0.14, 0.0), t, fdir);
	float hz = ripple_field(wp + vec2(0.0, 0.14), t, fdir);

	vec3 wave_n = normalize(vec3((h - hx) * 2.8, 1.0, (h - hz) * 2.8));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(wave_n, 0.0)).xyz, 0.72));

	float crest_mix = clamp(h * 0.72 + (v_wave * 0.5 + 0.5) * 0.28, 0.0, 1.0);
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, smoothstep(0.24, 0.80, crest_mix));

	float along = dot(wp, fdir);
	float across = dot(wp, perp);
	float streak_noise = vnoise(vec2(along * 0.28 - t * 1.55, across * 2.3));
	float current_band = smoothstep(0.68, 0.90, streak_noise) * smoothstep(0.48, 0.80, h) * 0.36 * current_strength;
	float wave_crest = smoothstep(0.68, 0.92, crest_mix) * 0.22;
	col = mix(col, crest_color.rgb, clamp(current_band + wave_crest, 0.0, 0.52));

	// Grazing dark-sky reflection
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.6);
	col = mix(col, sky_tint.rgb, fresnel * 0.36);

	// Iconic Octopath II Golden Shoreline & Wave-Crest Specular Sparkles (Canalbrine style!)
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float lap = sin(t * 2.2 + along * 0.70) * 0.010;
	float foam_band = smoothstep(0.055 + lap, 0.008, edge + (h - 0.5) * 0.022) * 0.38;
	float edge_glint_noise = vnoise(vec2(along * 3.8 - t * 1.4, across * 5.2 + t * 0.6));
	float edge_sparkle = smoothstep(0.76, 0.92, edge_glint_noise) * smoothstep(0.11, 0.015, edge);
	float mid_sparkle = smoothstep(0.84, 0.96, vnoise(vec2(along * 4.5 - t * 1.8, across * 4.5))) * smoothstep(0.62, 0.84, h) * 0.65;
	float total_sparkle = clamp(edge_sparkle * 1.35 + mid_sparkle, 0.0, 1.4);
	col = mix(col, vec3(0.56, 0.68, 0.70), foam_band);

	ALBEDO = col;
	ROUGHNESS = mix(0.14, 0.36, foam_band);
	METALLIC = 0.08;
	SPECULAR = 0.62;
	EMISSION = col * (0.06 + current_band * 0.14) + sparkle_color.rgb * total_sparkle * 1.25;
	ALPHA = 0.95;
}
