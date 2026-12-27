shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Smooth, zero-flicker Octopath HD-2D world-space water shader
// Eliminates UV stretching, blocky quantization & binary step() strobing!
uniform vec4 deep_color : source_color = vec4(0.05, 0.14, 0.21, 0.92);
uniform vec4 shallow_color : source_color = vec4(0.11, 0.29, 0.37, 0.88);
uniform vec4 crest_color : source_color = vec4(0.32, 0.54, 0.60, 1.0);
uniform vec4 sky_tint : source_color = vec4(0.42, 0.56, 0.66, 1.0);
uniform float flow_speed = 0.42;

varying vec3 world_pos;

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

float water_height(vec2 wp, float t) {
	// Smooth, multi-layered world-space ripples (consistent scale on rivers, bays & ponds!)
	float w1 = vnoise(wp * vec2(0.36, 0.52) + vec2(-t * 0.85, t * 0.18));
	float w2 = vnoise(wp * vec2(0.78, 1.05) + vec2(-t * 1.25, -t * 0.32));
	float w3 = sin(wp.x * 0.55 - t * 1.45 + wp.y * 0.35) * 0.5 + 0.5;
	return w1 * 0.52 + w2 * 0.30 + w3 * 0.18;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	float t = TIME * flow_speed;

	float h = water_height(wp, t);
	float hx = water_height(wp + vec2(0.18, 0.0), t);
	float hz = water_height(wp + vec2(0.0, 0.18), t);

	// Soft analytical ripple normal for smooth, non-flickering light sheen
	vec3 wave_n = normalize(vec3((h - hx) * 1.45, 1.0, (h - hz) * 1.45));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(wave_n, 0.0)).xyz, 0.45));

	// Smooth color modulation + soft wave crests (ZERO binary step() flashing!)
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, smoothstep(0.26, 0.74, h));
	float soft_crest = smoothstep(0.68, 0.86, h) * 0.24;
	col = mix(col, crest_color.rgb, soft_crest);

	// Gentle Fresnel sky reflection at grazing camera angles
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	col = mix(col, sky_tint.rgb, fresnel * 0.28);

	// Subtle soft foam near narrow river/canal UV edges only
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float soft_foam = smoothstep(0.045, 0.008, edge + (h - 0.5) * 0.015) * 0.32;
	col = mix(col, vec3(0.76, 0.86, 0.89), soft_foam);

	ALBEDO = col;
	ROUGHNESS = mix(0.32, 0.48, soft_foam);
	METALLIC = 0.0;
	SPECULAR = 0.28;
	EMISSION = col * 0.10;
	ALPHA = 0.92;
}
