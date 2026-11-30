// Vefects - SH_Vefects_VFX_Invisible_01_URP (Unity URP Unlit, Amplify Shader Editor), Forward pass.
// Invisibility cloak: the surface draws the opaque scene behind it (URP Opaque Texture = Godot screen texture, both
// captured after the opaque pass), shifted on screen so the silhouette refracts what is behind it:
//  - a fresnel term (opacity min..max) shifts the scene diagonally (the same value on both screen axes), more at
//    grazing angles;
//  - a panned noise (its UV optionally warped by a second noise) splits the red and blue channels apart along the
//    screen diagonal (chromatic aberration);
//  - the unshifted scene tinted by a panned two color mask (custom color 01 / 02) is added on top.
// invisibility_overall blends from the plain scene (0, the surface cannot be seen at all) to the full effect (1).
// The surface is opaque in practice: the graph outputs alpha 1 through an alpha blended state.
// The URP asset of the pack (PC) downsamples the Opaque Texture 2x (bilinear): vfx_scene_color() reproduces it.
// Vertex data: TEXCOORD0.xy = UV, world normal (fresnel).
// Render state (blend / cull) is set by the variant .gdshader files that include this one.

/** 0 = fully invisible (the scene behind, untouched), 1 = full cloak effect. */
uniform float invisibility_overall : hint_range(0.0, 1.0) = 1.0;

group_uniforms Chromatic_Aberration;
uniform sampler2D chromatic_aberration_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 chromatic_aberration_texture_sampling = ivec3(0, 0, 1);
/** Channel selector of the aberration noise (dot product with the texture sample). */
uniform vec4 chromatic_aberration_noise_channel = vec4(1.0, 0.0, 0.0, 0.0);
/** UV scale (xy). */
uniform vec4 chromatic_aberration_uvs = vec4(0.0, 0.0, 0.0, 0.0);
/** UV pan speed (xy). */
uniform vec4 chromatic_aberration_uvp = vec4(0.0, 0.0, 0.0, 0.0);
uniform float chromatic_aberration_intensity_overall : hint_range(0.0, 1.0) = 1.0;
group_uniforms;

group_uniforms Distort_Noise;
uniform sampler2D distort_noise : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform ivec3 distort_noise_sampling = ivec3(0, 0, 1);
/** Screen distance between the red and blue channels (times the aberration noise). */
uniform float chromatic_aberration_distort_amount = 0.1;
/** UV scale (xy) of the noise that warps the aberration noise UV. */
uniform vec4 chromatic_aberration_distort_uvs = vec4(0.0, 0.0, 0.0, 0.0);
/** UV pan speed (xy) of the noise that warps the aberration noise UV. */
uniform vec4 chromatic_aberration_distort_uvp = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 chromatic_aberration_distort_noise_channel = vec4(0.0, 1.0, 0.0, 0.0);
/** How much the warp noise moves the aberration noise UV. */
uniform float chromatic_aberration_distort_noise_intensity = 0.0;
group_uniforms;

group_uniforms Color_Mask;
uniform sampler2D color_mask_texture : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 color_mask_noise_channel = vec4(1.0, 0.0, 0.0, 0.0);
uniform ivec3 color_mask_texture_sampling = ivec3(0, 0, 1);
/** UV scale (xy). */
uniform vec4 color_mask_uvs = vec4(0.0, 0.0, 0.0, 0.0);
/** UV pan speed (xy). */
uniform vec4 color_mask_uvp = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 custom_color01 : source_color = vec4(0.2327043, 0.7871635, 1.0, 0.0);
uniform vec4 custom_color02 : source_color = vec4(0.2327043, 0.7871635, 1.0, 0.0);
/** Channel selector of the noise (distort_noise) that warps the color mask UV. */
uniform vec4 color_distort_noise_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform float color_distort_noise_multiply = 0.0;
/** UV scale (xy) of the color mask warp noise. */
uniform vec4 color_distort_uvs = vec4(0.0, 0.0, 0.0, 0.0);
/** UV pan speed (xy) of the color mask warp noise. */
uniform vec4 color_distort_uvp = vec4(0.0, 0.0, 0.0, 0.0);
group_uniforms;

group_uniforms Fresnel_Opacity;
uniform float opacity_fresnel_scale = 1.0;
uniform float opacity_fresnel_power = 1.0;
uniform float opacity_fresnel_bias = 0.0;
/** Screen shift of the refracted scene facing the camera. */
uniform float opacity_min = 0.0;
/** Screen shift of the refracted scene at grazing angles. */
uniform float opacity_max = 1.0;
group_uniforms;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
/** URP Opaque Downsampling of the original project: 1 = none, 2 = 2x bilinear. */
const int OPAQUE_DOWNSAMPLING = 2;

// The graph never reads the scene depth.
#define VFX_NO_SCENE_DEPTH
#include "res://Vefects/Invisible VFX/Shared/Shaders/VFX_Unity_Common.gdshaderinc"

