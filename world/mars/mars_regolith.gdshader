shader_type spatial;

uniform sampler2D rock_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float cell(vec2 p) {
	p = fract(p * vec2(.1031, .11369));
	p += dot(p, p.yx + 19.19);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell(i),cell(i + vec2(1.0,0.0)),f.x),
		mix(cell(i + vec2(0.0,1.0)),cell(i + 1.0),f.x),f.y);
}

void fragment() {
	vec3 up = normalize(world_normal);
	vec3 abs_up = abs(up);
	float distance_to_eye = distance(CAMERA_POSITION_WORLD, world_pos);
	float escarpment = max(1.0 - smoothstep(.49,.87,abs_up.y), COLOR.g);
	vec2 ground = world_pos.xz;
	vec2 flow = mat2(vec2(.86,.51),vec2(-.51,.86)) * ground;
	float low = noise2(flow * .08);
	float ferric = noise2(flow * .23 + low * 1.5);
	float sand = noise2(flow * vec2(.38, 2.9) + vec2(low * 2.0, ferric * 0.65));
	float fracture = noise2(flow * .62);
	float beds = sin(world_pos.y * 4.4 + flow.x * .11 + ferric * 3.7);
	vec3 oxidized = mix(vec3(.18,.047,.024),vec3(.58,.263,.125),low*.48 + ferric*.39 + sand*.13);
	vec3 stone = mix(vec3(.083,.044,.033),vec3(.38,.153,.088), .45 + beds*.14 + fracture*.31);
	vec3 road = mix(vec3(.23,.134,.094),vec3(.41,.251,.159), ferric);
	// Use the same UV planes for the tint and the relief. Blend to the
	// unperturbed mesh outside close range instead of paying for normals at the horizon.
	vec2 rock_uv = world_pos.xz;
	if (escarpment > .37 && abs_up.y < .83) {
		rock_uv = vec2(mix(world_pos.x,world_pos.z,smoothstep(-.21,.21,abs_up.x-abs_up.z)),world_pos.y);
	}
	rock_uv *= .30;
	vec3 base = mix(oxidized,stone,escarpment);
	base = mix(base,road,COLOR.r*.85);
	if (distance_to_eye < 90.0) {
		float fine = 1.0 - smoothstep(32.0,90.0,distance_to_eye);
		vec3 surface = texture(rock_color,rock_uv).rgb;
		float quartz = dot(surface,vec3(.30,.49,.21));
		base *= mix(1.0, .73 + .67*quartz, fine);
		float detail = fine * mix(.19,.43,escarpment);
		vec3 n = texture(rock_normal,rock_uv).rgb * 2.0 - 1.0;
		vec3 mapped_up = normalize((VIEW_MATRIX * vec4(up,0.0)).xyz);
		vec3 tangent_world = mix(vec3(1.0,0.0,0.0),vec3(0.0,0.0,1.0),
			smoothstep(-.21,.21,abs_up.x-abs_up.z)*step(.37,escarpment));
		vec3 tangent_view = normalize((VIEW_MATRIX * vec4(tangent_world,0.0)).xyz);
		vec3 side = normalize(cross(mapped_up,tangent_view) + vec3(.0001));
		tangent_view = normalize(cross(side,mapped_up));
		NORMAL = normalize(mapped_up + detail * (tangent_view*n.x + side*n.y));
	}
	// Ruts flow alongside the route instead of repeating world-aligned stripes.
	float track = smoothstep(.22,.66,COLOR.b) * COLOR.r;
	ALBEDO = base * (1.0 - track*.23);
	ROUGHNESS = mix(.93,.68,clamp(escarpment*.60 + fracture*.16 + track*.18,0.0,1.0));
}
