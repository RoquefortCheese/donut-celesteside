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
const boxfreq := 0.25
const floorheight := 4
const floorquant := 6
const iterquant := 32
const minarea := 256
const boxquant := int(sidebox ** 2 * boxfreq)
const sidelen := boxlen * sidebox
const height := (floorheight + 1) * floorquant + 1

var allrooms: Array[Array]  # supposed to be an Array[Array[Array[Vector2]]] but no nested types :(
var conexiones: Array[Array]  # supposed to be an Array[Array[Vector2]] but no nested types :(
var floormaps: Array[Dictionary]  # supposed to be an Array[Dictionary[Vector2, bool]] but no nested types :(
var voxmap: Dictionary[Vector3, bool]

func generate() -> void:
	terragen()
	#manifest()

func terragen() -> void:
	print("i am a f-cking architect")
	placerooms()
	print("i'm just stuck selling shit furniture")
	connectrooms()
	print("because someone won't get off their fat f-cking -ss")
	genrooms()
	print("and help me")
	buildrooms()
	print("(it is my house, by the way)")
	backrooms()
	print("(i'm the one paying for it)")

func placerooms() -> void:
	for flour in floorquant:
		var boxes := Util.boolgrid(sidebox)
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
		var rooms := Util.floodfill(boxes)
		allrooms.append(rooms)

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
		print("... it's like trying to describe a dog")
		var grid := Util.boolgrid(sidelen)
		for room in allrooms[flour]:
			print("... to someone who's never seen a dog before")
			var interior: Dictionary[Vector2, bool]
			var hatches: Array[Vector2]
			for confloor in range(max(0, flour - 1), min(floorquant - 2, flour) + 1):
				for connection in conexiones[confloor]:
					if floor(connection / boxlen) in room:
						hatches.append(connection)
			while true:
				print("... they'll get some things right")
				var active: Dictionary[Vector2, bool]
				for box: Vector2 in room:
					for x in boxlen:
						for y in boxlen:
							var tile := box * boxlen + Vector2(x, y)
							interior[tile] = randf() < 0.5
							active[tile] = true
				for hatch in hatches:
					for x in range(-4, 5):
						for y in range(-4, 5):
							var point := hatch + Vector2(x, y)
							if point in interior:
								interior[point] = false
				for iteration in iterquant:
					#print("... but the devil's in the details")
					var newactive: Dictionary[Vector2, bool]
					var changes: Array[Vector2]
					for tile in active:
						var neighbors := 0
						for disp in Util.plussign:
							var ntile := tile + disp
							if ntile not in interior or interior[ntile]:
								neighbors += 1
						var togglestate := neighbors >= 3
						if togglestate != interior[tile]:
							changes.append(tile)
							for disp in Util.plussign:
								var ntile := tile + disp
								if ntile in interior:
									newactive[ntile] = true
					for tile in changes:
						interior[tile] = not interior[tile] or iteration == iterquant - 1
					active = newactive
				var flooded := Util.floodfill(interior)
				if not flooded:
					print("... ... you don't understand")
					continue
				flooded.shuffle()
				var largestflood: Array[Vector2]
				for flood in flooded:
					if flood.size() > largestflood.size():
						largestflood = flood
				if largestflood.size() < minarea:
					print("... ... it's every place that ever was")
				var connective := true
				for hatch in hatches:
					if hatch not in largestflood:
							connective = false
				if not connective:
					print("... ... it's massive in there")
					continue
				break
			for tile in interior:
				grid[tile] = interior[tile]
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

func backrooms() -> void:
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
