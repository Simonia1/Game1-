shader_type canvas_item;

// Authentic Octopath Traveler II Tabletop-Diorama Framing Vignette & Subtle Filmic Grain
// Draws behind HUD overlays so the 3D miniature world gets deep espresso-umber framing edges
// matching Canalbrine / Flamechurch while 2D pixel HUD & dialogue stay 100% crisp!
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.66;
uniform float vignette_softness : hint_range(0.1, 1.0) = 0.48;
uniform vec4 vignette_tint : source_color = vec4(0.035, 0.024, 0.018, 1.0);
uniform float grain_strength : hint_range(0.0, 0.08) = 0.012;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 centered = UV - vec2(0.5);
	centered.x *= 1.06;
	centered.y *= 1.12;
	float dist = length(centered);
	float vig = smoothstep(0.32, 0.32 + vignette_softness, dist) * vignette_strength;
	// Subtle extra warm shadow along very top and bottom diorama border
	float top_bot = smoothstep(0.34, 0.52, abs(UV.y - 0.5)) * 0.24;
	float alpha = clamp(vig + top_bot, 0.0, 0.80);
	float g = (hash12(floor(FRAGCOORD.xy) + fract(TIME) * 17.0) - 0.5) * grain_strength;
	COLOR = vec4(vignette_tint.rgb + vec3(g), alpha);
}
