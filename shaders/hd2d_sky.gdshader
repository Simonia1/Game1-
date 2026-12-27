shader_type sky;

// 0 = Crisp Highland Blue Sky with Seamless 3D Fluffy Painted Cumulus Clouds (Day)
// 1 = Deep Starry Indigo Sky with Luminous Moon & Wispy Night Clouds (Night)
// 2 = Eerie Midnight-Teal Eclipse Aurora Sky (Sanctum)
uniform int sky_mode = 0;

float hash31(vec3 p) {
	p = fract(p * vec3(443.897, 441.423, 437.195));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float vnoise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

float fbm3(vec3 p) {
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 5; i++) {
		v += a * vnoise3(p);
		p = p * 2.06 + vec3(13.1, 7.7, 19.3);
		a *= 0.48;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;
	vec3 col = vec3(0.0);

	if (sky_mode == 0) {
		// Vivid Crisp Highland Blue Sky (clear cerulean zenith -> rich sky blue -> luminous pale blue horizon!)
		vec3 zenith = vec3(0.07, 0.30, 0.78);
		vec3 mid_sky = vec3(0.18, 0.52, 0.92);
		vec3 horizon = vec3(0.56, 0.79, 0.98);
		vec3 ground_h = vec3(0.42, 0.56, 0.66);
		vec3 ground_b = vec3(0.16, 0.22, 0.20);

		float up = clamp(y, 0.0, 1.0);
		vec3 sky_grad = mix(horizon, mid_sky, smoothstep(0.0, 0.16, up));
		sky_grad = mix(sky_grad, zenith, smoothstep(0.15, 0.60, up));
		col = (y >= 0.0) ? sky_grad : mix(horizon * 0.88, mix(ground_h, ground_b, smoothstep(0.0, 0.35, -y)), smoothstep(0.0, 0.08, -y));

		// Soft golden afternoon sun glow off to upper-left
		vec3 sun_dir = normalize(vec3(-0.62, 0.38, -0.68));
		float sun_dot = max(dot(dir, sun_dir), 0.0);
		col += vec3(1.0, 0.93, 0.78) * pow(sun_dot, 10.0) * 0.22;
		col += vec3(1.0, 0.97, 0.88) * smoothstep(0.9965, 0.9992, sun_dot) * 1.1;

		// 100% SEAMLESS 360-degree 3D spherical cumulus cloud banks floating right above the mountains!
		if (y > 0.01) {
			vec3 drift = vec3(TIME * 0.015, 0.0, TIME * 0.006);
			// Stretch vertically slightly so clouds form stately horizontal billowing cumulus banks!
			vec3 cp1 = vec3(dir.x * 3.8, dir.y * 8.5, dir.z * 3.8) + drift;
			vec3 cp2 = vec3(dir.x * 8.2, dir.y * 14.0, dir.z * 8.2) - drift * 0.6 + vec3(5.2, 2.1, 8.7);
			float n1 = fbm3(cp1);
			float n2 = fbm3(cp2);
			float shape = n1 * 0.72 + n2 * 0.28;

			// Band peaks naturally between y = 0.07 and y = 0.38 (right across the Title Cover sky!)
			float alt_mask = smoothstep(0.025, 0.095, y) * (1.0 - smoothstep(0.42, 0.82, y) * 0.55);
			float density = smoothstep(0.49, 0.66, shape) * alt_mask;

			// Crisp sunlit ivory-white cloud puffs vs soft sky-periwinkle shadowed undersides!
			float n_up = fbm3(cp1 + vec3(0.0, 0.28, 0.0));
			float lit = clamp((n1 - n_up) * 2.6 + 0.58 + smoothstep(0.06, 0.28, y) * 0.22, 0.0, 1.0);
			vec3 cloud_shadow = vec3(0.64, 0.78, 0.94);
			vec3 cloud_bright = vec3(1.0, 0.99, 0.96);
			vec3 cloud_col = mix(cloud_shadow, cloud_bright, lit);
			col = mix(col, cloud_col, density * 0.95);
		}
	} else if (sky_mode == 1) {
		// Deep starry twilight-indigo night sky with luminous moon & seamless wispy night clouds
		vec3 zenith = vec3(0.03, 0.05, 0.15);
		vec3 horizon = vec3(0.14, 0.15, 0.26);
		col = (y >= 0.0) ? mix(horizon, zenith, smoothstep(0.0, 0.55, y)) : mix(horizon * 0.7, vec3(0.02, 0.03, 0.06), smoothstep(0.0, 0.28, -y));

		if (y > 0.03) {
			vec3 scell = floor(dir * 165.0);
			float s_rnd = hash31(scell);
			if (s_rnd > 0.988) {
				float tw = 0.65 + 0.35 * sin(TIME * 2.2 + s_rnd * 120.0);
				col += vec3(0.82, 0.88, 1.0) * tw * smoothstep(0.04, 0.20, y) * 0.90;
			}
			vec3 moon_dir = normalize(vec3(0.42, 0.44, -0.79));
			float m_dot = max(dot(dir, moon_dir), 0.0);
			col += vec3(0.32, 0.44, 0.68) * pow(m_dot, 22.0) * 0.32;
			col += vec3(0.95, 0.96, 1.0) * smoothstep(0.9980, 0.9994, m_dot) * 1.1;

			vec3 ncp = vec3(dir.x * 3.4, dir.y * 7.0, dir.z * 3.4) + vec3(TIME * 0.01, 0.0, 0.0);
			float cn = smoothstep(0.52, 0.74, fbm3(ncp));
			col = mix(col, vec3(0.20, 0.24, 0.38), cn * smoothstep(0.03, 0.14, y) * 0.40);
		}
	} else {
		// Sanctum midnight-teal eclipse sky with seamless aurora haze
		vec3 zenith = vec3(0.02, 0.05, 0.12);
		vec3 horizon = vec3(0.09, 0.18, 0.28);
		col = (y >= 0.0) ? mix(horizon, zenith, smoothstep(0.0, 0.55, y)) : vec3(0.02, 0.04, 0.08);
		if (y > 0.04) {
			vec3 acp = vec3(dir.x * 3.6, dir.y * 6.0, dir.z * 3.6) + vec3(TIME * 0.018, 0.0, -TIME * 0.01);
			float an = smoothstep(0.48, 0.76, fbm3(acp));
			col += vec3(0.12, 0.34, 0.44) * an * smoothstep(0.05, 0.25, y) * 0.45;
		}
	}

	COLOR = col;
}
