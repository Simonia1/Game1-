shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 outer_color : source_color = vec4(0.14, 0.62, 0.95, 1.0);
uniform vec4 inner_color : source_color = vec4(0.65, 0.98, 1.0, 1.0);
uniform vec4 gold_color : source_color = vec4(1.0, 0.85, 0.42, 1.0);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	// Subtle pixelation for HD-2D cohesion
	p = floor(p * 32.0) / 32.0;
	float r = length(p);
	float a = atan(p.y, p.x);

	float swirl = sin(a * 5.0 - TIME * 3.2 + r * 8.0) * 0.5 + 0.5;
	float ring = smoothstep(0.95, 0.78, r) * smoothstep(0.05, 0.35, r);
	float rim = smoothstep(0.96, 0.82, r) * smoothstep(0.66, 0.84, r);
	float core = smoothstep(0.45, 0.0, r);

	vec3 col = mix(outer_color.rgb, inner_color.rgb, swirl * 0.7 + core * 0.6);
	col += gold_color.rgb * rim * (0.6 + 0.4 * sin(TIME * 4.0 + a * 3.0));

	float mask = smoothstep(1.0, 0.78, r);
	ALBEDO = col * 1.8;
	ALPHA = mask * (0.55 + swirl * 0.3 + core * 0.4);
}
