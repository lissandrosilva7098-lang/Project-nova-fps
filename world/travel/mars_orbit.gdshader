shader_type canvas_item;
render_mode unshaded;

uniform float longitude = 0.36;

vec2 marks(vec3 n) {
	// Elliptical radial markings in the rotating local surface frame.
	float basin = length((n - normalize(vec3(-0.28, -0.32, 0.9))) * vec3(0.73, 1.16, 0.8));
	float crater = length((n - normalize(vec3(0.40, 0.21, 0.85))) * vec3(1.0, 1.18, 0.8));
	return vec2(basin, crater);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) / 0.90;
	p.y = -p.y;
	float r = length(p);
	vec3 sun = normalize(vec3(-0.63, 0.37, 0.72));
	if (r < 1.0) {
		float z = sqrt(max(0.0, 1.0 - dot(p, p)));
		vec3 n = vec3(p, z);
		float twist = longitude * 3.2 - 1.25;
		vec3 m = n;
		m.xz = mat2(vec2(cos(twist), sin(twist)), vec2(-sin(twist), cos(twist))) * n.xz;
		float texture_band = sin(m.x * 7.0 + m.y * 13.0 + sin(m.z * 9.0) * 2.0)
			* sin(m.z * 14.0 - m.y * 9.0);
		float ripples = sin(m.x * 48.0 + m.z * 29.0) * sin(m.y * 52.0 - m.z * 37.0);
		vec2 basins = marks(m);
		float low = (1.0 - smoothstep(0.11, 0.39, basins.x)) * 0.54;
		float pit = 1.0 - smoothstep(0.06, 0.16, basins.y);
		float rim = exp(-pow((basins.y - 0.155) * 22.0, 2.0));
		float detail = clamp(0.61 + texture_band * 0.20 + ripples * 0.055 - low - pit * 0.47 + rim * 0.13, 0.0, 1.0);
		vec3 stone = mix(vec3(0.28, 0.11, 0.085), vec3(0.80, 0.40, 0.22), detail);
		float cap = smoothstep(0.88, 0.99, abs(m.y + 0.09 * m.x) + 0.015 * ripples);
		stone = mix(stone, vec3(0.87, 0.73, 0.60), cap * 0.85);
		float light = dot(sun, n);
		float day = smoothstep(-0.27, 0.52, light);
		float sky = pow(1.0 - z, 2.7) * day;
		COLOR = vec4(stone * (0.09 + day * (0.68 + 0.25 * max(light, 0.0))) + vec3(0.29, 0.095, 0.032) * sky, COLOR.a);
	} else {
		float halo = exp(-48.0 * (r - 1.0)) * (1.0 - smoothstep(1.026, 1.105, r));
		COLOR = vec4(vec3(0.98, 0.41, 0.20), COLOR.a * halo * clamp(dot(sun.xy, p) * 0.68 + 0.51, 0.03, 0.65));
	}
}
