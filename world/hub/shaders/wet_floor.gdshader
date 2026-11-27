shader_type spatial;
// Piso escuro e molhado da praça. Texturas PBR do kit (projeção no plano XZ do
// mundo), escurecidas; a máscara de poças (tools/generate_hub_textures.py) deixa
// o piso quase espelhado nas poças (rugosidade baixa, normal lisa). O reflexo vem
// da sonda de reflexo estática da cena e do céu: nada de SSR (caro no celular).

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D puddle_mask : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.32, 0.34, 0.4);
uniform float tile_meters = 3.0;
uniform float puddle_meters = 14.0;
uniform float dry_roughness = 0.55;
uniform float wet_roughness = 0.06;
uniform float metallic_amount = 0.35;
uniform float wet_darken = 0.55;
uniform float min_wetness = 0.25;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz / tile_meters;
	vec3 base = texture(albedo_texture, uv).rgb * tint;
	vec3 orm = texture(orm_texture, uv).rgb;
	float wet = max(texture(puddle_mask, world_pos.xz / puddle_meters).r, min_wetness);
	ALBEDO = base * mix(1.0, wet_darken, wet);
	ROUGHNESS = mix(clamp(orm.g * dry_roughness * 1.4, 0.0, 1.0), wet_roughness, wet);
	METALLIC = metallic_amount * orm.b + wet * 0.15;
	AO = orm.r;
	NORMAL_MAP = mix(texture(normal_texture, uv).rgb, vec3(0.5, 0.5, 1.0), wet * 0.85);
	SPECULAR = 0.6;
}
