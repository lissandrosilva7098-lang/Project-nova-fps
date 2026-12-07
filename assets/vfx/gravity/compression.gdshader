shader_type canvas_item;
render_mode unshaded;

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float phase = 0.0;

void fragment() {
	vec2 p = UV - vec2(0.50, 0.53);
	p.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float dist = length(p);
	float angle = atan(p.y, p.x);
	float edge = smoothstep(0.23, 0.91, dist);
	float quiet_center = smoothstep(0.16, 0.49, dist);
	float band = exp(-abs(dist - (0.22 + 0.74 * phase)) * 15.0);
	float ray = pow(0.5 + 0.5 * sin(angle * 17.0 + 1.4 * sin(angle * 37.0) + dist * 8.0), 12.0);
	float orbit = 0.5 + 0.5 * sin(20.0 * dist + angle * 1.7 - phase * 13.0);
	float flare = band * quiet_center * (0.35 + 0.65 * ray);
	vec3 tone = mix(vec3(0.047, 0.026, 0.12), vec3(0.56, 0.34, 0.94), clamp(flare + orbit * ray * 0.25, 0.0, 1.0));
	COLOR = vec4(tone, strength * (edge * 0.49 + flare * 0.28 + ray * quiet_center * 0.16));
}
