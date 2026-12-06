shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

varying float tip_weight;

void vertex() {
	tip_weight = UV.y;
	vec2 origin = MODEL_MATRIX[3].xz;
	float gust = sin(TIME * 1.62 + dot(origin, vec2(0.23, 0.31)) + float(INSTANCE_ID) * 0.217);
	float drift = sin(TIME * 0.67 + dot(origin, vec2(0.097, 0.13)));
	VERTEX.xz += vec2(gust * 0.13 + drift * 0.05, drift * 0.08) * UV.y * UV.y;
}

void fragment() {
	float vein = 0.94 + 0.09 * (1.0 - smoothstep(0.0, 0.42, abs(UV.x - 0.5)));
	float variation = 0.92 + 0.08 * sin(17.0 * UV.y + UV.x * 3.0);
	ALBEDO = COLOR.rgb * mix(0.35, 0.83, tip_weight) * vein * variation;
	vec3 up_view = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, up_view, 0.80));
	ROUGHNESS = 0.96;
}