/** The scene behind the surface at a Unity screen UV (origin bottom-left), like URP's Opaque Texture: with 2x
 *  downsampling every half resolution texel is the mean of a 2x2 block of the screen, then sampled bilinearly
 *  (clamped to the edge, like the URP sampler). */
vec3 vfx_scene_color(vec2 unity_uv) {
	vec2 uv = vec2(unity_uv.x, 1.0 - unity_uv.y);
	if (OPAQUE_DOWNSAMPLING <= 1) {
		return textureLod(screen_texture, uv, 0.0).rgb;
	}
	vec2 full = vec2(textureSize(screen_texture, 0));
	vec2 half_size = max(floor(full * 0.5), vec2(1.0));
	vec2 p = clamp(uv, 0.0, 1.0) * half_size - 0.5;
	vec2 i0 = floor(p);
	vec2 fr = p - i0;
	vec2 i1 = min(i0 + 1.0, half_size - 1.0);
	i0 = max(i0, vec2(0.0));
	// Half resolution texel (i, j) = bilinear fetch at the centre of its 2x2 full resolution block.
	vec3 c00 = textureLod(screen_texture, (2.0 * vec2(i0.x, i0.y) + 1.0) / full, 0.0).rgb;
	vec3 c10 = textureLod(screen_texture, (2.0 * vec2(i1.x, i0.y) + 1.0) / full, 0.0).rgb;
	vec3 c01 = textureLod(screen_texture, (2.0 * vec2(i0.x, i1.y) + 1.0) / full, 0.0).rgb;
	vec3 c11 = textureLod(screen_texture, (2.0 * vec2(i1.x, i1.y) + 1.0) / full, 0.0).rgb;
	return mix(mix(c00, c10, fr.x), mix(c01, c11, fr.x), fr.y);
}

void fragment() {
	// Amplify grab screen position: on URP it equals the normalized screen position (Unity convention).
	vec2 grab_uv = vfx_screen_uv(SCREEN_UV);
	vec2 uv = vfx_tc0.xy;
	vec3 scene = vfx_scene_color(grab_uv);

	// Two color tint: a panned mask (its UV warped by the distort noise) blends custom color 01 -> 02.
	vec2 color_warp_uv = TIME * color_distort_uvp.xy + uv * color_distort_uvs.xy;
	float color_warp = dot(vfx_sample(distort_noise, color_warp_uv, distort_noise_sampling), color_distort_noise_channel);
	vec2 color_mask_uv = (TIME * color_mask_uvp.xy + uv * color_mask_uvs.xy) + clamp(color_warp, 0.0, 1.0) * color_distort_noise_multiply;
	float color_mask = dot(vfx_sample(color_mask_texture, color_mask_uv, color_mask_texture_sampling), color_mask_noise_channel);
	vec4 custom_color = mix(custom_color01, custom_color02, clamp(color_mask, 0.0, 1.0));

	// Chromatic aberration offset: a panned noise (its UV warped by the distort noise) times the amount.
	vec2 aberration_warp_uv = TIME * chromatic_aberration_distort_uvp.xy + uv * chromatic_aberration_distort_uvs.xy;
	float aberration_warp = dot(vfx_sample(distort_noise, aberration_warp_uv, distort_noise_sampling), chromatic_aberration_distort_noise_channel);
	vec2 aberration_uv = (TIME * chromatic_aberration_uvp.xy + uv * chromatic_aberration_uvs.xy) + clamp(aberration_warp, 0.0, 1.0) * chromatic_aberration_distort_noise_intensity;
	float aberration_noise = dot(vfx_sample(chromatic_aberration_texture, aberration_uv, chromatic_aberration_texture_sampling), chromatic_aberration_noise_channel);
	float aberration = clamp(clamp(aberration_noise, 0.0, 1.0) * chromatic_aberration_distort_amount, 0.0, 1.0);

	// Fresnel (Amplify Fresnel node, world normal / view direction) -> screen shift of the refracted scene.
	vec3 normal = normalize(vfx_world_normal);
	vec3 camera_pos = vfx_to_unity(INV_VIEW_MATRIX[3].xyz);
	vec3 view_dir = normalize(camera_pos - vfx_world_pos);
	float fresnel = opacity_fresnel_bias + opacity_fresnel_scale * pow(max(1.0 - dot(normal, view_dir), 0.0001), opacity_fresnel_power);
	float shift = clamp(mix(opacity_min, opacity_max, fresnel), 0.0, 1.0);

	// The refracted scene, red and blue channels pulled apart along the screen diagonal.
	vec3 refracted = vec3(
			vfx_scene_color((grab_uv + aberration) + shift).r,
			vfx_scene_color(grab_uv + shift).g,
			vfx_scene_color((grab_uv - vec2(aberration)) + shift).b);

	vec3 cloak = scene * custom_color.rgb + refracted * chromatic_aberration_intensity_overall;
	vec3 color = mix(scene, cloak, invisibility_overall);
	VFX_OUTPUT(color, 1.0);
}
