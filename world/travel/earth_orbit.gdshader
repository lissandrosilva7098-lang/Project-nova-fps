shader_type canvas_item;
render_mode unshaded;

uniform sampler2D blue_marble : source_color, filter_linear_mipmap, repeat_enable;
uniform float longitude = 0.36;
uniform float axis_tilt = -0.21;

void fragment() {
	// One sampled world map. The surrounding quad is only as large as the globe.
	vec2 p = (UV * 2.0 - 1.0) / 0.90;
	p.y = -p.y;
	float r = length(p);
	vec3 sun = normalize(vec3(-0.63, 0.37, 0.72));
	if (r <= 1.0) {
		float depth = sqrt(max(0.0, 1.0 - dot(p, p)));
		vec3 normal = vec3(p, depth);
		float cc = cos(axis_tilt);
		float ss = sin(axis_tilt);
		vec2 axis = mat2(vec2(cc, ss), vec2(-ss, cc)) * normal.xy;
		float lon = atan(axis.x, max(0.00005, depth)) / TAU + longitude;
		float lat = 0.5 - asin(clamp(axis.y, -1.0, 1.0)) / PI;
		vec3 ground = texture(blue_marble, vec2(lon, clamp(lat, 0.001, 0.999))).rgb;
		float solar = dot(sun, normal);
		float daylight = smoothstep(-0.19, 0.48, solar);
		float energy = 0.15 + daylight * (0.60 + 0.39 * max(solar, 0.0));
		float rim = pow(1.0 - depth, 2.4) * (0.22 + 0.78 * daylight);
		vec3 surface = ground * energy + vec3(0.065, 0.35, 0.83) * rim * 0.42;
		COLOR = vec4(surface, COLOR.a);
	} else {
		float side = clamp(dot(sun.xy, p) * 0.76 + 0.60, 0.20, 1.0);
		float halo = exp(-44.0 * (r - 1.0)) * (1.0 - smoothstep(1.035, 1.105, r));
		COLOR = vec4(vec3(0.15, 0.45, 0.94), COLOR.a * halo * side * 0.72);
	}
}
