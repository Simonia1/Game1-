shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Feathered soft-edge volumetric God-Ray sunbeam shader (ZERO hard cylinder borders!)
uniform vec4 ray_color : source_color = vec4(1.0, 0.90, 0.66, 1.0);
uniform float intensity : hint_range(0.0, 0.5) = 0.11;

void fragment() {
	// Soft Fresnel edge feathering -> completely hides cylinder silhouette!
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge_fade = pow(clamp(ndv, 0.0, 1.0), 2.4);
	// Smooth top & bottom fade so beam dissolves seamlessly into sky and cobblestones!
	float v_fade = smoothstep(0.0, 0.28, UV.y) * smoothstep(1.0, 0.18, UV.y);
	// Gentle slow atmospheric shimmer
	float shimmer = 0.88 + 0.12 * sin(TIME * 0.7 + UV.x * 6.2831);
	ALBEDO = ray_color.rgb;
	ALPHA = edge_fade * v_fade * shimmer * intensity;
}
