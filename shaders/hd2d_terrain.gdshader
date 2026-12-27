shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Smooth mipmapped anisotropic HD-2D stylized ground textures + soft 3D normal maps!
uniform sampler2D tex_grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_dirt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_cobble : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D norm_grass : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_dirt : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_cobble : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

// World-space RGBA splatmap covering X:[-180..+180], Z:[-160..+160]
// R = irregular rounded cobble / flagstone roads & plazas
// G = packed dirt / coastal sand / limestone dust trails
// B = deep mossy forest floor & cliff understory
// A = wet riverbank pebbles & silt margin (0 everywhere inland!)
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

float fbm2(vec2 p) {
	float v = 0.0;
	v += 0.55 * value_noise(p);
	v += 0.30 * value_noise(p * 2.13 + vec2(17.3, 9.1));
	v += 0.15 * value_noise(p * 4.41 + vec2(-11.4, 23.7));
	return v;
}

vec2 rot37(vec2 p) {
	return vec2(p.x * 0.7986 - p.y * 0.6018, p.x * 0.6018 + p.y * 0.7986);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	vec2 mask_uv = clamp((wp - world_min) / world_size, vec2(0.001), vec2(0.999));

	float edge_n = (value_noise(wp * 0.55) - 0.5) * 0.011 + (value_noise(wp * 1.8) - 0.5) * 0.004;
	vec4 m = texture(terrain_mask, clamp(mask_uv + vec2(edge_n, -edge_n * 0.8), vec2(0.001), vec2(0.999)));

	// Dual-scale rotated stochastic anti-tiling eliminates ALL repeating grid artifacts on wide meadows!
	float tile_blend = smoothstep(0.25, 0.75, fbm2(wp * 0.11));
	vec2 uv_grass_a = wp * 0.16;
	vec2 uv_grass_b = rot37(wp) * 0.095 + vec2(3.17, 7.41);
	vec3 c_grass = mix(texture(tex_grass, uv_grass_a).rgb, texture(tex_grass, uv_grass_b).rgb, tile_blend * 0.55);

	vec2 uv_dirt_a = wp * 0.20;
	vec2 uv_dirt_b = rot37(wp) * 0.11 + vec2(5.2, 2.9);
	vec3 c_dirt = mix(texture(tex_dirt, uv_dirt_a).rgb, texture(tex_dirt, uv_dirt_b).rgb, tile_blend * 0.5);

	vec2 uv_cobble = wp * 0.27;
	vec3 c_cobble = texture(tex_cobble, uv_cobble).rgb;
	vec3 c_moss = mix(texture(tex_moss, wp * 0.15).rgb, texture(tex_moss, rot37(wp) * 0.085).rgb, tile_blend * 0.5);

	vec3 n_grass = mix(texture(norm_grass, uv_grass_a).rgb, texture(norm_grass, uv_grass_b).rgb, tile_blend * 0.5);
	vec3 n_dirt = texture(norm_dirt, uv_dirt_a).rgb;
	vec3 n_cobble = texture(norm_cobble, uv_cobble).rgb;

	// Painterly Octopath macro-meadow color variation (sun-dappled dry sage, lush clover & rich moss pockets!)
	float meadow_warm = smoothstep(0.32, 0.72, fbm2(wp * 0.055 + vec2(11.0, -4.0)));
	float meadow_lush = smoothstep(0.35, 0.75, fbm2(wp * 0.085 + vec2(-19.0, 14.0)));
	vec3 grass_toned = mix(c_grass * vec3(0.92, 0.98, 0.90), c_grass * vec3(1.12, 1.05, 0.84), meadow_warm * 0.65);
	grass_toned = mix(grass_toned, grass_toned * vec3(0.84, 0.92, 0.80), meadow_lush * 0.42);
	// Soft natural earthy transition fringe where grass meets cobblestone roads!
	float road_fringe = smoothstep(0.06, 0.34, m.r) * (1.0 - smoothstep(0.34, 0.56, m.r));
	grass_toned = mix(grass_toned, c_dirt * vec3(0.88, 0.86, 0.80), road_fringe * 0.55);

	float cobble_luma = dot(c_cobble, vec3(0.3, 0.5, 0.2));
	float micro = value_noise(wp * 2.4);

	float w_moss = smoothstep(0.18, 0.72, m.b + (micro - 0.5) * 0.22);
	float w_dirt = smoothstep(0.22, 0.68, m.g + (micro - 0.5) * 0.26);
	float w_cobble = smoothstep(0.30, 0.64, m.r + (cobble_luma - 0.48) * 0.40 + (micro - 0.5) * 0.18);
	float w_silt = smoothstep(0.24, 0.76, m.a + (micro - 0.5) * 0.18);

	float macro = (fbm2(wp * 0.045) - 0.5) * 0.14;
	vec3 col = mix(grass_toned, c_moss * vec3(0.76, 0.84, 0.72), w_moss);
	col = mix(col, c_dirt, w_dirt * 0.94);
	col = mix(col, c_cobble, w_cobble);
	vec3 wet_bank = mix(c_dirt * 0.64, vec3(0.24, 0.28, 0.27), 0.36);
	col = mix(col, wet_bank, w_silt * 0.82);
	col *= (1.0 + macro);

	vec3 nrm = mix(n_grass, n_dirt, w_dirt * 0.9);
	nrm = mix(nrm, n_cobble, w_cobble);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 0.34;
	ROUGHNESS = mix(0.92, 0.56, w_silt * 0.6);
	SPECULAR = 0.10;
	METALLIC = 0.0;
}
