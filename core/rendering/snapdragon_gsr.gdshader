shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Snapdragon GSR 1 spatial shader, RGB / green-as-luma configuration.
// Copyright (c) 2025, Qualcomm Innovation Center, Inc. All rights reserved.
// SPDX-License-Identifier: BSD-3-Clause
// Godot port: ViewportTexture input, guarded finite weights, actual image size.
// Original: SnapdragonGameStudios/snapdragon-gsr, GLSL blob 7074999ee7cba4989fb807b805c104620166e991.
// Full license in res://assets/thirdparty/snapdragon_gsr/LICENSE.txt.

uniform sampler2D scene_frame : filter_linear, repeat_disable;
uniform float edge_threshold = 0.031372549;
uniform float edge_sharpness = 1.9;

float lanczos2_fast(float x) {
	float a = x - 4.0;
	float b = x * a - a;
	return b * a * a;
}

vec2 tap_weight(vec2 offset, float luma_delta, float contrast) {
	float x = dot(offset, offset) * 0.55 + clamp(abs(luma_delta) * contrast, 0.0, 1.0);
	float w = lanczos2_fast(x);
	return vec2(w, w * luma_delta);
}

float texel_green(ivec2 p, ivec2 mx) {
	return texelFetch(scene_frame, clamp(p, ivec2(0), mx), 0).g;
}

// Godot's Compatibility backend rejects textureGather. The original
// gather order is reproduced with integer, edge-clamped texels.
vec4 gather_green(ivec2 origin, ivec2 bounds) {
	ivec2 p = origin - ivec2(1);
	return vec4(texel_green(p + ivec2(0, 1), bounds),
		texel_green(p + ivec2(1, 1), bounds),
		texel_green(p + ivec2(1, 0), bounds), texel_green(p, bounds));
}

void fragment() {
	ivec2 resolution = textureSize(scene_frame, 0);
	ivec2 bounds = resolution - ivec2(1);
	highp vec2 size = vec2(resolution);
	vec3 color = textureLod(scene_frame, UV, 0.0).rgb;
	highp vec2 img = UV * size + vec2(-0.5, 0.5);
	highp vec2 base = floor(img);
	// Explicit green component, as in the Qualcomm RGB formulation.
	vec2 fraction = img - base;
	ivec2 xy = ivec2(base);
	vec4 left = gather_green(xy, bounds);
	float edge = abs(left.z - left.y) + abs(color.g - left.y) + abs(color.g - left.z);
	if (edge > edge_threshold) {
		xy.x += 1;
		vec4 right = gather_green(xy + ivec2(1, 0), bounds);
		vec4 t;
		t.xy = gather_green(xy - ivec2(0, 1), bounds).wz;
		t.zw = gather_green(xy + ivec2(0, 1), bounds).yx;
		float mean = dot(vec4(left.yz, right.xw), vec4(0.25));
		left -= vec4(mean);
		right -= vec4(mean);
		t -= vec4(mean);
		float spread = dot(abs(left) + abs(right) + abs(t), vec4(1.0));
		float variance = 2.181818 / max(spread, 0.0001);
		vec2 v = tap_weight(fraction + vec2(0.0, 1.0), t.x, variance);
		v += tap_weight(fraction + vec2(-1.0, 1.0), t.y, variance);
		v += tap_weight(fraction + vec2(-1.0, -2.0), t.z, variance);
		v += tap_weight(fraction + vec2(0.0, -2.0), t.w, variance);
		v += tap_weight(fraction + vec2(1.0, -1.0), left.x, variance);
		v += tap_weight(fraction + vec2(0.0, -1.0), left.y, variance);
		v += tap_weight(fraction, left.z, variance);
		v += tap_weight(fraction + vec2(1.0, 0.0), left.w, variance);
		v += tap_weight(fraction + vec2(-1.0, -1.0), right.x, variance);
		v += tap_weight(fraction + vec2(-2.0, -1.0), right.y, variance);
		v += tap_weight(fraction + vec2(-2.0, 0.0), right.z, variance);
		v += tap_weight(fraction + vec2(-1.0, 0.0), right.w, variance);
		float center = color.g - mean;
		if (abs(v.x) > 0.0001) {
			float hi = max(max(left.y, left.z), max(right.x, right.w));
			float lo = min(min(left.y, left.z), min(right.x, right.w));
			float resolved = clamp(edge_sharpness * v.y / v.x, lo, hi);
			color = clamp(color + vec3(clamp(resolved - center, -0.09, 0.09)), vec3(0.0), vec3(1.0));
		}
	}
	COLOR = vec4(color, 1.0);
}
