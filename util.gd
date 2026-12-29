class_name Util

const cardinals2D: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
const plussign: Array[Vector2] = [
	Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT,
	Vector2.UP * 2, Vector2.DOWN * 2, Vector2.LEFT * 2, Vector2.RIGHT * 2,
	Vector2.ZERO,
]
const threshold := 5

const cardinals3D: Array[Vector3] = [Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]
const bases: Dictionary[Vector3, Basis] = {
	Vector3.UP: Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK),
	Vector3.DOWN: Basis(Vector3.LEFT, Vector3.DOWN, Vector3.BACK),
	Vector3.RIGHT: Basis(Vector3.FORWARD, Vector3.RIGHT, Vector3.DOWN),
	Vector3.LEFT: Basis(Vector3.BACK, Vector3.LEFT, Vector3.DOWN),
	Vector3.FORWARD: Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN),
	Vector3.BACK: Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)
}

static func posheight(pos: Vector2, height: float = 0) -> Vector3:
	return Vector3(pos.x, height, pos.y)

static func randtile(scale: int) -> Vector2:
	return floor(Vector2(randf(), randf()) * scale)

static func boolgrid2D(scale: int) -> Dictionary[Vector2, bool]:
	var grid: Dictionary[Vector2, bool]
	for x in scale:
		for y in scale:
			grid[Vector2(x, y)] = true
	return grid

static func boolgrid3D(sidelen: int, height: int) -> Dictionary[Vector3, bool]:
	var grid: Dictionary[Vector3, bool]
	for x in sidelen:
		for z in sidelen:
			for y in height:
				grid[Vector3(x, y, z)] = true
	return grid

static func floodfill2D(grid: Dictionary[Vector2, bool]) -> Array[Array]:
	var sections: Array[Array]
	var fillgrid: Dictionary[Vector2, bool] = grid.duplicate()
	for tile in fillgrid:
		if not fillgrid[tile]:
			var section: Array[Vector2]
			var active: Array[Vector2] = [tile]
			while true:
				var newactive: Array[Vector2]
				for stile in active:
					for cardinal in cardinals2D:
						var ntile := stile + cardinal
						if ntile in fillgrid and not fillgrid[ntile] and ntile not in newactive and ntile not in active:
							newactive.append(ntile)
					fillgrid[stile] = true
					section.append(stile)
				active = newactive
				if not active:
					break
			sections.append(section)
	return sections

static func floodfill3D(grid: Dictionary[Vector3, bool]) -> Array[Array]:
	var sections: Array[Array]
	var fillgrid: Dictionary[Vector3, bool] = grid.duplicate()
	for tile in fillgrid:
		if not fillgrid[tile]:
			var section: Array[Vector3]
			var active: Array[Vector3] = [tile]
			while true:
				var newactive: Array[Vector3]
				for stile in active:
					for cardinal in cardinals3D:
						var ntile := stile + cardinal
						if ntile in fillgrid and not fillgrid[ntile] and ntile not in newactive and ntile not in active:
							newactive.append(ntile)
					fillgrid[stile] = true
					section.append(stile)
				active = newactive
				if not active:
					break
			sections.append(section)
	return sections
