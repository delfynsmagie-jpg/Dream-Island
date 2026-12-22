extends Node
## État de la partie : avatar, sac, amitiés, quêtes, île. Sauvegarde locale fiable (fichier + copie).

signal inventory_changed
signal item_added(id: String, count: int)
signal friendship_changed(who: String, points: int, gained: int)
signal flag_changed(flag: String)
signal look_changed

const PATH := "user://partie.json"
const BACKUP := "user://partie.bak"
const VERSION := 1
const BAG_SIZE := 24
const STACK := 99

var state := new_state()
var has_save := false


static func new_state() -> Dictionary:
	return {
		"version": VERSION, "created": "", "name": "", "island": "Dream Island", "look": {}, "started": false,
		"hour": 8.0, "day": 1, "real_day": 0, "pos": [], "inside": false,
		"bag": [], "seen_items": [], "flags": {}, "quests": {}, "outfits": [], "saved_looks": [null, null, null, null, null, null],
		"friends": {}, "talked": {}, "gifts": {}, "world": {"flowers": [], "shore": [], "drops": [], "mushrooms": [], "fruits": {}, "seed": 1},
		"stats": {"steps": 0.0, "picked": 0, "days": 1, "gifts": 0, "talks": 0, "play_seconds": 0.0},
	}


func _enter_tree() -> void:
	has_save = load_game()


# --- sauvegarde -----------------------------------------------------------------------------

func load_game() -> bool:
	for p in [PATH, BACKUP]:
		if not FileAccess.file_exists(p):
			continue
		var raw := FileAccess.get_file_as_string(p)
		var box = JSON.parse_string(raw)
		if box is Dictionary and box.has("data") and box.get("sum", "") == _sum(box.data):
			var d = JSON.parse_string(box.data)
			if d is Dictionary and d.get("started", false):
				state = _migrate(d)
				return true
	state = new_state()
	return false


func save_game() -> bool:
	if not state.started:
		return false
	state.hour = Clock.hour
	state.day = Clock.day
	var data := JSON.stringify(state)
	var txt := JSON.stringify({"data": data, "sum": _sum(data)})
	if FileAccess.file_exists(PATH):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(BACKUP))
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Sauvegarde impossible : %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(txt)
	f.close()
	has_save = true
	return true


func erase() -> void:
	for p in [PATH, BACKUP]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	state = new_state()
	has_save = false
	Clock.hour = 8.0
	Clock.day = 1


func _migrate(d: Dictionary) -> Dictionary:
	## Complète une ancienne sauvegarde avec les champs ajoutés depuis.
	var base := new_state()
	_whole_numbers(d)
	_fill(d, base)
	d.version = VERSION
	return d


func _whole_numbers(v: Variant) -> void:
	## Le format JSON rend tous les nombres à virgule : on rétablit les entiers.
	var keys: Array = v.keys() if v is Dictionary else range(v.size())
	for k in keys:
		var x = v[k]
		if x is float and x == floorf(x) and absf(x) < 1e9:
			v[k] = int(x)
		elif x is Dictionary or x is Array:
			_whole_numbers(x)


func _fill(d: Dictionary, base: Dictionary) -> void:
	for k in base:
		if not d.has(k):
			d[k] = base[k]
		elif base[k] is Dictionary and d[k] is Dictionary and not base[k].is_empty():
			_fill(d[k], base[k])


func _sum(s: String) -> String:
	return (s + "|dream-island|" + str(s.length())).sha256_text().left(24)


# --- sac ------------------------------------------------------------------------------------

func count(id: String) -> int:
	var n := 0
	for s in state.bag:
		if s[0] == id:
			n += int(s[1])
	return n


func can_add(id: String) -> bool:
	if state.bag.size() < BAG_SIZE:
		return true
	for s in state.bag:
		if s[0] == id and s[1] < STACK:
			return true
	return false


func add_item(id: String, n := 1) -> int:
	## Ajoute des objets ; renvoie la quantité réellement rangée.
	if not Db.items.has(id) or n <= 0:
		return 0
	var left := n
	for s in state.bag:
		if s[0] == id and s[1] < STACK and left > 0:
			var k := mini(left, STACK - int(s[1]))
			s[1] = int(s[1]) + k
			left -= k
	while left > 0 and state.bag.size() < BAG_SIZE:
		var k := mini(left, STACK)
		state.bag.append([id, k])
		left -= k
	var got := n - left
	if got > 0:
		if not state.seen_items.has(id):
			state.seen_items.append(id)
		inventory_changed.emit()
		item_added.emit(id, got)
	return got


func remove_item(id: String, n := 1) -> bool:
	if n <= 0 or count(id) < n:
		return false
	var left := n
	for i in range(state.bag.size() - 1, -1, -1):
		var s: Array = state.bag[i]
		if s[0] == id and left > 0:
			var k := mini(left, int(s[1]))
			s[1] = int(s[1]) - k
			left -= k
			if s[1] <= 0:
				state.bag.remove_at(i)
	inventory_changed.emit()
	return true


# --- amitié, quêtes, souvenirs ----------------------------------------------------------------

func friendship(who: String) -> int:
	return int(state.friends.get(who, 0))


func hearts(who: String) -> int:
	return clampi(friendship(who) / 20, 0, 5)


func add_friendship(who: String, pts: int) -> void:
	var b := friendship(who)
	state.friends[who] = clampi(b + pts, 0, 100)
	if state.friends[who] != b:
		friendship_changed.emit(who, state.friends[who], state.friends[who] - b)


func flag(f: String) -> bool:
	return bool(state.flags.get(f, false))


func set_flag(f: String, v := true) -> void:
	state.flags[f] = v
	flag_changed.emit(f)


func quest(q: String) -> String:
	return state.quests.get(q, "")


func set_quest(q: String, step: String) -> void:
	state.quests[q] = step
	flag_changed.emit("quest:" + q)


func owns(item: Dictionary) -> bool:
	## Vêtement disponible : libre, gagné, ou débloqué par l'amitié.
	if not item.has("verrou") or state.outfits.has(item.id):
		return true
	return item.has("coeurs") and hearts(item.coeurs[0]) >= int(item.coeurs[1])


func set_look(l: Dictionary) -> void:
	state.look = l.duplicate(true)
	look_changed.emit()
