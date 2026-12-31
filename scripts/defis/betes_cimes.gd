class_name BetesCimes
extends GardiensMarins
## Les troupes des deux donjons du bout du monde. À la Forge : braisettes, chaudrons cracheurs, chauves-souris de cendre, boulets qui roulent,
## enclumes sur pattes, et Sire Fournaise, qui fait pleuvoir des braises. Au Palais : boules de neige, lanceurs, flocons, hérissons de
## glace, morses, et le Roi Glaglagla, qui glisse d'un mur à l'autre et fait tomber ses glaçons.

const FORGE := {
	"goutte": {"pv": 1, "v": 1.75, "pts": 2, "r": 0.40, "h": 0.42, "mesh": "braisette", "file": "forge", "k": 0.95, "a": "#ffffff", "b": "#ffffff"},
	"cracheur": {"pv": 2, "v": 1.35, "pts": 4, "r": 0.46, "h": 0.46, "mesh": "chaudron", "file": "forge", "k": 1.05, "a": "#ffffff", "b": "#ffffff"},
	"chauve": {"pv": 1, "v": 2.55, "pts": 3, "r": 0.42, "h": 0.20, "mesh": "chauve", "file": "forge", "k": 1.15, "a": "#ffffff", "b": "#ffffff"},
	"piquante": {"pv": 3, "v": 1.25, "pts": 4, "r": 0.48, "h": 0.46, "mesh": "boulet", "file": "forge", "k": 1.12, "a": "#ffffff", "b": "#ffffff"},
	"dodue": {"pv": 9, "v": 0.95, "pts": 12, "r": 0.78, "h": 0.80, "mesh": "enclume", "file": "forge", "k": 1.05, "a": "#ffffff", "b": "#ffffff"},
	"baron": {"pv": 160, "v": 1.0, "pts": 90, "r": 1.20, "h": 1.45, "mesh": "fournaise", "file": "forge", "k": 0.94, "a": "#ffffff", "b": "#ffffff"},
}
const PALAIS := {
	"goutte": {"pv": 1, "v": 1.75, "pts": 2, "r": 0.40, "h": 0.40, "mesh": "boule", "file": "glacier", "k": 1.0, "a": "#ffffff", "b": "#ffffff"},
	"cracheur": {"pv": 2, "v": 1.35, "pts": 4, "r": 0.46, "h": 0.56, "mesh": "lanceur", "file": "glacier", "k": 1.0, "a": "#ffffff", "b": "#ffffff"},
	"chauve": {"pv": 1, "v": 2.4, "pts": 3, "r": 0.42, "h": 0.20, "mesh": "flocon", "file": "glacier", "k": 1.25, "a": "#ffffff", "b": "#ffffff"},
	"piquante": {"pv": 3, "v": 1.25, "pts": 4, "r": 0.48, "h": 0.46, "mesh": "herisson", "file": "glacier", "k": 1.05, "a": "#ffffff", "b": "#ffffff"},
	"dodue": {"pv": 10, "v": 0.95, "pts": 12, "r": 0.80, "h": 0.95, "mesh": "morse", "file": "glacier", "k": 1.0, "a": "#ffffff", "b": "#ffffff"},
	"baron": {"pv": 175, "v": 1.05, "pts": 90, "r": 1.22, "h": 1.40, "mesh": "glaglagla", "file": "glacier", "k": 0.96, "a": "#ffffff", "b": "#ffffff"},
}
const VAGUES_FORGE := {
	1: [["Des braisettes !", {"goutte": 5}], ["Ça descend du plafond", {"goutte": 3, "chauve": 2}]],
	2: [["Les chaudrons débordent", {"cracheur": 2, "goutte": 3}], ["Attention à tes cheveux", {"chauve": 4, "goutte": 2}], ["Encore une tournée", {"cracheur": 2, "chauve": 2, "goutte": 2}]],
	3: [["Des boulets : saute !", {"piquante": 2, "goutte": 3}], ["Gare aux jets de flammes", {"cracheur": 2, "chauve": 3}], ["Tout roule, tout brûle", {"piquante": 3, "goutte": 3}]],
	4: [["Une enclume de très mauvaise humeur", {"dodue": 1, "goutte": 3}], ["Toute la forge s'y met", {"piquante": 2, "chauve": 3, "cracheur": 1}], ["Et sa petite sœur", {"dodue": 1, "chauve": 2, "goutte": 2}]],
	5: [["Sire Fournaise !", {"baron": 1}]],
}
const VAGUES_PALAIS := {
	1: [["Des boules de neige à pattes !", {"goutte": 5}], ["Et ça voltige", {"goutte": 3, "chauve": 2}]],
	2: [["Bataille de boules de neige !", {"cracheur": 2, "goutte": 3}], ["Une averse de flocons", {"chauve": 4, "goutte": 2}], ["Deuxième mi-temps", {"cracheur": 2, "chauve": 2, "goutte": 2}]],
	3: [["Des hérissons de glace : saute !", {"piquante": 2, "goutte": 3}], ["Gare aux jets glacés", {"cracheur": 2, "chauve": 3}], ["Toute la cour glisse", {"piquante": 3, "goutte": 3}]],
	4: [["Un morse, en plein bain", {"dodue": 1, "goutte": 3}], ["Il a sonné la cloche", {"piquante": 2, "chauve": 3, "cracheur": 1}], ["Son frère a tout entendu", {"dodue": 1, "chauve": 2, "goutte": 2}]],
	5: [["Le Roi Glaglagla !", {"baron": 1}]],
}

