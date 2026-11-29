shader_type sky;
#include "res://world/environment/shaders/orion_clouds.gdshaderinc"

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 dusk = mix(vec3(0.23, 0.19, 0.20), vec3(0.045, 0.065, 0.115), smoothstep(0.0, 0.65, d.y));
	if (LIGHT0_ENABLED) {
		float sun = max(0.0, dot(d, LIGHT0_DIRECTION));
		dusk += vec3(1.0, 0.75, 0.52) * (0.22 * pow(sun, 22.0) + 1.5 * smoothstep(0.9995, 0.9999, sun));
	}
	COLOR = orion_cloudscape(dusk, d, 0.92);
}
