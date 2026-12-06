shader_type spatial;
render_mode specular_schlick_ggx;

varying vec2 ground_uv;

float grain(vec2 cell) {
	vec2 k = fract(cell * vec2(0.31831, 0.36787) + vec2(0.17, 0.61));
	return fract(24.37 * k.x * k.y * (k.x + k.y));
}

float field(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 w = f*f*(3.0 - 2.0*f);
	return mix(mix(grain(cell), grain(cell + vec2(1.0, 0.0)), w.x),
		mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0, 1.0)), w.x), w.y);
}

void vertex() {
	ground_uv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float worn = field(ground_uv * 0.66);
	float detail = field(ground_uv * 20.0);
	float edge = smoothstep(0.35, 0.49, abs(UV.x - 0.5));
	float gap = smoothstep(0.02, 0.08, fract(UV.y * 0.195));
	float fade = 1.0 - smoothstep(0.58, 0.68, fract(UV.y * 0.195));
	float marking = (1.0 - smoothstep(0.012, 0.021, abs(UV.x - 0.5))) * gap * fade;
	marking *= smoothstep(0.27, 0.63, worn * 0.74 + detail * 0.26);
	vec3 asphalt = mix(vec3(0.10, 0.112, 0.116), vec3(0.215, 0.218, 0.205), worn);
	asphalt = mix(asphalt * mix(0.91, 1.12, detail), vec3(0.23, 0.202, 0.159), edge * 0.66);
	ALBEDO = mix(asphalt, vec3(0.61, 0.49, 0.27), marking * 0.66);
	ROUGHNESS = mix(0.90, 0.99, detail);
	SPECULAR = 0.22;
}
