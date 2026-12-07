// Adapted from Binbun's Status FX Free / streaks.gdshader (CC0 1.0).
// Keep the two opposing sinusoidal layers and soft overlay; use an explicit
// phase controlled by the transition, without screen/depth texture reads.
float veil_streak_overlay(float base, float blend) {
	return mix(2.0 * base * blend, 1.0 - 2.0 * (1.0 - base) * (1.0 - blend),
		step(0.5, base));
}

float veil_streaks(float angle, float phase, float petals, float fragments) {
	float layer_a = 0.5 + 0.5 * sin(angle * petals + phase);
	float layer_b = 0.5 + 0.5 * sin(angle * fragments - phase);
	return smoothstep(0.34, 0.91, veil_streak_overlay(layer_a, layer_b));
}
