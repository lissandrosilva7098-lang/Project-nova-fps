shader_type spatial;
render_mode cull_disabled;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float a = sin(p.x * 2.1 + p.y * 3.3 + TIME * 1.16);
	float b = cos(p.x * 4.8 - p.y * 2.6 - TIME * 1.75);
	float ripple = a * 0.53 + b * 0.47;
	float reflections = smoothstep(0.78, 0.97, ripple);
	ALBEDO = mix(vec3(0.075, 0.235, 0.212), vec3(0.41, 0.60, 0.51), reflections * 0.34);
	NORMAL = normalize((VIEW_MATRIX * vec4(a * 0.07, 1.0, b * 0.10, 0.0)).xyz);
	ROUGHNESS = 0.27;
	SPECULAR = 0.54;
	ALPHA = 0.83;
}
