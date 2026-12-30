class_name CircuitMoto
extends LieuCircuit
## Le circuit des motos : au fond d'un canyon doré, avec ses arches de pierre, ses cactus et ses bosses.


func sort() -> String:
	return "moto"


func file() -> String:
	return "circuit_moto"


func team() -> Array:
	return ["bequille", "petarade"]


func mood() -> Dictionary:
	return {"ciel": Color("#f6dcc0"), "sol": Color("#c98a5a"), "bord": Color("#ffe0a8"), "soleil": Color("#ffe6b8"), "force": 0.98, "fond": Color("#f7d3a6"),
		"dir": Vector3(-0.50, 0.60, 0.36), "brume": [52.0, 150.0, Color("#f6cfa2"), 0.74]}


func heavens() -> Dictionary:
	return {"zenith": Color("#5fa8d8"), "horizon": Color("#ffe3b4"), "lueur": Color(1.0, 0.84, 0.55, 1.0), "nuage_clair": Color("#fff3e0"), "nuage_ombre": Color("#e6b894"),
		"soleil_dir": Vector3(-0.55, 0.34, 0.74).normalized(), "lune_dir": Vector3(0.4, -0.55, -0.6).normalized(), "etoiles": 0.0, "couverture": 0.34}


func asphalt() -> Dictionary:
	return {"fonce": Color("#c07f4e"), "clair": Color("#cb8b57"), "pointille": Color("#f2cf9a"), "bord": Color("#f7dba8"), "paillettes": 0.0, "grain": 1.0, "terre": 1.0}


func furniture() -> Array:
	var z := float(Circuit.of(file()).d.place[1]) + 6.0
	return [["feu_camp", 6.7, z - 3.4, 0, 0], ["banc", -6.7, z - 4.4, 90, 0], ["banc", -3.2, z + 1.0, 180, 0], ["banc", 3.2, z + 1.0, 180, 0],
		["reverbere", -8.2, z - 8.4, 0, 0], ["reverbere", 8.2, z - 8.4, 0, 0], ["reverbere", -5.6, z + 1.4, 0, 0], ["reverbere", 5.6, z + 1.4, 0, 0]].filter(func(f: Array) -> bool: return Db.items.has(f[0]))


func pieces() -> Array:
	return ["decor_on", "decor_en", "decor_om", "decor_em", "decor_os", "decor_es"]


func paints() -> Array:
	return [{"teinte_a": Color("#e8663f"), "teinte_b": Color("#fff1d6"), "teinte_c": Color("#ffc23d")}, {"teinte_a": Color("#3fa38e"), "teinte_b": Color("#f6dfb8"), "teinte_c": Color("#ffc23d")},
		{"teinte_a": Color("#e8663f"), "teinte_b": Color("#3fa38e"), "teinte_c": Color("#ffc23d")}]


func more() -> void:
	for k in 5:
		balloon(Vector3([-36.0, 34.0, -62.0, 12.0, 62.0][k], [22.0, 26.0, 31.0, 30.0, 23.0][k], [-52.0, -54.0, -8.0, -70.0, 10.0][k]),
			[1.3, 1.2, 1.6, 1.5, 1.3][k], k * 1.3, Color(["#e8663f", "#3fa38e", "#ffc23d", "#b69cf5", "#f2849a"][k]))
