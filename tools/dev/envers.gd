extends Node3D
## Cherche les modèles « transparents » vus de dos : une surface à une seule face que l'on voit par l'arrière laisse passer le regard.
## Chaque modèle est posé dans une case et tourné sous tous les angles ; ce que l'on voit par l'envers ressort en rouge. Les images vont dans
## un dossier, que tools/dev/envers.py dépouille.
## Avec « liste=<sortie.json de envers.py> », il montre seulement ces modèles-là, sous leur pire angle : en haut comme dans le jeu, en bas l'envers.
## xvfb-run godot --path . --rendering-driver opengl3 --resolution 1280x704 res://tools/dev/envers.tscn -- dossier=/tmp/envers [motif=bat_]

const CASE := 64
const COLS := 20
const ROWS := 11
const VUES := [[0, 8], [45, 8], [90, 8], [135, 8], [180, 8], [225, 8], [270, 8], [315, 8], [0, 38], [60, 38], [120, 38], [180, 38], [240, 38], [300, 38], [30, 68], [210, 68]]
const ENVERS := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
void fragment() {
	ALBEDO = FRONT_FACING ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	// deux faces dos à dos, au même endroit : l'endroit passe devant, comme dans le jeu (profondeur inversée : plus loin, plus petit)
	DEPTH = FRONT_FACING ? FRAGCOORD.z : FRAGCOORD.z - 0.0006;
}"""


func _arg(n: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(n + "="):
			return a.trim_prefix(n + "=")
	return d


func _ready() -> void:
	var out := _arg("dossier", "/tmp/envers")
	DirAccess.make_dir_recursive_absolute(out)
	var sh := Shader.new()
	sh.code = ENVERS
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var all := []                        # [nom, [[mesh, transform], …]]
	for f: String in DirAccess.get_files_at("res://assets/models"):
		if not f.ends_with(".glb") or _arg("motif") != "" and not f.contains(_arg("motif")):
			continue
		var root: Node = (load("res://assets/models/" + f) as PackedScene).instantiate()
		var parts := []
		for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			var t := Transform3D.IDENTITY
			var n: Node = m
			while n != root and n is Node3D:
				t = (n as Node3D).transform * t
				n = n.get_parent()
			if f.begins_with("bat_") and m.skin == null:
				parts.append([m.mesh, t])
			else:
				all.append([f.trim_suffix(".glb") + "/" + String(m.name), [[m.mesh, t]]])
		if not parts.is_empty():
			all.append([f.trim_suffix(".glb"), parts])
		root.free()
	if _arg("liste") != "":
		await _show(all, JSON.parse_string(FileAccess.get_file_as_string(_arg("liste"))), mat, out)
		return
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = ROWS
	cam.position = Vector3(0, 0, 50)
	cam.near = 1.0
	cam.far = 100.0
	add_child(cam)
	cam.make_current()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	add_child(env)
	var names := []
	var per := COLS * ROWS
	for s in range(0, all.size(), per):
		var batch: Array = all.slice(s, s + per)
		var pivots := []
		for k in batch.size():
			var box := AABB()
			var first := true
			for p: Array in batch[k][1]:
				var b: AABB = (p[1] as Transform3D) * (p[0] as Mesh).get_aabb()
				box = b if first else box.merge(b)
				first = false
			var r := maxf(box.size.length() * 0.5, 0.001)
			var pivot := Node3D.new()
			pivot.position = Vector3(k % COLS - COLS * 0.5 + 0.5, ROWS * 0.5 - 0.5 - k / COLS, 0)
			add_child(pivot)
			var inner := Node3D.new()
			inner.scale = Vector3.ONE * (0.48 / r)
			pivot.add_child(inner)
			for p: Array in batch[k][1]:
				var mi := MeshInstance3D.new()
				mi.mesh = p[0]
				mi.transform = Transform3D(Basis.IDENTITY, -box.get_center()) * (p[1] as Transform3D)
				mi.material_override = mat
				inner.add_child(mi)
			pivots.append(pivot)
			names.append(batch[k][0])
		for v in VUES.size():
			for p: Node3D in pivots:
				p.basis = Basis(Vector3.RIGHT, deg_to_rad(VUES[v][1])) * Basis(Vector3.UP, deg_to_rad(-VUES[v][0]))
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			var w := FileAccess.open("%s/%03d_%02d.rgb" % [out, s / per, v], FileAccess.WRITE)
			w.store_buffer(img.get_data())
			w.close()
		for p: Node3D in pivots:
			p.queue_free()
		await get_tree().process_frame
	var w := FileAccess.open(out + "/noms.json", FileAccess.WRITE)
	w.store_string(JSON.stringify({"noms": names, "vues": VUES, "taille": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y]}))
	w.close()
	print("ENVERS modeles=%d" % names.size())
	get_tree().quit()


func _show(all: Array, bad: Array, mat: Material, out: String) -> void:
	const N := 6
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = N * 704.0 / 1280.0
	cam.position = Vector3(0, 0, 50)
	cam.near = 1.0
	cam.far = 100.0
	add_child(cam)
	cam.make_current()
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#ff40ff")
	add_child(env)
	var by := {}
	for a: Array in all:
		by[a[0]] = a[1]
	var page := 0
	for s in range(0, bad.size(), N):
		var made := []
		for k in N:
			if s + k >= bad.size():
				break
			var b: Dictionary = bad[s + k]
			var box := AABB()
			var first := true
			for p: Array in by[b.nom]:
				var q: AABB = (p[1] as Transform3D) * (p[0] as Mesh).get_aabb()
				box = q if first else box.merge(q)
				first = false
			for row in 2:
				var pivot := Node3D.new()
				pivot.position = Vector3(k - N * 0.5 + 0.5, 0.62 - row * 1.15, 0)
				pivot.basis = Basis(Vector3.RIGHT, deg_to_rad(b.vue[1])) * Basis(Vector3.UP, deg_to_rad(-b.vue[0]))
				add_child(pivot)
				made.append(pivot)
				var inner := Node3D.new()
				inner.scale = Vector3.ONE * (0.49 / maxf(box.size.length() * 0.5, 0.001))
				pivot.add_child(inner)
				for p: Array in by[b.nom]:
					var mi := MeshInstance3D.new()
					mi.mesh = p[0]
					mi.transform = Transform3D(Basis.IDENTITY, -box.get_center()) * (p[1] as Transform3D)
					mi.material_override = mat if row == 1 else Modeles.objet({"teinte_a": Color("#f0705e"), "teinte_b": Color("#4f8fe0"), "teinte_c": Color("#ffd166")})
					inner.add_child(mi)
			var l := Label.new()
			l.text = b.nom
			l.position = Vector2(k * 1280.0 / N + 6, 4)
			l.add_theme_font_size_override("font_size", 13)
			add_child(l)
			made.append(l)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/page_%02d.png" % [out, page])
		page += 1
		for n: Node in made:
			n.queue_free()
		await get_tree().process_frame
	print("ENVERS pages=%d" % page)
	get_tree().quit()
