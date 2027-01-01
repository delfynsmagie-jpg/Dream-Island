class_name JeuPlace
extends PartieRecre
## Un jeu en plein air, avec des habitants : celui qui mène les fait bouger et dit où ils sont, les autres téléphones les suivent.

var _tell := 0.0


# --- à plusieurs ------------------------------------------------------------------------------------------------------------------------

func _spread(delta: float, every := 0.17) -> bool:
	## Il est temps de dire aux autres où sont les habitants.
	if alone() or not boss:
		return false
	_tell -= delta
	if _tell > 0.0:
		return false
	_tell = every
	var b := PackedByteArray()
	b.resize(pals.size() * 4)
	for k in pals.size():
		b.encode_s16(k * 4, roundi(pals[k].at.x * 100.0))
		b.encode_s16(k * 4 + 2, roundi(pals[k].at.y * 100.0))
	recess.tell({"e": "suite", "t": snappedf(t, 0.1), "b": b})
	return true


func _follow_boss(d: Dictionary) -> void:
	var at := Protocole.real(d.get("t"), 0.0, limit)
	t = at if absf(at - t) > 0.6 else lerpf(t, at, 0.2)      # en douceur : l'heure ne saute pas à chaque message
	var b: Variant = d.get("b")
	if b is PackedByteArray and b.size() == pals.size() * 4:
		for k in pals.size():
			pals[k].job["p"] = Vector2(b.decode_s16(k * 4) / 100.0, b.decode_s16(k * 4 + 2) / 100.0)


func _drift(delta: float) -> void:
	for c in pals:
		c.follow(c.job.get("p", c.at), delta)


func _apart(delta: float) -> void:
	## Les habitants ne se marchent pas dessus.
	for a in pals.size():
		for b in range(a + 1, pals.size()):
			var d := pals[a].at - pals[b].at
			var l := d.length()
			if l < 0.62 and l > 0.01:
				var push := d / l * (0.62 - l) * minf(1.0, delta * 6.0)
				pals[a].at = main.walk.slide(pals[a].at, push, Copain.LARGE)
				pals[b].at = main.walk.slide(pals[b].at, -push, Copain.LARGE)
