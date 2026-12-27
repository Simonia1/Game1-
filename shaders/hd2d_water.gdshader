shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.05, 0.14, 0.22, 0.92);
uniform vec4 shallow_color : source_color = vec4(0.11, 0.34, 0.44, 0.90);
uniform vec4 sparkle_color : source_color = vec4(0.75, 0.96, 1.0, 1.0);
uniform vec4 warm_reflect : source_color = vec4(1.0, 0.78, 0.42, 1.0);
uniform float pixel_density = 48.0;
uniform float flow_speed = 0.55;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	// Quantize UV to crisp pixel grid for authentic HD-2D river water
	vec2 puv = floor(UV * pixel_density) / pixel_density;
	float t = TIME * flow_speed;

	float n1 = noise(puv * vec2(14.0, 8.0) + vec2(0.0, -t * 1.4));
	float n2 = noise(puv * vec2(22.0, 12.0) + vec2(t * 0.4, -t * 2.1));
	float wave = (n1 * 0.6 + n2 * 0.4);

	// Shore foam near U edges (left & right river banks)
	float bank = min(UV.x, 1.0 - UV.x);
	float foam = smoothstep(0.10, 0.02, bank + (wave - 0.5) * 0.05);

	vec3 col = mix(deep_color.rgb, shallow_color.rgb, smoothstep(0.28, 0.72, wave));
	// Crisp pixel sparkle glints
	float glint = step(0.84, wave);
	col = mix(col, sparkle_color.rgb, glint * 0.55);
	// Subtle warm lantern shimmer in water
	float warm_glint = step(0.87, noise(puv * vec2(18.0, 14.0) + vec2(-t * 0.6, t * 0.9)));
	col = mix(col, warm_reflect.rgb, warm_glint * 0.35);
	col = mix(col, vec3(0.76, 0.90, 0.94), foam * 0.65);

	ALBEDO = col;
	ROUGHNESS = 0.65;
	METALLIC = 0.0;
	SPECULAR = 0.15;
	EMISSION = col * (0.14 + glint * 0.36 + warm_glint * 0.28);
	ALPHA = 0.94;
}
