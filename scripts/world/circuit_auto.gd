class_name CircuitAuto
extends LieuCircuit
## Le circuit des voitures : au bord de la mer, en plein soleil, avec ses palmiers et son phare.

var _sails: Array[Node3D] = []


func sort() -> String:
	return "voiture"


func file() -> String:
	return "circuit_auto"


func team() -> Array:
	return ["klaxon", "cambouis"]


func mood() -> Dictionary:
	return {"ciel": Color("#cfe6fb"), "sol": Color("#a9c98f"), "bord": Color("#fff2d6"), "soleil": Color("#fff3d8"), "force": 1.02, "fond": Color("#bfe6f4"),
		"dir": Vector3(0.42, 0.78, -0.34), "brume": [70.0, 190.0, Color("#cdeaf6"), 0.70]}


func heavens() -> Dictionary:
	return {"zenith": Color("#4f9fe6"), "horizon": Color("#d6f1fb"), "lueur": Color(1.0, 0.95, 0.82, 1.0), "nuage_clair": Color("#ffffff"), "nuage_ombre": Color("#b9d4ec"),
		"soleil_dir": Vector3(0.42, 0.62, -0.60).normalized(), "lune_dir": Vector3(-0.4, -0.55, 0.6).normalized(), "etoiles": 0.0, "couverture": 0.46}


func asphalt() -> Dictionary:
	return {"fonce": Color("#6f7a90"), "clair": Color("#7a859b"), "pointille": Color("#f4f6fb"), "bord": Color("#ffffff"), "paillettes": 0.0, "grain": 1.0}


func furniture() -> Array:
	var z := float(Circuit.of(file()).d.place[1]) + 6.0
	return [["fontaine", 6.9, z - 3.6, 0, 2], ["banc", -6.7, z - 4.4, 90, 0], ["banc", -3.2, z + 1.0, 180, 0], ["banc", 3.2, z + 1.0, 180, 0],
		["parasol_plage", -8.0, z - 8.2, 0, 0], ["parasol_plage", 8.2, z - 8.2, 0, 1], ["reverbere", -5.6, z + 1.4, 0, 0], ["reverbere", 5.6, z + 1.4, 0, 0]].filter(func(f: Array) -> bool: return Db.items.has(f[0]))


func pieces() -> Array:
	return ["decor_on", "decor_mn", "decor_en", "decor_os", "decor_ms", "decor_es"]


func paints() -> Array:
	return [{"teinte_a": Color("#f2564e"), "teinte_b": Color("#ffffff"), "teinte_c": Color("#ffc23d")}, {"teinte_a": Color("#3f8fe0"), "teinte_b": Color("#e6f2fd"), "teinte_c": Color("#ffc23d")},
		{"teinte_a": Color("#f2564e"), "teinte_b": Color("#3f8fe0"), "teinte_c": Color("#ffc23d")}]


func more() -> void:
	for k in 5:
		balloon(Vector3([-46.0, 40.0, -78.0, 16.0, 84.0][k], [22.0, 27.0, 34.0, 33.0, 24.0][k], [-60.0, -66.0, -20.0, -92.0, 8.0][k]),
			[1.5, 1.4, 1.9, 1.7, 1.6][k], k * 1.1, Color(["#f2564e", "#3f8fe0", "#ffc23d", "#63c08a", "#ff9ec0"][k]))
	for k in 5:
		var v := show_mesh(file(), "voilier", Vector3([-52.0, -20.0, 12.0, 46.0, 74.0][k], -2.45, [98.0, 112.0, 94.0, 116.0, 92.0][k]), k * 1.3, {}, false)
		v.scale = Vector3.ONE * 1.5
		_sails.append(v)


func _process(delta: float) -> void:
	super(delta)
	for k in _sails.size():
		_sails[k].position.x += delta * [0.7, -0.5, 0.6, -0.8, 0.5][k]
		if absf(_sails[k].position.x) > 96.0:
			_sails[k].position.x = -signf(_sails[k].position.x) * 95.0
		_sails[k].rotation.y = 0.0 if [1, -1, 1, -1, 1][k] > 0 else PI
		_sails[k].rotation.z = sin(_t * 0.9 + k) * 0.05
