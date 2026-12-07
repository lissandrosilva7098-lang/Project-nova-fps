shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D cliff_detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool deep_rim = false;
uniform vec4 horizon_dust : source_color = vec4(0.751, 0.511, 0.412, 1.0);
varying vec3 world_point;
varying vec3 world_normal;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 normal = normalize(world_normal);
	vec2 strata_uv = vec2(world_point.x * 0.038 + world_point.z * 0.027,
		world_point.y * 0.081 + world_point.z * 0.019);
	vec3 detail = texture(cliff_detail, strata_uv).rgb;
	float shale = dot(detail, vec3(0.25, 0.65, 0.10));
	float weathering = sin(world_point.x * 0.035 - world_point.z * 0.041);
	float bed = 0.94 + 0.06 * sin(world_point.y * 0.46 + world_point.x * 0.045
		+ world_point.z * 0.08 + shale * 6.8 + weathering * 1.25);
	float light = 0.55 + max(0.0, dot(normal, normalize(vec3(-0.44, 0.71, 0.54)))) * 0.54;
	vec3 stone = COLOR.rgb * (0.80 + 0.50 * shale) * light * bed;
	float air = smoothstep(70.0, 590.0, length(CAMERA_POSITION_WORLD - world_point));
	// The back shelf is mineral-stained instead of overexposed white;
	// even the far peaks retain texture and contrast against the sky.
	float veil = deep_rim ? (0.26 + 0.61 * air) : (0.05 + 0.65 * air);
	ALBEDO = mix(stone, horizon_dust.rgb, veil);
}
