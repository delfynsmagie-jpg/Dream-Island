extends "res://tests/parcours.gd"
## Personne ne tombe dans le vide, personne ne reste coincé. On parcourt toute l'île à petits pas ; de chaque bord, on pousse vers le vide
## dans toutes les directions (à pied, avec la combinaison, sur le nuage), puis on saute. Partout où l'on arrive, le chemin du retour doit être court.
## godot --headless --path . res://tests/bords.tscn [-- ile=nuages]

const PAS := 0.5
const TOURS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const DETOUR := 26.0                 ## au-delà, on a « fait tout le tour »

var _h := {}


func _ready() -> void:
	Porte.web_off = true
	Themes.force = "aucun"
	on_day(AVRIL, 21.0)
	Settings.values.quality = 0
	Settings.values.quality_auto = false
	Jeu.slot = "_bords"
	var id := "nuages"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ile="):
			id = a.trim_prefix("ile=")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await wait(func(): return main.mode == Main.Mode.TITRE and main.voile.is_open(), 120.0)
	Vitrine.prepare()
	Jeu.state.erase("vitrine")
	Jeu.slot = "_bords"
	await main._enter_play(true)
	main._start_controls()
	await main.travel.go(id, true)
	await wait(playing, 60.0)
	for hour: float in [21.0, 12.0]:
		on_day(AVRIL, hour)
		await pause(1.2)
		await _survey("%s, %d h" % [id, int(hour)])
	print("BORDS reussis=%d echecs=%d" % [ok, ko])
	Jeu.erase()
	get_tree().quit(1 if ko > 0 else 0)


func _k(p: Vector2) -> Vector2i:
	return Vector2i((p / PAS).round())


func _alt(c: Vector2i) -> float:
	if not _h.has(c):
		var p := Vector2(c) * PAS
		_h[c] = main.walk.height(p.x, p.y) if not main.walk.blocked(p, 0.2) else -1000.0
	return _h[c]


func _reach(start: Vector2i) -> Dictionary:
	## Tout ce que l'on atteint en marchant, d'un petit pas à l'autre.
	_h = {}
	var seen := {start: true}
	var todo := [start]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in TOURS:
			var n := c + d
			if not seen.has(n) and _alt(n) > -900.0 and absf(_alt(n) - _alt(c)) < PAS * d.length() * 1.3:
				seen[n] = true
				todo.append(n)
	return seen


func _touching(home: Dictionary, p: Vector2) -> bool:
	var k := _k(p)
	if home.has(k):
		return true
	for d: Vector2i in TOURS:
		if home.has(k + d) and absf(_alt(k + d) - main.walk.height(p.x, p.y)) < 0.8:
			return true
	return false


func _jumps(p: Vector2, dir: Vector2) -> Array:
	## Les grands sauts que le jeu propose d'ici : à pied, avec la combinaison, et lancé en rollers.
	var pl := main.player
	pl.global_position = Vector3(p.x, main.walk.height(p.x, p.y), p.y)
	pl.dir = dir
	var out := []
	for swims: bool in [false, true]:
		pl.can_swim = swims
		out.append(pl.ahead())
	pl.can_swim = false
	pl.ride.id = "roller"
	pl._roll = 5.4
	out.append(pl.ahead())
	pl.ride.id = ""
	pl._roll = 0.0
	return out


func _linked(p: Vector2, home: Dictionary) -> bool:
	## Rejoint-on le reste de l'île à tout petits pas ? (le tour du petit soleil, au milieu du lac, est trop étroit pour les grands)
	var step := 0.2
	var seen := {Vector2i.ZERO: true}
	var todo := [Vector2i.ZERO]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_front()
		var a := p + Vector2(c) * step
		if _touching(home, a) and home.has(_k(a)):
			return true
		for d: Vector2i in TOURS:
			var n := c + d
			var b := p + Vector2(n) * step
			if seen.has(n) or Vector2(n).length() * step > 9.0 or main.walk.blocked(b, 0.2) or absf(main.walk.height(a.x, a.y) - main.walk.height(b.x, b.y)) > maxf(0.30, a.distance_to(b) * 1.35):
				continue
			seen[n] = true
			todo.append(n)
	return false


