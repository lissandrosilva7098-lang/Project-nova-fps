shader_type spatial;

uniform sampler2D forest_floor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_surface : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool mountain = false;

varying vec3 world_position;
varying vec3 world_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float field(vec2 p) {
	vec2 c = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(c), hash(c + vec2(1.0, 0.0)), f.x),
		mix(hash(c + vec2(0.0, 1.0)), hash(c + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec2 p = world_position.xz;
	float variation = field(p * 0.084 + vec2(3.1, 28.9)) * 0.70 + field(p * 0.29) * 0.30;
	float boreal = smoothstep(-75.0, 70.0, p.y);
	vec2 rock_uv = p * 0.065 + vec2(0.19, 0.27);
	rock_uv.y += world_position.y * 0.068;
	vec3 exposed = texture(rock_surface, rock_uv).rgb;
	if (mountain) {
		float strata = 0.88 + 0.12 * sin(world_position.y * 0.15 - p.x * 0.11
			+ p.y * 0.045 + variation * 4.7);
		vec3 w = pow(abs(n), vec3(4.0));
		w /= max(0.001, w.x + w.y + w.z);
		vec3 textured_cliff = texture(rock_surface, world_position.zy * 0.071).rgb * w.x
			+ texture(rock_surface, p * 0.071).rgb * w.y
			+ texture(rock_surface, world_position.xy * 0.071).rgb * w.z;
		float grey = dot(textured_cliff, vec3(0.21, 0.72, 0.07));
		vec3 granite = mix(textured_cliff * 0.39, grey * vec3(0.40, 0.48, 0.53), 0.79);
		vec3 slopes = mix(granite * 0.75, granite * 1.32, variation);
		float pale_veins = smoothstep(80.0, 130.0, world_position.y)
			* smoothstep(0.56, 0.84, n.y + variation * 0.17);
		ALBEDO = mix(slopes * strata, vec3(0.33, 0.39, 0.43), pale_veins * 0.38);
	} else {
		vec2 forest_uv = p * 0.36;
		vec3 litter = texture(forest_floor, forest_uv).rgb;
		vec3 moss = mix(vec3(0.57, 0.71, 0.43), vec3(0.44, 0.74, 0.42), boreal);
		float green = smoothstep(0.30, 0.67, variation);
		vec3 earth = litter * mix(vec3(0.92, 0.86, 0.77), moss, green);
		float stone = 1.0 - smoothstep(0.50, 0.78, n.y + (variation - 0.5) * 0.14);
		ALBEDO = mix(earth * 0.79, exposed * vec3(0.71, 0.77, 0.78) * 0.83, stone);
		// Em terreno suave o mapa GL complementa as normais da malha.
		// Perde força à distância, eliminando ruído quando o relevo é subpixel.
		vec3 bump = texture(forest_normal, forest_uv).rgb * 2.0 - 1.0;
		vec3 tangent_x = normalize(vec3(1.0, 0.0, 0.0) - n * n.x + vec3(0.0, 0.0, 0.0001));
		vec3 tangent_z = normalize(cross(tangent_x, n));
		float detail_strength = (1.0 - stone) * (1.0 - smoothstep(20.0, 81.0, length(VERTEX)));
		n = normalize(n + (bump.x * tangent_x - bump.y * tangent_z) * 0.58 * detail_strength);
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	}
	ROUGHNESS = 0.94;
}
