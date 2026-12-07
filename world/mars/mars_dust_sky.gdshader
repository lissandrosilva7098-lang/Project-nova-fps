shader_type sky;

// A static Martian dust sky. One low-frequency layer, no volumetric
// raymarch, time dependency, or image plane at the edge of the basin.
uniform vec3 high_atmosphere : source_color = vec3(0.177, 0.202, 0.286);
uniform vec3 dust_horizon : source_color = vec3(0.728, 0.436, 0.298);
uniform vec3 dust_highlight : source_color = vec3(0.840, 0.569, 0.386);
uniform vec3 sun_halo : source_color = vec3(0.610, 0.711, 0.804);

float dust_hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1073));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}
float dust_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dust_hash(cell), dust_hash(cell + vec2(1.0, 0.0)), f.x),
		mix(dust_hash(cell + vec2(0.0, 1.0)), dust_hash(cell + vec2(1.0)), f.x), f.y);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float elevation = max(0.0, d.y);
	vec3 color = mix(dust_horizon, high_atmosphere, smoothstep(0.006, 0.83, pow(elevation, 0.62)));
	if (d.y > 0.0 && !AT_CUBEMAP_PASS) {
		vec2 p = d.xz / (d.y + 0.22);
		float streak = dust_noise(p * vec2(0.33, 1.66) + vec2(0.81, 4.1));
		float thin = dust_noise(p * vec2(0.78, 3.35) + vec2(7.1, 0.33));
		float veil = 0.42 * smoothstep(0.39, 0.74, streak * 0.77 + thin * 0.23)
			* smoothstep(0.013, 0.15, elevation) * (1.0 - smoothstep(0.38, 0.88, elevation));
		color = mix(color, dust_highlight, veil);
	}
	if (LIGHT0_ENABLED && d.y > -0.04) {
		float facing = max(0.0, dot(d, LIGHT0_DIRECTION));
		color += sun_halo * pow(facing, 18.0) * 0.20;
		if (!AT_CUBEMAP_PASS) {
			color += vec3(1.0, 0.86, 0.68) * smoothstep(0.9996, 0.99992, facing) * 2.25;
		}
	}
	COLOR = color;
}
