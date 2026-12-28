shader_type canvas_item;

// Authentic Octopath Traveler II Tabletop-Diorama Framing Vignette & Subtle Filmic Grain
// Draws behind HUD overlays so the 3D miniature world gets deep espresso-umber framing edges
// matching Canalbrine / Flamechurch while 2D pixel HUD & dialogue stay 100% crisp!
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.26;
uniform float vignette_softness : hint_range(0.1, 1.0) = 0.54;
uniform vec4 vignette_tint : source_color = vec4(0.04, 0.03, 0.025, 1.0);
uniform float grain_strength : hint_range(0.0, 0.08) = 0.006;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 centered = UV - vec2(0.5);
	centered.x *= 1.04;
	centered.y *= 1.08;
	float dist = length(centered);
	float vig = smoothstep(0.36, 0.36 + vignette_softness, dist) * vignette_strength;
	float top_bot = smoothstep(0.40, 0.54, abs(UV.y - 0.5)) * 0.08;
	float alpha = clamp(vig + top_bot, 0.0, 0.42);
	float g = (hash12(floor(FRAGCOORD.xy) + fract(TIME) * 17.0) - 0.5) * grain_strength;
	COLOR = vec4(vignette_tint.rgb + vec3(g), alpha);
}
