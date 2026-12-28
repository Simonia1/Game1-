shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Stylized Octopath HD-2D Wind-Swaying Foliage Shader (World Position Offset!)
// Keeps tree trunks/roots anchored while canopy leaves gently breathe & sway out-of-sync in the breeze.
uniform sampler2D albedo_tex : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;
uniform vec4 tint_color : source_color = vec4(0.94, 0.96, 0.88, 1.0);
uniform float wind_speed = 1.65;
uniform float wind_strength = 0.14;
uniform float alpha_scissor = 0.45;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Height weight ensures roots/bases stay planted while upper canopy & bush tops sway!
	float h_weight = clamp(VERTEX.y * 0.38, 0.0, 1.0);
	float phase = wp.x * 0.35 + wp.z * 0.28;
	float gust = sin(TIME * wind_speed + phase) * 0.7 + sin(TIME * (wind_speed * 2.1) + phase * 1.9) * 0.3;
	VERTEX.x += gust * wind_strength * h_weight;
	VERTEX.z += cos(TIME * (wind_speed * 0.85) + phase * 1.3) * (wind_strength * 0.55) * h_weight;
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	if (c.a < alpha_scissor) {
		discard;
	}
	ALBEDO = c.rgb * tint_color.rgb;
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
	SPECULAR = 0.10;
}
