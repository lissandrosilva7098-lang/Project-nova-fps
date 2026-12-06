shader_type sky;
#include "res://world/environment/shaders/static_photo_sky.gdshaderinc"

uniform sampler2D cloud_density : filter_linear_mipmap, repeat_enable;
uniform vec3 zenith_color : source_color = vec3(0.175, 0.389, 0.607);
uniform vec3 horizon_color : source_color = vec3(0.72, 0.81, 0.86);
uniform vec3 low_color : source_color = vec3(0.30, 0.42, 0.49);
uniform vec3 cloud_light : source_color = vec3(0.95, 0.96, 0.94);
uniform vec3 cloud_shadow : source_color = vec3(0.59, 0.70, 0.78);

float formation(vec2 p) {
	float structure = texture(cloud_density, p * 0.105).r;
	float billows = texture(cloud_density, p * 0.29 + vec2(0.29, 0.17)).r;
	return structure * 0.72 + billows * 0.28;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	// Preserve the existing diffuse/reflection lighting bake; photo is background only.
	bool photo_background = static_photo_sky && !AT_CUBEMAP_PASS;
	float daylight = clamp(d.y, 0.0, 1.0);
	vec3 color = mix(horizon_color, zenith_color, pow(daylight, 0.54));
	color = mix(color, low_color, smoothstep(0.02, 0.50, -d.y));
	if (photo_background && d.y > 0.012) {
		color = mix(color, nova_photo_sky(d, 0.14), smoothstep(0.012, 0.14, d.y));
	} else if (d.y > 0.012) {
		// Two projected sheets, no raymarch and no time-dependent cubemap update.
		vec2 uv = d.xz / (d.y + 0.19);
		float main_cloud = formation(uv + vec2(1.81, -0.22));
		float wisps = texture(cloud_density, uv * vec2(0.112, 0.227) + vec2(0.43, 0.79)).r;
		float layer = smoothstep(0.48, 0.62, main_cloud);
		float high_layer = 0.22 * smoothstep(0.52, 0.70, wisps);
		vec3 clouds = mix(cloud_shadow, cloud_light, smoothstep(0.49, 0.68, main_cloud));
		float field = max(layer, high_layer) * smoothstep(0.012, 0.21, daylight);
		color = mix(color, clouds, field);
	}
	if (LIGHT0_ENABLED && !photo_background) {
		float alignment = dot(d, LIGHT0_DIRECTION);
		float glow = pow(max(alignment, 0.0), 13.0) * 0.24;
		color += LIGHT0_COLOR * glow;
		if (!AT_CUBEMAP_PASS) {
			float sun = smoothstep(0.9996, 0.99991, alignment);
			color += LIGHT0_COLOR * sun * 2.6;
		}
	}
	COLOR = color;
}

