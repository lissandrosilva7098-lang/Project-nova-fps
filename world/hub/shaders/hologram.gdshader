shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Esfera/anéis holográficos: grade de latitude/longitude, linhas de varredura,
// borda luminosa (fresnel) e pulso. Aditivo e sem luz: custo baixo.

uniform vec3 color : source_color = vec3(0.35, 0.65, 1.0);
uniform float energy = 1.6;
uniform float grid_lines = 14.0;
uniform float scan_speed = 0.6;
uniform float rim_power = 2.2;
uniform float base_alpha = 0.08;
/// 1 = esfera (grade lat/long); 0 = anel (faixas ao longo do UV).
uniform float sphere_mode = 1.0;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 p = normalize(local_pos);
	float lon = atan(p.x, p.z) / 6.2831853;
	float lat = asin(clamp(p.y, -1.0, 1.0)) / 3.1415927;
	float g;
	if (sphere_mode > 0.5) {
		vec2 cells = vec2(lon * grid_lines * 2.0 + TIME * 0.05, lat * grid_lines);
		vec2 f = abs(fract(cells) - 0.5);
		g = smoothstep(0.46, 0.5, max(f.x, f.y));
	} else {
		g = smoothstep(0.4, 0.5, abs(fract(UV.x * grid_lines - TIME * 0.3) - 0.5));
	}
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), rim_power);
	float scan = smoothstep(0.92, 1.0, sin(local_pos.y * 6.0 - TIME * scan_speed * 6.0) * 0.5 + 0.5);
	float pulse = 0.85 + 0.15 * sin(TIME * 1.7);
	float a = base_alpha + g * 0.55 + fres * 0.9 + scan * 0.25;
	ALBEDO = color * energy * a * pulse;
}
