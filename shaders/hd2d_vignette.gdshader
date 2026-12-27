shader_type canvas_item;

// Subtle Octopath Traveler II style tabletop-diorama edge vignette & whisper film grain.
// Drawn behind HUD overlays so 3D world gets cohesive storybook framing while pixel UI stays 100% crisp!
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.44;
uniform float vignette_softness : hint_range(0.1, 1.0) = 0.52;
uniform vec4 vignette_tint : source_color = vec4(0.06, 0.05, 0.09, 1.0);
uniform float grain_strength : hint_range(0.0, 0.08) = 0.016;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 centered = UV - vec2(0.5);
	centered.x *= 1.18;
	float dist = length(centered);
	float vig = smoothstep(0.42, 0.42 + vignette_softness, dist) * vignette_strength;
	float g = (hash12(floor(FRAGCOORD.xy) + fract(TIME) * 17.0) - 0.5) * grain_strength;
	COLOR = vec4(vignette_tint.rgb + vec3(g), clamp(vig, 0.0, 0.72));
}
