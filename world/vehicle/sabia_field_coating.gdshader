shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Retains the underlying forged geometry; the localized UV mask adds wear only
// around actual armor edges and the same object-space scale works for all panels.
uniform sampler2D paint_grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 powder : source_color = vec4(0.37, 0.43, 0.44, 1.0);
uniform vec4 worn_alloy : source_color = vec4(0.49, 0.54, 0.53, 1.0);
uniform float grit_amount : hint_range(0.0, 1.0) = 0.56;
uniform float finish_roughness : hint_range(0.0, 1.0) = 0.53;
varying vec3 body_pos;
varying vec3 body_normal;

float grain_hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1099, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float grain_noise(vec2 coords) {
	vec2 cell = floor(coords);
	vec2 t = fract(coords);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(grain_hash(cell), grain_hash(cell + vec2(1.0, 0.0)), t.x),
		mix(grain_hash(cell + vec2(0.0, 1.0)), grain_hash(cell + vec2(1.0, 1.0)), t.x), t.y);
}

void vertex() {
	body_pos = VERTEX;
	body_normal = NORMAL;
}

void fragment() {
	vec3 blend = pow(abs(normalize(body_normal)), vec3(3.0));
	blend /= max(0.001, (blend.x + blend.y + blend.z));
	vec3 p = body_pos * 1.18;
	vec3 gr = texture(paint_grain, p.yz).rgb * blend.x
		+ texture(paint_grain, p.xz).rgb * blend.y
		+ texture(paint_grain, p.xy).rgb * blend.z;
	float grains = dot(gr, vec3(0.32, 0.50, 0.18));
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	vec2 chip_uv = UV * vec2(78.0, 134.0);
	float footprint = length(fwidth(chip_uv));
	float irregular = mix(grain_hash(floor(chip_uv)), 0.49, smoothstep(0.28, 1.48, footprint));
	float scuff = (1.0 - smoothstep(0.017, 0.083, edge))
		* smoothstep(0.31, 0.93, grains * 1.4 + irregular * 0.39);
	float lower_body = 1.0 - smoothstep(0.36, 0.82, body_pos.y);
	float dust = clamp((grains - 0.13) * grit_amount * (0.33 + lower_body), 0.0, 0.28);
	vec2 local_sweep = vec2(body_pos.x + body_pos.y * 0.33, body_pos.z + body_pos.y * 0.17);
	float rub = grain_noise(local_sweep * vec2(18.0, 3.9));
	float short_scuff = grain_noise(local_sweep * vec2(160.0, 12.0)) * grain_noise(local_sweep * 8.0);
	float brush = smoothstep(0.39, 0.71, short_scuff)
		* (1.0 - smoothstep(0.23, 1.05, length(fwidth(local_sweep * vec2(160.0, 12.0)))));
	vec3 enamel = powder.rgb * mix(0.72, 1.21, grains * 0.65 + rub * 0.35);
	enamel = mix(enamel, vec3(0.21, 0.16, 0.113), dust * 0.73);
	ALBEDO = mix(enamel, worn_alloy.rgb, max(scuff * 0.70, brush * 0.26));
	METALLIC = mix(0.31, 0.66, scuff) - dust * 0.24;
	SPECULAR = 0.36;
	ROUGHNESS = clamp(finish_roughness + (grains - 0.34) * 0.24 + dust - scuff * 0.15 - brush * 0.13, 0.32, 0.91);
}