var ice := false                     ## au Palais de glace ; sinon, à la Forge
var _rain: Array[Dictionary] = []    ## braises ou glaçons qui tombent : {p, t, node}


func kinds() -> Dictionary:
	return PALAIS if ice else FORGE


func waves() -> Dictionary:
	return VAGUES_PALAIS if ice else VAGUES_FORGE


func _build(kind: String, s: Dictionary) -> Dictionary:
	var out := super(kind, s)
	(out.skin as ShaderMaterial).set_shader_parameter("lisere", Color("#d6f2ff") if ice else Color("#ff9a4a"))
	return out


func _new_ball() -> MeshInstance3D:
	## Une boule de neige, ou une boule de feu.
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.20
	s.height = 0.40
	s.radial_segments = 14
	s.rings = 8
	mi.mesh = s
	mi.material_override = _stuff()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _stuff() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#f4fbff") if ice else Color("#ffb03a")
	m.roughness = 0.9
	m.emission_enabled = true
	m.emission = Color("#9fd0f5") if ice else Color("#ff6a1e")
	m.emission_energy_multiplier = 0.35 if ice else 1.5
	m.rim_enabled = true
	return m


func other(f: Dictionary, way: Vector2, d: float, v: float) -> void:
	var part := float(f.pv) / float(f.max)
	var ph := 0 if part > 0.66 else (1 if part > 0.33 else 2)
	match f.step:
		"pluie":
			f.to = Vector2.ZERO
			if f.t <= 0.0:
				f.step = "repos"
				f.t = 0.9
			return
		"glisse":
			# d'un mur à l'autre, comme un palet
			var a := area().grow(-1.5)
			var c: Vector2 = f.cap
			var p: Vector2 = f.p
			var hit := false
			if p.x <= a.position.x and c.x < 0.0 or p.x >= a.end.x and c.x > 0.0:
				c.x = -c.x
				hit = true
			if p.y <= a.position.y and c.y < 0.0 or p.y >= a.end.y and c.y > 0.0:
				c.y = -c.y
				hit = true
			if hit:
				Son.play("rebond", -5.0, 0.6)
				main.fx.burst("neige", Interieur.ORIGIN + Vector3(p.x, 0.5, p.y), 10)
				Settings.vibrate(15)
			f.cap = c
			f.to = c * (6.0 + 0.8 * ph)
			if f.t <= 0.0:
				f.step = "repos"
				f.t = 1.7                # il a la tête qui tourne : c'est le moment
			return
	var was: String = f.step
	super(f, way, d, v)
	if was == "" and f.step in ["vise", "tourne", "elan"] and _rng.randf() < 0.44:
		if ice and _rng.randf() < 0.55:
			f.step = "glisse"
			f.t = 2.6 + 0.5 * ph
			f.cap = way.rotated(_rng.randf_range(-0.5, 0.5))
			Son.play("glissade", -2.0, 0.8)
		else:
			f.step = "pluie"
			f.t = 1.9 + 0.3 * ph
			_pour(4 + 2 * ph)


func _pour(n: int) -> void:
	## Des braises, ou des glaçons, tombent du plafond : chaque ombre au sol prévient où.
	var l := []
	var up: Array = donjon.standing()
	for k in n:
		var c: Vector2 = me() if up.is_empty() else up[k % up.size()]      # à plusieurs, il vise tout le monde
		var p := c if k < maxi(1, up.size()) else hold_in(c + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(1.2, 4.6), 0.8)
		l.append([snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(0.95 + k * 0.20, 0.01)])
	if not donjon.alone():
		donjon.recess.tell({"e": "pluie", "l": l})
	rain_from(l)


func rain_from(l: Array) -> void:
	## La même averse, chez tous ceux qui sont dans la salle : [[x, z, dans combien de temps], …].
	Son.play("ombre_grogne", -2.0, 1.15 if ice else 0.8)
	for q: Variant in l:
		if not q is Array or q.size() != 3:
			continue
		var p := Vector2(Protocole.real(q[0], -60, 60), Protocole.real(q[1], -80, 20))
		var wait := Protocole.real(q[2], 0.3, 6.0)
		_ring(p, 1.25, wait, Color("#ff7f8f"))
		var node := MeshInstance3D.new()
		if ice:
			var c := CylinderMesh.new()
			c.top_radius = 0.26
			c.bottom_radius = 0.01
			c.height = 1.15
			c.radial_segments = 6
			node.mesh = c
		else:
			var s := SphereMesh.new()
			s.radius = 0.34
			s.height = 0.62
			s.radial_segments = 12
			s.rings = 7
			node.mesh = s
		node.material_override = _stuff()
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
		_rain.append({"p": p, "t": time + wait, "node": node})


func _process(delta: float) -> void:
	super(delta)
	for k in range(_rain.size() - 1, -1, -1):
		var r := _rain[k]
		var left := float(r.t) - time
		var node: MeshInstance3D = r.node
		node.visible = left < 0.55 and running
		node.position = Vector3(r.p.x, 0.3 + maxf(left, 0.0) * 13.0, r.p.y)
		if left <= 0.0 or not running:
			if running:
				main.fx.burst("neige" if ice else "etincelle", Interieur.ORIGIN + Vector3(r.p.x, 0.3, r.p.y), 12)
				Son.play("cristal" if ice else "feu", -7.0, randf_range(0.8, 1.1))
				if me().distance_to(r.p) < 1.25 and not aloft():
					_wound(r.p)
			node.queue_free()
			_rain.remove_at(k)
