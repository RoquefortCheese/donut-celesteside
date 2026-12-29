extends Node
class_name World

@export var face: PlaneMesh

# TODO for procgen:
	# make everything feel bigger
		# higher ceilings
		# larger ca radius?
	# add a mesh for goog's sake

const boxlen := 32
const sidebox := 8
const boxfreq := 0.3125
const floorheight := 6
const floorquant := 8
const iterquant := 32
const hatchradius := 6
const minarea := 256
const boxquant := int(sidebox ** 2 * boxfreq)
const sidelen := boxlen * sidebox
const height := (floorheight + 1) * floorquant + 1

var boxmap: Dictionary[Vector3, bool]
var allrooms: Array[Array]  # supposed to be an Array[Array[Array[Vector2]]] but no nested types :(
var conexiones: Array[Array]  # supposed to be an Array[Array[Vector2]] but no nested types :(
var floormaps: Array[Dictionary]  # supposed to be an Array[Dictionary[Vector2, bool]] but no nested types :(
var voxmap: Dictionary[Vector3, bool]

func generate() -> void:
	terragen()
	manifest()
	print("(i'm the one paying for it)")

func terragen() -> void:
	placerooms()
	floodrooms()
	connectrooms()
	genrooms()
	buildrooms()

func placerooms() -> void:
	boxmap = Util.boolgrid3D(sidebox, floorquant)
	for flour in floorquant:
		var boxes := Util.boolgrid2D(sidebox)
		var quota := boxquant
		if flour:
			for room: Array[Vector2] in allrooms[flour - 1]:
				boxes[room.pick_random()] = false
				quota -= 1
		while quota:
			while true:
				var box := Util.randtile(sidebox)
				if boxes[box]:
					var lonely := true
					for cardinal in Util.cardinals2D:
						var ntile := box + cardinal
						if ntile in boxes and not boxes[ntile]:
							lonely = false
					if not lonely or randf() < 0.25:
						boxes[box] = false
						break
			quota -= 1
		for box in boxes:
			if not boxes[box]:
				boxmap[Util.posheight(box, flour)] = false
		var rooms := Util.floodfill2D(boxes)
		allrooms.append(rooms)

func floodrooms() -> void:
	var flooded := Util.floodfill3D(boxmap)
	flooded.shuffle()
	var largestflood: Array[Vector3]
	for flood in flooded:
		if flood.size() > largestflood.size():
			largestflood = flood
	for flour in floorquant:
		var deleting: Array[Array]
		for room in allrooms[flour]:
			var firstbox := Util.posheight(room[0], flour)
			if firstbox not in largestflood:
				deleting.append(room)
		for room in deleting:
			allrooms[flour].erase(room)

func connectrooms() -> void:
	for flour in floorquant - 1:
		var floorconnections: Array[Vector2]
		for room in allrooms[flour]:
			for uroom in allrooms[flour + 1]:
				var overlap: Array[Vector2]
				for box in room:
					if box in uroom:
						overlap.append(box)
				if overlap:
					var box: Vector2 = overlap.pick_random()
					var tile := box * boxlen + Util.randtile(boxlen)
					floorconnections.append(tile)
		conexiones.append(floorconnections)

func genrooms() -> void:
	for flour in floorquant:
		var grid := Util.boolgrid2D(sidelen)
		for room in allrooms[flour]:
			var interior: Dictionary[Vector2, bool]
			var largestflood: Array[Vector2]
			var hatches: Array[Vector2]
			for confloor in range(max(0, flour - 1), min(floorquant - 2, flour) + 1):
				for connection in conexiones[confloor]:
					if floor(connection / boxlen) in room:
						hatches.append(connection)
			var wallprob := 0.51
			while true:
				wallprob = max(wallprob - 0.01, 0)
				var active: Dictionary[Vector2, bool]
				for box: Vector2 in room:
					for x in boxlen:
						for y in boxlen:
							var tile := box * boxlen + Vector2(x, y)
							interior[tile] = randf() < wallprob
							active[tile] = true
				for hatch in hatches:
					for x in range(-hatchradius, hatchradius + 1):
						for y in range(-hatchradius, hatchradius + 1):
							var point := hatch + Vector2(x, y)
							if point in interior:
								interior[point] = false
				for iteration in iterquant:
					var newactive: Dictionary[Vector2, bool]
					var changes: Array[Vector2]
					for tile in active:
						var neighbors := 0
						for disp in Util.plussign:
							var ntile := tile + disp
							if ntile not in interior or interior[ntile]:
								neighbors += 1
						var togglestate := neighbors >= Util.threshold
						if togglestate != interior[tile]:
							changes.append(tile)
							for disp in Util.plussign:
								var ntile := tile + disp
								if ntile in interior:
									newactive[ntile] = true
					for tile in changes:
						interior[tile] = not interior[tile] or iteration == iterquant - 1
					active = newactive
				var flooded := Util.floodfill2D(interior)
				if not flooded:
					print("you don't understand")
					continue
				flooded.shuffle()
				largestflood = []
				for flood in flooded:
					if flood.size() > largestflood.size():
						largestflood = flood
				if largestflood.size() < minarea:
					print("it's massive in there")
					continue
				var connective := true
				for hatch in hatches:
					if hatch not in largestflood:
							connective = false
				if not connective:
					print("it's every place that ever was")
					continue
				print(wallprob)
				break
			for tile in largestflood:
				grid[tile] = false
		floormaps.append(grid)

func buildrooms() -> void:
	for flour in floorquant + 1:
		for x in range(-1, sidelen + 1):
			for z in range(-1, sidelen + 1):
				var groundlevel := flour * (floorheight + 1)
				var tile := Vector2(x, z)
				var groundpoint := Util.posheight(tile, groundlevel)
				voxmap[groundpoint] = true
				if flour != floorquant and flour != 0 and tile in conexiones[flour - 1]:
					voxmap[groundpoint] = false
				if flour != floorquant:
					var wall = true
					if tile in floormaps[flour]:
						wall = floormaps[flour][tile]
					for y in range(groundlevel + 1, groundlevel + floorheight + 1):
						voxmap[Vector3(x, y, z)] = wall

func manifest() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point in voxmap:
		if voxmap[point]:
			for cardinal in Util.cardinals3D:
				var npoint := point + cardinal
				if npoint not in voxmap or not voxmap[npoint]:
					var origin := point + Vector3.ONE * 0.5 + cardinal * 0.5
					var basis := Util.bases[cardinal]
					st.append_from(face, 0, Transform3D(basis, origin))
	st.set_material(StandardMaterial3D.new())
	$Terrain.mesh = st.commit()
