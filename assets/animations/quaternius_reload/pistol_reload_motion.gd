extends RefCounted
## Pistol_Reload — rotação relativa do punho direito, extraída do GLB CC0 de
## Quaternius. Ver ATTRIBUTION.md para fonte, rig e reprodução.

const ROTATION_SAMPLES: Array[Vector3] = [
	Vector3(0.00, 0.00, 0.00),
	Vector3(-2.15, 0.07, 1.00),
	Vector3(-7.64, 0.38, 3.65),
	Vector3(-15.14, 1.10, 7.53),
	Vector3(-23.29, 2.42, 12.17),
	Vector3(-30.74, 4.52, 17.21),
	Vector3(-36.20, 7.58, 22.34),
	Vector3(-38.13, 11.76, 27.91),
	Vector3(-36.07, 16.65, 34.41),
	Vector3(-31.55, 21.48, 41.09),
	Vector3(-26.41, 25.49, 47.15),
	Vector3(-22.46, 28.33, 52.10),
	Vector3(-20.91, 30.01, 54.91),
	Vector3(-20.84, 30.99, 56.15),
	Vector3(-22.43, 29.82, 57.99),
	Vector3(-22.11, 29.95, 57.92),
	Vector3(-21.61, 30.28, 57.74),
	Vector3(-21.29, 30.35, 56.94),
	Vector3(-19.63, 26.91, 50.89),
	Vector3(-15.81, 19.95, 38.82),
	Vector3(-10.29, 12.10, 23.82),
	Vector3(-4.57, 5.54, 10.26),
	Vector3(-1.21, 1.38, 2.90),
	Vector3(-0.12, 0.02, 0.40),
	Vector3(-0.00, -0.00, -0.00),
]


static func sample(progress: float) -> Vector3:
	var at := clampf(progress, 0.0, 1.0) * (ROTATION_SAMPLES.size() - 1)
	var index := mini(floori(at), ROTATION_SAMPLES.size() - 2)
	return ROTATION_SAMPLES[index].lerp(ROTATION_SAMPLES[index + 1], at - index)
