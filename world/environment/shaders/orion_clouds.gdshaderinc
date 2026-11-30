uniform sampler2D cloud_panorama : source_color, filter_linear_mipmap, repeat_enable;
uniform bool volume_clouds = false;

// The photographed sky supplies the large cloud masses and their internal lighting.
// In Ultra, integrate extinction through a shallow 3D layer in front of the panorama.
float cloud_density(vec3 p, float height) {
	vec2 uv = p.xz * 0.065 + vec2(0.21, 0.18);
	float billow = textureLod(cloud_panorama, vec2(fract(uv.x), 0.04 + 0.39 * fract(uv.y)), 2.0).r;
	float detail = sin(p.x * 2.1 + p.y) * sin(p.z * 2.7 - p.y * 1.4);
	return smoothstep(0.23, 0.64, billow + detail * 0.09) * (1.0 - abs(height * 2.0 - 1.0));
}

vec3 orion_cloudscape(vec3 background, vec3 d, float coverage) {
	if (d.y < 0.012) {
		return background;
	}
	vec2 uv = vec2(atan(d.x, -d.z) / TAU + 0.64, acos(clamp(d.y, -1.0, 1.0)) / PI);
	vec3 photograph = textureLod(cloud_panorama, uv, 0.0).rgb;
	float lum = dot(photograph, vec3(0.2126, 0.7152, 0.0722));
	float fade = smoothstep(0.012, 0.10, d.y);
	float coverage_at_pixel = smoothstep(0.06, 0.66, lum) * fade * coverage;
	vec3 cloud_light = mix(vec3(0.39, 0.46, 0.56), vec3(1.2, 1.14, 1.05), lum);
	vec3 result = mix(background, photograph * vec3(0.98, 0.98, 1.04) + cloud_light * 0.24, fade * coverage * (0.25 + 0.75 * smoothstep(0.055, 0.5, lum)));
	if (volume_clouds) {
		float transmission = 1.0;
		vec3 scattered = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			float height = (float(i) + 0.5) / 8.0;
			vec3 p = d * ((1.8 + height * 0.85) / max(d.y, 0.09));
			float density = cloud_density(p, height);
			float extinction = 1.0 - exp(-density * 0.37 * coverage_at_pixel);
			scattered += transmission * extinction * mix(cloud_light * 0.63, cloud_light * 1.28, height);
			transmission *= 1.0 - extinction;
		}
		result = result * transmission + scattered;
	}
	return result;
}
