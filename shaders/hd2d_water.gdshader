shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// True 3D Undulating Wave + Flowing Directional Current Octopath HD-2D Water Shader
// - Real 3D subdivided vertex wave swells (damped at shore edges -> zero wall gaps!)
// - Smooth directional flowing river/sea currents, caustics & breathing shore foam
// - 100% smoothstep modulation -> ZERO binary step() flickering!
uniform vec4 deep_color : source_color = vec4(0.05, 0.15, 0.23, 0.94);
uniform vec4 shallow_color : source_color = vec4(0.11, 0.34, 0.43, 0.90);
uniform vec4 crest_color : source_color = vec4(0.46, 0.72, 0.78, 1.0);
uniform vec4 sky_tint : source_color = vec4(0.50, 0.66, 0.76, 1.0);
uniform vec2 flow_dir = vec2(-1.0, 0.0);
uniform float flow_speed = 0.85;
uniform float wave_amp = 0.09;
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
	// Flow-stretched silky current ribbons + cross ripples!
	vec2 uv_a = vec2(along * 0.34 - t * 1.35, across * 1.15 + sin(along * 0.45 - t) * 0.25);
	vec2 uv_b = vec2(along * 0.62 - t * 1.95, across * 1.65 - cos(along * 0.38 - t * 0.8) * 0.22);
	float r1 = vnoise(uv_a);
	float r2 = vnoise(uv_b);
	float r3 = sin(along * 1.45 - t * 3.1 + r1 * 3.6) * 0.5 + 0.5;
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
	float hx = ripple_field(wp + vec2(0.16, 0.0), t, fdir);
	float hz = ripple_field(wp + vec2(0.0, 0.16), t, fdir);

	// Dynamic flowing ripple normals so directional sunlight & lanterns shimmer smoothly across waves!
	vec3 wave_n = normalize(vec3((h - hx) * 2.4, 1.0, (h - hz) * 2.4));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(wave_n, 0.0)).xyz, 0.64));

	// Depth & swell color gradient
	float crest_mix = clamp(h * 0.72 + (v_wave * 0.5 + 0.5) * 0.28, 0.0, 1.0);
	vec3 col = mix(deep_color.rgb, shallow_color.rgb, smoothstep(0.22, 0.78, crest_mix));

	// Silky flowing white-aqua current streaks & underwater caustics (ZERO step() flicker!)
	float along = dot(wp, fdir);
	float across = dot(wp, perp);
	float streak_noise = vnoise(vec2(along * 0.26 - t * 1.65, across * 2.2));
	float current_band = smoothstep(0.64, 0.88, streak_noise) * smoothstep(0.45, 0.78, h) * 0.42 * current_strength;
	float wave_crest = smoothstep(0.62, 0.88, crest_mix) * 0.28;
	col = mix(col, crest_color.rgb, clamp(current_band + wave_crest, 0.0, 0.65));

	// Smooth grazing Fresnel sky reflection
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.8);
	col = mix(col, sky_tint.rgb, fresnel * 0.34);

	// Rhythmic breathing shoreline wave foam along riverbanks & sea quays
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float lap = sin(t * 2.3 + along * 0.65) * 0.012;
	float foam_band = smoothstep(0.062 + lap, 0.010, edge + (h - 0.5) * 0.025) * 0.52;
	col = mix(col, vec3(0.84, 0.92, 0.95), foam_band);

	ALBEDO = col;
	ROUGHNESS = mix(0.22, 0.44, foam_band);
	METALLIC = 0.02;
	SPECULAR = 0.38;
	EMISSION = col * (0.11 + current_band * 0.22 + foam_band * 0.08);
	ALPHA = 0.92;
}
