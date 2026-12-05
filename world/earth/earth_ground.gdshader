shader_type spatial;

varying vec3 world_position;
varying vec3 world_normal;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float field(vec2 p) {
    vec2 c = floor(p);
    vec2 f = fract(p);
    f = f*f*(3.0 - 2.0*f);
    return mix(mix(hash(c), hash(c + vec2(1, 0)), f.x),
        mix(hash(c + vec2(0, 1)), hash(c + vec2(1, 1)), f.x), f.y);
}

void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
    vec2 p = world_position.xz;
    float f = field(p * 0.16) * 0.65 + field(p * 0.58) * 0.35;
    float speckle = field(p * 10.0);
    float boreal = smoothstep(-75.0, 70.0, p.y);
    vec3 moss = mix(vec3(0.18, 0.22, 0.10), vec3(0.10, 0.22, 0.095), boreal);
    vec3 soil = mix(vec3(0.27, 0.24, 0.20), vec3(0.22, 0.15, 0.10), boreal);
    vec3 granite = mix(vec3(0.28, 0.30, 0.29), vec3(0.37, 0.39, 0.36), f);
    float stone = 1.0 - smoothstep(0.48, 0.78, world_normal.y);
    float moor = 0.43 + 0.08 * (1.0 - boreal);
    vec3 color = mix(soil, moss, smoothstep(moor - 0.19, moor + 0.19, f));
    ALBEDO = mix(color, granite, stone) * mix(0.76, 1.14, speckle);
    ROUGHNESS = 0.94;
}
