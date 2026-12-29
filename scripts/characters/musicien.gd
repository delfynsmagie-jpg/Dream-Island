class_name Musicien
extends RefCounted
## Jouer d'un instrument : les gestes, et ce que l'on tient. Ni les uns ni les autres ne sont rangés dans chaque personnage :
## on les apprend à celui qui monte sur scène, joueur, ami ou habitant (tools/art/groupe.py).

const PISTES := ["batterie", "basse", "guitare", "clavier", "flute"]
const NOMS := {"batterie": "Batterie", "basse": "Basse", "guitare": "Guitare", "clavier": "Clavier", "flute": "Flûte"}
const GESTES := ["guitare", "clavier", "batterie"]
## instrument -> [geste, ce que l'on tient]. Le clavier et la batterie attendent sur la scène.
const JEU := {"batterie": ["batterie", "baguettes"], "basse": ["guitare", "basse"], "guitare": ["guitare", "guitare"], "clavier": ["clavier", ""], "flute": ["flute", "flute"]}
const TENUS := ["guitare", "basse", "flute", "baguettes"]

static var _book := {}


static func of(pose: String, tool: String) -> String:
	## L'instrument de quelqu'un que l'on voit jouer, ou « ».
	for p: String in PISTES:
		if JEU[p][0] == pose and JEU[p][1] == tool:
			return p
	return ""


static func teach(rig: CharacterRig) -> void:
	## Ajoute les gestes à ce personnage. Tous ceux qui ont le même corps les apprennent en même temps.
	if rig.anim == null or rig.anim.has_animation(GESTES[0]) or not rig.anim.has_animation("idle"):
		return
	if _book.is_empty():
		_book = Db.read_json("res://data/anims_groupe.json")
	var idle := rig.anim.get_animation("idle")
	var root := ""
	for k in idle.get_track_count():
		var p := String(idle.track_get_path(k))
		if p.contains(":"):
			root = p.get_slice(":", 0)
			break
	var lib := rig.anim.get_animation_library("")
	for n: String in _book:
		var d: Dictionary = _book[n]
		var a := Animation.new()
		a.length = float(d.duree)
		a.loop_mode = Animation.LOOP_LINEAR
		for b: String in d.os:
			if rig.skeleton.find_bone(b) < 0:
				continue
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, "%s:%s" % [root, b])
			var l: Array = d.os[b]
			for i in l.size():
				a.rotation_track_insert_key(t, a.length * i / (l.size() - 1), Quaternion(l[i][0], l[i][1], l[i][2], l[i][3]).normalized())
		var hips := rig.skeleton.find_bone("Hips")
		var rest := rig.skeleton.get_bone_rest(hips).origin
		var h := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(h, "%s:Hips" % root)
		for i: int in d.hanches.size():
			a.position_track_insert_key(h, a.length * i / (d.hanches.size() - 1), rest + Vector3(d.hanches[i][0], d.hanches[i][1], d.hanches[i][2]))
		lib.add_animation(n, a)


static func equip(rig: CharacterRig, what: String) -> void:
	## Met l'instrument dans ses mains, ou le range (« »).
	for n in rig.skeleton.get_children():
		if n.has_meta("instrument"):
			n.visible = false
			n.queue_free()
	match what:
		"guitare", "basse":
			_hang(rig, "Chest", what, Transform3D(Basis.from_euler(Vector3(deg_to_rad(-6), deg_to_rad(-8), deg_to_rad(20))), Vector3(-0.035, -0.115, 0.175)))
		"flute":
			_hang(rig, "Head", "flute", Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(6), deg_to_rad(-6))), Vector3(0.0, 0.10, 0.27)))
		"baguettes":
			for s: String in ["LeftHand", "RightHand"]:
				_hang(rig, s, "baguette", Transform3D(Basis.from_euler(Vector3(deg_to_rad(138), 0, 0)), Vector3(0, -0.02, -0.03)))


static func _hang(rig: CharacterRig, bone: String, piece: String, at: Transform3D) -> void:
	var a := BoneAttachment3D.new()
	a.set_meta("instrument", piece)
	rig.skeleton.add_child(a)
	a.bone_name = bone
	var m := MeshInstance3D.new()
	m.mesh = Modeles.mesh("groupe", piece)
	m.material_override = Modeles.objet()
	m.layers = 1 | 4
	m.transform = at
	a.add_child(m)


static func play(rig: CharacterRig, what: String, speed := 1.0) -> void:
	## Se met à jouer : geste et instrument.
	var j: Array = JEU[what]
	teach(rig)
	rig.hold_tool(j[1])
	rig.play_loop(j[0], 0.25, speed)
