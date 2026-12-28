shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// TRUE OCTOPATH TRAVELER II HD-2D TERRAIN:
// - Crisp 16-bit Pixel-Art NEAREST_MIPMAP_ANISOTROPIC textures at unified 32px/m scale
// - Rich, weathered mid-dark antique palette (NEVER chalky blown-out white!)
// - Real PBR Cobblestone "Specular Fizz" (worn glossy stone tops vs matte dark mortar crevices!)
uniform sampler2D tex_grass : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_dirt : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_cobble : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_moss : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;

uniform sampler2D norm_grass : hint_normal, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_dirt : hint_normal, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_cobble : hint_normal, filter_nearest_mipmap_anisotropic, repeat_enable;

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
	vec2 pwp = floor(wp * 16.0) / 16.0;
	vec2 mask_uv = clamp((pwp - world_min) / world_size, vec2(0.001), vec2(0.999));

	float edge_n = (value_noise(pwp * 0.65) - 0.5) * 0.012 + (value_noise(pwp * 2.2) - 0.5) * 0.004;
	vec4 m = texture(terrain_mask, clamp(mask_uv + vec2(edge_n, -edge_n * 0.8), vec2(0.001), vec2(0.999)));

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

	float cobble_h = dot(c_cobble, vec3(0.30, 0.50, 0.20));
	float dirt_h = dot(c_dirt, vec3(0.35, 0.45, 0.20));
	float pix_dither = hash21(floor(wp * 32.0));

	float w_moss = smoothstep(0.36, 0.58, m.b + (pix_dither - 0.5) * 0.18);
	float w_dirt = smoothstep(0.38, 0.56, m.g + (dirt_h - 0.48) * 0.35 + (pix_dither - 0.5) * 0.14);
	float w_cobble = smoothstep(0.40, 0.54, m.r + (cobble_h - 0.48) * 0.55 + (pix_dither - 0.5) * 0.10);
	float w_silt = smoothstep(0.36, 0.60, m.a + (pix_dither - 0.5) * 0.16);

	// Octopath Traveler II warm weathered antique value calibration (rich earthy tone, ZERO chalky white!)
	float meadow_var = smoothstep(0.28, 0.74, fbm2(wp * 0.055 + vec2(11.0, -4.0)));
	vec3 grass_toned = mix(c_grass * vec3(0.70, 0.76, 0.64), c_grass * vec3(0.84, 0.78, 0.60), meadow_var * 0.55);
	vec3 dirt_toned = c_dirt * vec3(0.76, 0.70, 0.60);
	vec3 cobble_toned = c_cobble * vec3(0.78, 0.72, 0.64);
	// Darken cobblestone mortar crevices deeply for miniature chiaroscuro pop!
	float mortar_dark = smoothstep(0.32, 0.52, cobble_h);
	cobble_toned *= mix(0.62, 1.06, mortar_dark);

	vec3 col = mix(grass_toned, c_moss * vec3(0.56, 0.66, 0.54), w_moss);
	col = mix(col, dirt_toned, w_dirt);
	col = mix(col, cobble_toned, w_cobble);
	vec3 wet_bank = mix(dirt_toned * 0.56, vec3(0.16, 0.20, 0.19), 0.40);
	col = mix(col, wet_bank, w_silt * 0.84);

	float macro = (fbm2(wp * 0.04) - 0.5) * 0.14;
	col *= (1.0 + macro);

	vec3 nrm = mix(n_grass, n_dirt, w_dirt);
	nrm = mix(nrm, n_cobble, w_cobble);

	// Octopath Traveler signature PBR "Specular Fizz" on worn cobblestone stone tops & damp riverbanks!
	float cobble_gloss = w_cobble * mortar_dark;
	float rough = mix(0.94, 0.48, clamp(cobble_gloss * 0.85 + w_silt * 0.75, 0.0, 1.0));
	float spec = mix(0.12, 0.48, clamp(cobble_gloss + w_silt * 0.7, 0.0, 1.0));

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 0.62;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = 0.0;
}
