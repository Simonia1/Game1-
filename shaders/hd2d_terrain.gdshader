shader_type spatial;
render_mode diffuse_burley, specular_disabled;

// Seamless matte HD-2D organic ground textures
uniform sampler2D tex_grass : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_dirt : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_cobble : source_color, filter_nearest, repeat_enable;
uniform sampler2D tex_moss : source_color, filter_nearest, repeat_enable;
// World-space RGBA splatmap covering X:[-180..+180], Z:[-160..+160]
// R = irregular rounded cobble roads & plazas
// G = packed dirt shoulders, trails & orchard paths
// B = deep mossy forest floor & cliff understory
// A = wet riverbank pebbles & silt margin
uniform sampler2D terrain_mask : filter_linear, repeat_disable;

uniform vec2 world_min = vec2(-180.0, -160.0);
uniform vec2 world_size = vec2(360.0, 320.0);

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	vec2 mask_uv = clamp((wp - world_min) / world_size, vec2(0.001), vec2(0.999));

	// Organic edge perturbation so roads NEVER look like straight ruler-cut rectangles!
	float edge_n = (value_noise(wp * 0.55) - 0.5) * 0.011 + (value_noise(wp * 1.8) - 0.5) * 0.004;
	vec4 m = texture(terrain_mask, clamp(mask_uv + vec2(edge_n, -edge_n * 0.8), vec2(0.001), vec2(0.999)));

	// Pixel-crisp tiled world-space ground textures
	vec3 c_grass = texture(tex_grass, wp * 0.18).rgb;
	vec3 c_dirt = texture(tex_dirt, wp * 0.22).rgb;
	vec3 c_cobble = texture(tex_cobble, wp * 0.24).rgb;
	vec3 c_moss = texture(tex_moss, wp * 0.16).rgb;

	// Stone/clump height breakup at boundaries so cobble stones peek individually out of dirt & grass!
	float cobble_luma = dot(c_cobble, vec3(0.3, 0.5, 0.2));
	float grass_luma = dot(c_grass, vec3(0.3, 0.5, 0.2));
	float micro = value_noise(wp * 2.6);

	float w_moss = smoothstep(0.18, 0.72, m.b + (micro - 0.5) * 0.22);
	float w_dirt = smoothstep(0.22, 0.68, m.g + (micro - 0.5) * 0.26);
	float w_cobble = smoothstep(0.30, 0.64, m.r + (cobble_luma - 0.48) * 0.42 + (micro - 0.5) * 0.18);
	float w_silt = smoothstep(0.20, 0.72, m.a + (micro - 0.5) * 0.20);

	// Subtle macro valley soil/dapple tint so large open meadows never look flat or repetitive
	float macro = value_noise(wp * 0.045) * 0.14 - 0.07;
	vec3 col = mix(c_grass, c_moss * vec3(0.72, 0.80, 0.68), w_moss);
	col = mix(col, c_dirt, w_dirt * 0.92);
	col = mix(col, c_cobble, w_cobble);
	// Wet riverbank pebbles & dark silt near Greywater River
	vec3 wet_bank = mix(c_dirt * 0.68, vec3(0.30, 0.32, 0.30), 0.38);
	col = mix(col, wet_bank, w_silt * 0.88);
	col *= (1.0 + macro + (grass_luma - 0.5) * 0.06);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = mix(0.95, 0.62, w_silt * 0.6);
	METALLIC = 0.0;
}
