shader_type sky;
#include "res://world/environment/shaders/static_photo_sky.gdshaderinc"
#include "res://world/environment/shaders/orion_clouds.gdshaderinc"

void sky() {
	vec3 d = normalize(EYEDIR);
	// Preserve the existing diffuse/reflection lighting bake; photo is background only.
	bool photo_background = static_photo_sky && !AT_CUBEMAP_PASS;
	vec3 dusk = mix(vec3(0.92, 0.76, 0.58), vec3(0.23, 0.49, 0.80), smoothstep(0.0, 0.65, d.y));
	if (LIGHT0_ENABLED && !photo_background) {
		float sun = max(0.0, dot(d, LIGHT0_DIRECTION));
		dusk += vec3(1.0, 0.75, 0.52) * (0.22 * pow(sun, 22.0) + 1.5 * smoothstep(0.9995, 0.9999, sun));
	}
	if (photo_background) {
		COLOR = d.y > 0.012 ? mix(dusk, nova_photo_sky(d, -0.18), smoothstep(0.012, 0.14, d.y)) : dusk;
	} else {
		COLOR = orion_cloudscape(dusk, d, 0.92);
	}
}
