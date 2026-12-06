shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

varying float damp;

void vertex() {
	vec2 anchor = MODEL_MATRIX[3].xz;
	float gust = sin(TIME * 1.1 + dot(anchor, vec2(0.24, 0.53)));
	VERTEX.xz += vec2(gust * 0.055, gust * 0.032) * UV.y * UV.y;
	damp = fract(sin(dot(anchor, vec2(9.21, 52.7))) * 1531.15);
}

void fragment() {
	float edge = 0.93 + sin(UV.x * 98.0) * 0.07;
	vec3 low = COLOR.rgb * vec3(0.33, 0.41, 0.35);
	vec3 new_leaf = COLOR.rgb * vec3(0.68, 0.59, 0.52);
	ALBEDO = mix(low, new_leaf, UV.y) * mix(0.84, 1.12, damp) * edge;
	ROUGHNESS = mix(0.91, 0.65, damp * UV.y);
	SPECULAR = 0.24;
	vec3 up_view = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, up_view, 0.55));
}
