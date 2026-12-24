class_name Village
extends RefCounted
## Les magasins et lieux publics existent dès le premier matin : on ne les construit pas, on les découvre.
## Sur une île neuve, leur place vient de data/village.json (tools/dev/batir_village.gd). Une partie commencée avant la
## 0.8.1 reçoit ceux qui lui manquent, au plus près de cette place, sans toucher à ce que le joueur a posé ou bâti.

## bâtiment -> [x, z, angle] voulus
const PLACES := {
	"mairie": [-2.5, -2.75, 0.0], "boutique": [-2.4, 8.4, 270.0], "cafe": [-2.4, 16.6, 270.0], "jardinerie": [-16.4, 9.6, 90.0], "couture": [-16.6, 17.4, 90.0],
	"port": [-3.6, 24.6, 270.0], "atelier": [-24.5, -1.2, 0.0], "bibliotheque": [-28.0, 14.4, 67.5], "salle_fetes": [17.6, -8.6, 337.5], "loisirs": [29.0, 0.6, 0.0],
	"musee": [18.0, 14.0, 337.5], "kiosque": [28.0, 17.0, 0.0], "gare": [14.0, -28.6, 0.0], "garage": [36.0, -4.5, 0.0],
}
const VERT := {"arbres": 0.8, "buissons": 0.55, "rochers": 0.55, "fleurs": 0.1}      ## verdure et place qu'elle prend


static func missing(w: Dictionary) -> Array:
	var have := {}
	for id: String in w.batiments:
		have[w.batiments[id].b] = true
	return PLACES.keys().filter(func(b: String) -> bool: return not have.has(b))


static func in_the_way(w: Dictionary, b: String, c: Vector2, r: float) -> Array:
	## Verdure sous le bâtiment et devant sa porte : [[liste, numéro], …].
	var out := []
	var hf := Batiments.half_of(b) + Vector2(0.45, 0.45)
	var yaw := deg_to_rad(r)
	var s := Batiments.threshold_of(b)
	var d := Batiments.local2(c, yaw, s.x, s.y)
	for l: String in VERT:
		for id: String in w[l]:
			var o: Dictionary = w[l][id]
			var p := Vector2(o.x, o.z)
			if p.distance_squared_to(c) > 60.0:
				continue
			var q := (p - c).rotated(yaw)
			if absf(q.x) < hf.x + VERT[l] and absf(q.y) < hf.y + VERT[l] or p.distance_to(d) < 1.3 + VERT[l]:
				out.append([l, id])
	return out


static func on_path(D: IslandData, b: String, c: Vector2, r: float) -> bool:
	## Un magasin borde le chemin, il ne le barre pas.
	var hf := Batiments.half_of(b)
	for i in 5:
		for j in 5:
			var q := Batiments.local2(c, deg_to_rad(r), hf.x * (i - 2) * 0.5, hf.y * (j - 2) * 0.5)
			if D.zone(q.x, q.y) == IslandData.Zone.CHEMIN:
				return true
	return false


static func complete(main: Main) -> int:
	## Pose les magasins qui manquent et y installe leur commerçant. Rend le nombre de bâtiments ajoutés.
	var w: Dictionary = Jeu.state.world
	var n := 0
	for o: Dictionary in w.batiments.values():
		if PLACES.has(o.b):                  # un magasin encore en chantier dans une ancienne partie ouvre tout de suite
			o["j"] = 0
			o.erase("fin")
			o.erase("dur")
	for b: String in missing(w):
		if _place(main, w, b):
			n += 1
		else:
			push_warning("Aucune place libre pour : " + b)
	for who: String in ["aubin"] + Habitants.order():
		var b: String = Db.habitants[who].lieu
		if Habitants.state(who) != "installe" and w.batiments.values().any(func(o: Dictionary) -> bool: return o.b == b):
			Jeu.state.habitants[who] = {"etat": "installe", "jour": Clock.day}
	return n


static func _place(main: Main, w: Dictionary, b: String) -> bool:
	var at: Array = PLACES[b]
	var ba := main.batiments
	for ring in 46:
		for k in (1 if ring == 0 else mini(10 + ring, 28)):
			var c := (Vector2(at[0], at[1]) + Vector2.from_angle(k * TAU / float(mini(10 + ring, 28))) * ring * 0.8).snapped(Vector2.ONE * Chantier.GRID_OUT)
			for turn: float in [0.0, 22.5, -22.5]:
				var r := fposmod(float(at[2]) + turn, 360.0)
				if on_path(main.world.data, b, c, r):
					continue
				var gone := in_the_way(w, b, c, r)
				if gone.size() > 7 or gone.any(func(g: Array) -> bool: return String(g[1]).contains("n")):
					continue                     # trop de verdure, ou une plante mise là par le joueur
				var kept := []
				for g: Array in gone:
					kept.append(w[g[0]][g[1]])
					main.nature.take_away(Chantier._kind_of_list(g[0]), g[1])
				if ba.check(b, c.x, c.y, r) != "" or main.garden.covers(c.x, c.y):
					for i in gone.size():
						main.nature.put(Chantier._kind_of_list(gone[i][0]), gone[i][1])
					continue
				for i in gone.size():
					# rien n'est perdu : ce qui poussait là rejoint la réserve
					Jeu.add_stock(Chantier.item_of(Chantier._kind_of_list(gone[i][0]), kept[i]), 1)
					w[gone[i][0]].erase(gone[i][1])
				w.batiments[b] = {"b": b, "x": snappedf(c.x, 0.01), "z": snappedf(c.y, 0.01), "r": r, "v": 0, "j": 0}
				ba.put(b)
				return true
	return false
