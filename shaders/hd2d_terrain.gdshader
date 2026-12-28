shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// TRUE OCTOPATH TRAVELER HD-2D: Crisp 16-bit Pixel-Art Terrain with NEAREST_MIPMAP_ANISOTROPIC!
// Matches 32 pixels/meter character sprite density up close while keeping far horizons flicker-free!
uniform sampler2D tex_grass : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_dirt : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_cobble : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_moss : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;

uniform sampler2D norm_grass : hint_normal, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_dirt : hint_normal, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_cobble : hint_normal, filter_nearest_mipmap_anisotropic, repeat_enable;

// World-space RGBA splatmap covering X:[-180..+180], Z:[-160..+160]
// R = medieval cobblestone / flagstone roads & plazas
// G = packed dirt / coastal sand / limestone dust trails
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

float fbm2(vec2 p) {
	float v = 0.0;
	v += 0.55 * value_noise(p);
	v += 0.30 * value_noise(p * 2.13 + vec2(17.3, 9.1));
	v += 0.15 * value_noise(p * 4.41 + vec2(-11.4, 23.7));
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	// Quantize transition edge lookup onto a crisp 16-bit pixel grid (32 px/m -> ZERO blurry airbrush mush!)
	vec2 pwp = floor(wp * 16.0) / 16.0;
	vec2 mask_uv = clamp((pwp - world_min) / world_size, vec2(0.001), vec2(0.999));

	float edge_n = (value_noise(pwp * 0.65) - 0.5) * 0.012 + (value_noise(pwp * 2.2) - 0.5) * 0.004;
	vec4 m = texture(terrain_mask, clamp(mask_uv + vec2(edge_n, -edge_n * 0.8), vec2(0.001), vec2(0.999)));

	// Exact 32 px/m HD-2D texel density (128x128 pixel tile = 4.0m world patch -> UV = wp * 0.25!)
	vec2 uv_grass = wp * 0.25;
	vec2 uv_dirt = wp * 0.25;
	vec2 uv_cobble = wp * 0.28;
	vec2 uv_moss = wp * 0.25 + vec2(0.37, 0.19);

	vec3 c_grass = texture(tex_grass, uv_grass).rgb;
	vec3 c_dirt = texture(tex_dirt, uv_dirt).rgb;
	vec3 c_cobble = texture(tex_cobble, uv_cobble).rgb;
	vec3 c_moss = texture(tex_moss, uv_moss).rgb;

	vec3 n_grass = texture(norm_grass, uv_grass).rgb;
	vec3 n_dirt = texture(norm_dirt, uv_dirt).rgb;
	vec3 n_cobble = texture(norm_cobble, uv_cobble).rgb;

	// Crisp pixel-height-driven transitions (individual pixel stones & grass tufts poke cleanly across borders!)
	float cobble_h = dot(c_cobble, vec3(0.30, 0.50, 0.20));
	float dirt_h = dot(c_dirt, vec3(0.35, 0.45, 0.20));
	float pix_dither = hash21(floor(wp * 32.0));

	// Tight high-contrast height-masked step transitions — NO airbrush smear!
	float w_moss = smoothstep(0.36, 0.58, m.b + (pix_dither - 0.5) * 0.18);
	float w_dirt = smoothstep(0.38, 0.56, m.g + (dirt_h - 0.48) * 0.35 + (pix_dither - 0.5) * 0.14);
	float w_cobble = smoothstep(0.40, 0.54, m.r + (cobble_h - 0.48) * 0.55 + (pix_dither - 0.5) * 0.10);
	float w_silt = smoothstep(0.36, 0.60, m.a + (pix_dither - 0.5) * 0.16);

	// Subtle macro-world painterly lighting/biome variation (breaks up any large-meadow uniformity cleanly!)
	float meadow_var = smoothstep(0.28, 0.74, fbm2(wp * 0.055 + vec2(11.0, -4.0)));
	vec3 grass_toned = mix(c_grass * vec3(0.92, 0.98, 0.90), c_grass * vec3(1.08, 1.02, 0.86), meadow_var * 0.55);

	vec3 col = mix(grass_toned, c_moss * vec3(0.76, 0.85, 0.74), w_moss);
	col = mix(col, c_dirt, w_dirt);
	col = mix(col, c_cobble, w_cobble);
	vec3 wet_bank = mix(c_dirt * 0.64, vec3(0.24, 0.28, 0.27), 0.36);
	col = mix(col, wet_bank, w_silt * 0.80);

	float macro = (fbm2(wp * 0.04) - 0.5) * 0.10;
	col *= (1.0 + macro);

	vec3 nrm = mix(n_grass, n_dirt, w_dirt);
	nrm = mix(nrm, n_cobble, w_cobble);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 0.45;
	ROUGHNESS = mix(0.92, 0.56, w_silt * 0.6);
	SPECULAR = 0.10;
	METALLIC = 0.0;
}
