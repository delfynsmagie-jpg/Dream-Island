class_name PisteEtincelle
extends LieuCircuit
## La piste des rollers, au coucher du soleil : la première du Circuit Étincelle.

const ACCUEIL := Vector3(-5.0, 0, -11.3)
const PODIUM := Vector3(0, 0, -13.2)


static func data() -> Dictionary:
	return Circuit.of("piste").d


static func length() -> float:
	return Circuit.of("piste").long


static func at(s: float, u: float, lift := 0.0) -> Vector3:
	return Circuit.of("piste").at(s, u, lift)


static func heading(s: float) -> float:
	return Circuit.of("piste").heading(s)


static func bend(s: float) -> float:
	return Circuit.of("piste").bend(s)


func mood() -> Dictionary:
	return {"ciel": Color("#d9b8e8"), "sol": Color("#a88cc0"), "bord": Color("#ffc9a0"), "soleil": Color("#ffd2a6"), "force": 0.86, "fond": Color("#f7a8a0"),
		"dir": Vector3(-0.46, 0.62, -0.42), "brume": [46.0, 128.0, Color("#eda5bd"), 0.80]}


func heavens() -> Dictionary:
	return {"zenith": Color("#5b5bc0"), "horizon": Color("#ffb39a"), "lueur": Color(1.0, 0.72, 0.42, 1.0), "nuage_clair": Color("#ffd9cf"), "nuage_ombre": Color("#c58fc4"),
		"soleil_dir": Vector3(-0.30, 0.10, -0.95).normalized(), "lune_dir": Vector3(0.4, 0.55, 0.6).normalized(), "etoiles": 0.35, "couverture": 0.62}


func asphalt() -> Dictionary:
	return {"fonce": Color(0.6763, 0.6221, 0.8489), "clair": Color(0.7118, 0.6538, 0.8782), "pointille": Color(0.9063, 0.8756, 0.9822), "bord": Color(1.0, 0.9547, 0.8095), "paillettes": 1.0, "grain": 0.0}


func furniture() -> Array:
	return [["fontaine", 6.9, -3.6, 0, 2], ["banc", -6.7, -4.4, 90, 1], ["banc", -3.2, 1.0, 180, 1], ["banc", 3.2, 1.0, 180, 1],
		["reverbere", -8.2, -8.4, 0, 1], ["reverbere", 8.2, -8.4, 0, 1], ["reverbere", -5.6, 1.4, 0, 1], ["reverbere", 5.6, 1.4, 0, 1]]


func pieces() -> Array:
	return ["decor_on", "decor_en", "decor_os", "decor_es"]


func paints() -> Array:
	var orange := {"teinte_a": Color("#ff8d78"), "teinte_b": Color("#6cc9ad"), "teinte_c": Color("#ffd166")}
	return [orange, {"teinte_a": Color("#7fb9f0"), "teinte_b": Color("#f3e2ff"), "teinte_c": Color("#ffd166")}, orange]


func lamp_height() -> float:
	return 4.50


func more() -> void:
	for k in 5:
		balloon(Vector3([-34.0, 38.0, -58.0, 14.0, 60.0][k], [17.0, 21.0, 27.0, 26.0, 15.0][k], [-50.0, -46.0, -14.0, -72.0, -20.0][k]),
			[1.3, 1.1, 1.7, 1.5, 1.2][k], k * 1.1, Color(["#ff7fa8", "#6fe3f0", "#ffc45e", "#b69cf5", "#7fd9b4"][k]))
