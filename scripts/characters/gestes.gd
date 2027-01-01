class_name Gestes
extends RefCounted
## Les mouvements de la 0.25 (tools/art/mouvements.py) : à deux, sur le toboggan, sous un parachute, à cheval, devant une borne… Ils ne sont
## pas rangés dans chaque personnage : on les apprend à celui qui en a besoin, joueur, ami ou habitant.

const TOUS := ["tape", "calin", "duo_danse", "glisse", "parachute", "cheval", "galop", "borne", "tir", "planche", "cuisine", "hourra", "equilibre", "patine"]

static var _book := {}


static func teach(rig: CharacterRig) -> void:
	if rig.anim == null or rig.anim.has_animation(TOUS[0]) or not rig.anim.has_animation("idle"):
		return
	if _book.is_empty():
		_book = Db.read_json("res://data/anims_plus.json")
	var idle := rig.anim.get_animation("idle")
	var root := ""
	for k in idle.get_track_count():
		var p := String(idle.track_get_path(k))
		if p.contains(":"):
			root = p.get_slice(":", 0)
			break
	var lib := rig.anim.get_animation_library("")
	var hips := rig.skeleton.find_bone("Hips")
	var rest := rig.skeleton.get_bone_rest(hips).origin
	for n: String in _book:
		if lib.has_animation(n):
			continue
		var d: Dictionary = _book[n]
		var a := Animation.new()
		a.length = float(d.duree)
		a.loop_mode = Animation.LOOP_LINEAR if int(d.boucle) == 1 else Animation.LOOP_NONE
		for b: String in d.os:
			if rig.skeleton.find_bone(b) < 0:
				continue
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, "%s:%s" % [root, b])
			var l: Array = d.os[b]
			for i in l.size():
				a.rotation_track_insert_key(t, a.length * i / (l.size() - 1), Quaternion(l[i][0], l[i][1], l[i][2], l[i][3]).normalized())
		var h := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(h, "%s:Hips" % root)
		for i: int in d.hanches.size():
			a.position_track_insert_key(h, a.length * i / (d.hanches.size() - 1), rest + Vector3(d.hanches[i][0], d.hanches[i][1], d.hanches[i][2]))
		lib.add_animation(n, a)