func _survey(what: String) -> void:
	var t0 := Time.get_ticks_msec()
	var walk := main.walk
	var home := _reach(_k(Vector2(walk.nearest_free(main.player.pos2()))))
	if "lieux=1" in OS.get_cmdline_user_args():
		await _places(what, home)
		return
	var rim := []
	for c: Vector2i in home:
		for d: Vector2i in TOURS.slice(0, 4):
			if not home.has(c + d) and not walk.touches(Vector2(c + d) * PAS, 0.2):
				rim.append(c)
				break
	# --- on pousse vers le vide
	var out := {"a pied": [], "avec la combinaison": []}
	for i in range(0, rim.size(), 3):
		var c: Vector2i = rim[i]
		for a in 8:
			var dir := Vector2.from_angle(a * TAU / 8.0)
			if home.has(_k(Vector2(c) * PAS + dir)):
				continue
			for how: String in out:
				var p := Vector2(c) * PAS
				for n in 70:
					p = walk.slide(p, dir * 0.055, Player.RADIUS) if how == "a pied" else walk.swim(p, dir * 0.055, Player.RADIUS, walk.swimmable(p.x, p.y))
				if not walk.swimmable(p.x, p.y) and not _touching(home, p) and (not walk.ground_ok(p.x, p.y) or not _linked(p, home)):
					out[how].append([Vector2(c) * PAS, p, walk.height(p.x, p.y)])
	for how: String in out:
		print("## %s : on pousse vers le vide %s : %d fois dehors" % [what, how, out[how].size()])
		for o: Array in out[how].slice(0, 8):
			print("   parti de %s, tombe en %s (h %.1f)" % o)
		await check("%s : %s, on ne tombe jamais du bord" % [what, how], out[how].is_empty())
	# --- on saute
	var falls := {}
	for c: Vector2i in rim:
		var p := Vector2(c) * PAS
		for a in 16:
			var dir := Vector2.from_angle(a * TAU / 16.0)
			for l: Dictionary in _jumps(p, dir):
				if not l.is_empty() and not falls.has(Vector2i(Vector2(l.p).round())):
					falls[Vector2i(Vector2(l.p).round())] = [p, l.p]
	var lost := []
	var far := []
	for k: Vector2i in falls:
		var f: Array = falls[k]
		if walk.swimmable(f[1].x, f[1].y):
			continue
		if not _touching(home, f[1]) and not _linked(f[1], home):
			lost.append(f)
			continue
		var long := walk.path_length(f[1], f[0])
		if long > DETOUR or long < 0.0:
			far.append([long, f[1], f[0]])
	print("## %s : %d m2 a pied, %d bords, %d chutes possibles, %d sans retour, %d avec un grand detour (%d ms)" % [what, int(home.size() * PAS * PAS), rim.size(), falls.size(), lost.size(), far.size(), Time.get_ticks_msec() - t0])
	for f: Array in lost.slice(0, 10):
		print("   coince en %s (h %.1f), en sautant de %s" % [f[1], walk.height(f[1].x, f[1].y), f[0]])
	far.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for f: Array in far.slice(0, 10):
		print("   detour de %.0f m : de %s jusqu'a %s" % f)
	await check("%s : on revient de partout" % what, lost.is_empty())
	await check("%s : jamais de grand detour" % what, far.is_empty())
	await _places(what, home)


func _places(what: String, home: Dictionary) -> void:
	var walk := main.walk
	# --- chaque endroit qui compte est accessible a pied, et chaque passerelle se prend dans les deux sens
	var L: Dictionary = main.data.layout
	for k: String in L.get("lieux", {}):
		if k == "nid" and not CielDecor.night():
			continue
		var at := Vector2(L.lieux[k][0], L.lieux[k][1])
		var long := walk.path_length(main.player.pos2(), at)
		await check("%s : %s est accessible (%.0f m)" % [what, k, long], long >= 0.0 and Vector2(walk.nearest_free(at)).distance_to(at) < 4.5)
	for b: Dictionary in L.get("ponts", []):
		if b.id == "cache" and not CielDecor.night():
			continue
		var u := Vector2(b.b[0] - b.a[0], b.b[1] - b.a[1]).normalized()
		for e: Array in [["a", Vector2(b.a[0], b.a[1]) - u * 1.2], ["b", Vector2(b.b[0], b.b[1]) + u * 1.2]]:
			await check("%s : bout %s du pont %s (sol %.1f, tablier %.1f)" % [what, e[0], b.id, walk.height(e[1].x, e[1].y), float(b["y" + e[0]])], _touching(home, e[1]) and absf(walk.height(e[1].x, e[1].y) - float(b["y" + e[0]])) < 0.8)
	# --- ceux qui vivent la : chacun est la ou l'on peut aller
	for w: String in main.folk.all:
		var v: Villager = main.folk.all[w]
		if v.visible:
			await check("%s : %s est accessible" % [what, w], walk.connected(main.player.pos2(), v.pos2()))
