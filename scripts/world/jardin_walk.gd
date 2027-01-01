class_name JardinWalk
extends RoomWalk
## Le sol du jardin du labyrinthe : grand, mais on ne cherche son chemin tout seul que sur la terrasse. Dans les haies, c'est le joueur qui cherche.

const TERRASSE := 9.0


func surface(x: float, z: float) -> String:
	return "herbe" if absf(x - origin.x) > 7.0 else "terre"


func build_grid() -> void:
	_n = ceili(TERRASSE / STEP)
	_grid.region = Rect2i(-_n, -_n, _n * 2 + 1, _n * 2 + 1)
	_grid.cell_size = Vector2(STEP, STEP)
	_grid.offset = origin
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for i in range(-_n, _n + 1):
		for j in range(-_n, _n + 1):
			var p := origin + Vector2(i, j) * STEP
			_grid.set_point_solid(Vector2i(i, j), not ground_ok(p.x, p.y) or touches(p, 0.20) or p.y < origin.y - 1.4)
