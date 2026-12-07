shader_type spatial;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.11);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x+p.y+p.z));
}

float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	float a = mix(hash(i), hash(i+vec3(1,0,0)), f.x);
	float b = mix(hash(i+vec3(0,1,0)), hash(i+vec3(1,1,0)), f.x);
	float c = mix(hash(i+vec3(0,0,1)), hash(i+vec3(1,0,1)), f.x);
	float d = mix(hash(i+vec3(0,1,1)), hash(i+vec3(1,1,1)), f.x);
	return mix(mix(a,b,f.y), mix(c,d,f.y), f.z);
}

void fragment() {
	float cliff = max(1.0-smoothstep(0.48,0.89,abs(world_normal.y)), COLOR.g);
	float n = noise3(world_pos * 0.13) + 0.32*noise3(world_pos * 0.85);
	float layer = sin(world_pos.y * 3.9 + n*3.0 + world_pos.x*0.12);
	float dust = sin(world_pos.z*1.8 + 6.0*noise3(world_pos*0.20));
	float grain = (noise3(world_pos*14.0)-0.5) * (1.0-smoothstep(22.0,58.0,distance(CAMERA_POSITION_WORLD, world_pos)));
	vec3 soil = mix(vec3(0.22,0.076,0.039),vec3(0.57,0.243,0.108),clamp(n*0.78+0.19*dust,0.0,1.0));
	vec3 basalt = mix(vec3(0.11,0.054,0.040),vec3(0.42,0.16,0.088),0.42 + layer*0.20 + n*0.27);
	vec3 road = mix(vec3(0.27,0.133,0.076),vec3(0.44,0.239,0.139),n*0.72);
	ALBEDO = mix(mix(soil,basalt,cliff),road,COLOR.r*0.90) * (1.0 + grain*0.23);
	ROUGHNESS = 0.92 - (n*0.10);
}
