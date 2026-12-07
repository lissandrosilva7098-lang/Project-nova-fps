shader_type spatial;

uniform sampler2D forest_floor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_surface : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_diffuse : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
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

vec3 cliff_axis_weights(vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	return w / max(0.001, dot(w, vec3(1.0)));
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec2 p = world_position.xz;
	float variation = field(p * 0.084 + vec2(3.1, 28.9)) * 0.70 + field(p * 0.29) * 0.30;
	if (mountain) {
		vec3 w = cliff_axis_weights(n);
		// Grandes placas mudam de cor pela mineralogia; a rocha 1K é projetada
		// de três lados, sem esticar os estratos nas paredes verticais.
		vec3 cliff_uv = world_position * vec3(0.122, 0.154, 0.122);
		vec3 textured_cliff = texture(cliff_diffuse, cliff_uv.zy).rgb * w.x
			+ texture(cliff_diffuse, cliff_uv.xz).rgb * w.y
			+ texture(cliff_diffuse, cliff_uv.xy).rgb * w.z;
		float grey = dot(textured_cliff, vec3(0.21, 0.72, 0.07));
		vec3 macro_map = texture(rock_surface, p * 0.019).rgb;
		float macro_layer = macro_map.r;
		float bedding = 0.91 + 0.09 * sin(world_position.y * 0.22 - p.x * 0.036
			+ p.y * 0.025 + variation * 4.7);
		float quartz = smoothstep(0.26, 0.70, n.y) * smoothstep(75.0, 175.0, world_position.y);
		float crown = smoothstep(147.0, 186.0, world_position.y + variation * 19.0);
		vec3 granite = mix(textured_cliff * vec3(0.53, 0.54, 0.54),
			grey * vec3(0.57, 0.64, 0.68), 0.64);
		float talus = smoothstep(0.46, 0.73, n.y) * (1.0 - smoothstep(18.0, 57.0, world_position.y));
		float seam = smoothstep(0.28, 0.70, macro_layer * 0.78 + variation * 0.22);
		vec3 slopes = granite * mix(0.65, 1.22, variation * 0.56 + macro_layer * 0.44);
		vec3 shale = slopes * mix(vec3(0.85, 0.91, 0.96), vec3(1.21, 1.02, 0.88), seam * 0.70);
		vec3 scrub = macro_map * vec3(0.39, 0.59, 0.38);
		vec3 ice = vec3(0.45, 0.53, 0.58) * (0.61 + 0.39 * macro_layer);
		ALBEDO = mix(mix(shale * bedding, scrub, talus * 0.57), ice, quartz * crown * 0.78);
		// Ocorre só na cordilheira; mips deixam as fissuras estáveis ao mover a câmera.
		vec3 bump_x = texture(cliff_normal, cliff_uv.zy).rgb * 2.0 - 1.0;
		vec3 bump_y = texture(cliff_normal, cliff_uv.xz).rgb * 2.0 - 1.0;
		vec3 bump_z = texture(cliff_normal, cliff_uv.xy).rgb * 2.0 - 1.0;
		vec3 bump = vec3(0.0, -bump_x.y, bump_x.x) * w.x
			+ vec3(bump_y.x, 0.0, -bump_y.y) * w.y
			+ vec3(bump_z.x, -bump_z.y, 0.0) * w.z;
		float ramp = mix(0.32, 0.19, crown);
		n = normalize(n + (bump - n * dot(bump, n)) * ramp);
	} else {
		float boreal = smoothstep(-75.0, 70.0, p.y);
		vec2 rock_uv = p * 0.065 + vec2(0.19, 0.27);
		rock_uv.y += world_position.y * 0.068;
		vec3 exposed = texture(rock_surface, rock_uv).rgb;
		vec2 forest_uv = p * 0.36;
		vec3 litter = texture(forest_floor, forest_uv).rgb;
		vec3 moss = mix(vec3(0.57, 0.71, 0.43), vec3(0.44, 0.74, 0.42), boreal);
		float western_grove = 1.0 - smoothstep(-252.0, -142.0, p.x);
		float exposed_north = 1.0 - smoothstep(-193.0, -142.0, p.y);
		moss = mix(moss, vec3(0.45, 0.66, 0.47), western_grove * 0.76);
		moss = mix(moss, vec3(0.53, 0.57, 0.46), exposed_north * 0.62);
		float green = smoothstep(0.30, 0.67, variation);
		vec3 earth = litter * mix(vec3(0.92, 0.86, 0.77), moss, green);
		float stone = 1.0 - smoothstep(0.50, 0.78, n.y + (variation - 0.5) * 0.14);
		ALBEDO = mix(earth * 0.79, exposed * vec3(0.71, 0.77, 0.78) * 0.83, stone);
		vec3 bump = texture(forest_normal, forest_uv).rgb * 2.0 - 1.0;
		vec3 tangent_x = normalize(vec3(1.0, 0.0, 0.0) - n * n.x + vec3(0.0, 0.0, 0.0001));
		vec3 tangent_z = normalize(cross(tangent_x, n));
		float detail_strength = (1.0 - stone) * (1.0 - smoothstep(20.0, 81.0, length(VERTEX)));
		n = normalize(n + (bump.x * tangent_x - bump.y * tangent_z) * 0.58 * detail_strength);
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	SPECULAR = 0.22;
	ROUGHNESS = 0.96;
}
