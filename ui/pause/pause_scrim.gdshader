shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 p = UV;
	float left = 1.0 - smoothstep(0.13, 0.70, p.x);
	float edge = pow(clamp(abs(p.y - 0.5) * 2.0, 0.0, 1.0), 3.0);
	float grain = fract(sin(dot(floor(FRAGCOORD.xy), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 smoke = vec3(0.040, 0.041, 0.037) + (grain - 0.5) * 0.023;
	COLOR = vec4(smoke, min(0.86, 0.32 + left * 0.48 + edge * 0.19));
}
