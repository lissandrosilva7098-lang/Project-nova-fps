shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

varying float tip_weight;

void vertex() {
	tip_weight = UV.y;
	vec2 origin = MODEL_MATRIX[3].xz;
	float gust = sin(TIME * 1.62 + dot(origin, vec2(0.23, 0.31)));
	float drift = sin(TIME * 0.67 + dot(origin, vec2(0.097, 0.13)));
	VERTEX.xz += vec2(gust * 0.13 + drift * 0.05, drift * 0.08) * UV.y * UV.y;
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(0.48, 1.10, tip_weight);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.96;
}

