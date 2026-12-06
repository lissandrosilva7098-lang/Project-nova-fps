// Opt-in photograph. No projected noise, star/planet generation or ray-march
// in this path. Sample just the sky hemisphere, not the photo's ground.
uniform bool static_photo_sky = false;
uniform sampler2D photo_sky_panorama : source_color, filter_linear, repeat_enable;

vec3 nova_photo_sky(vec3 direction, float azimuth_offset) {
	float u = 0.5 + azimuth_offset;
	if (dot(direction.xz, direction.xz) > 0.000001) {
		u += atan(direction.x, -direction.z) / TAU;
	}
	// Force the full-resolution level: there is no derivative jump at the wrap.
	vec2 uv = vec2(fract(u), clamp(acos(clamp(direction.y, 0.0, 1.0)) / PI, 0.001, 0.494));
	return textureLod(photo_sky_panorama, uv, 0.0).rgb * vec3(1.13, 1.14, 1.16);
}
