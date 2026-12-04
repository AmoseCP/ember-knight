extends RefCounted
## Map coordinates are in tiles. A surface is [left, width, elevation, material?].
## Bare surfaces are solid ground. Named materials are thin, one-way platforms.
## Route entries are surface indices. Negative entries refer to lifts (-1 is lift 0).
## Lifts are [center x, elevation, width, horizontal travel, vertical travel].
## Spawn, goal and checkpoints are [surface index, offset from left].

const TILE_SIZE := 32.0
const GROUND_Y := 480.0
const Atlas := preload("res://game/atlas.gd")
const Expansion := preload("res://game/expansion.gd")
const SkyTrails := preload("res://game/sky_trails.gd")
const STAGES_PER_ZONE := 5
const ZONES := [["苔原", "Mosswild"], ["幽洞", "Hollowdeep"], ["风岭", "Windreach"], ["烬塔", "Ashspire"],
	["花果谷", "Orchard Vale"], ["琥珀洲", "Amber Reach"], ["霜镜湖", "Frostmirror"], ["虹火遗迹", "Prism Ruins"],
	["菌语林", "Sporewood"], ["浮羽湾", "Feather Havens"], ["冰穹", "Glacier Canopy"], ["暮翼群岛", "Twilight Isles"]]

const FIRST_STAGES := [
	# A walkable grove, two low steps, and a short bridge into the first ruin.
	{"name": ["初火", "First Ember"],
		"surfaces": [[0,12,0],[12,4,1],[16,6,2],[22,7,0],[31,4,0,"wood"],[37,8,0]],
		"route": [0,1,2,3,4,5], "props": [[5,0,"oak"],[19,2,"stone"],[39,0,"arch"]]},
	# A continuous stair climbs to a broad terrace. The way down uses offset balconies.
	{"name": ["石阶", "Stone Steps"],
		"surfaces": [[0,7,0],[7,3,1],[10,3,2],[13,3,4],[16,3,6],[19,9,7],
			[29,4,5,"stone"],[35,4,3,"stone"],[40,11,0],[19,5,10,"leaf"]],
		"route": [0,1,2,3,4,5,6,7,8], "props": [[4,0,"stone"],[23,7,"arch"],[44,0,"oak"]]},
	# Two routes through one grove: patrols in the valley, collectibles in the canopy.
	{"name": ["绿泥", "Moss Slimes"],
		"surfaces": [[0,38,0],[39,9,2],[6,5,2,"leaf"],[12,5,4,"leaf"],[19,4,4,"leaf"],
			[25,6,3,"leaf"],[33,3,2,"leaf"]],
		"route": [0,2,3,4,5,6,1], "slimes": [[0,9],[0,17],[0,26],[0,34],[1,4]],
		"props": [[9,0,"oak"],[22,0,"oak"],[33,0,"oak"],[42,2,"stone"]]},
	# Flat stepping stones break the first stream; a wooden bridge spans the second.
	{"name": ["溪口", "Brook Crossing"],
		"surfaces": [[0,9,0],[12,3,0],[18,2,1],[23,3,0],[30,9,1],[41,8,1,"wood"],[51,10,0]],
		"route": [0,1,2,3,4,5,6], "checkpoint": [4,3], "slimes": [[4,6],[6,4]],
		"liquid": "water", "props": [[6,0,"reeds"],[14,0,"reeds"],[34,1,"oak"],[56,0,"reeds"]]},
	# Raised mesas and a canopy staircase. The final beacon is above the plain.
	{"name": ["高丘", "High Meadow"],
		"surfaces": [[0,9,0],[11,5,2],[18,4,4],[23,6,6],[26,5,8,"leaf"],[33,4,10,"leaf"],
			[39,7,11,"leaf"],[49,8,12],[31,13,0]],
		"route": [0,1,2,3,4,5,6,7], "checkpoint": [3,2], "slimes": [[2,2],[6,4],[8,5]],
		"props": [[13,2,"oak"],[34,10,"banner"],[53,12,"arch"]]},
	# Follow the broken ramp down into a cavern and cross the rubble floor.
	{"name": ["洞口", "Into the Hollow"],
		"surfaces": [[0,10,9],[12,6,7,"stone"],[20,4,5,"stone"],[24,5,3],[29,14,0],
			[34,4,2,"stone"],[44,6,1],[52,8,3],[61,8,3]],
		"route": [0,1,2,3,4,5,6,7,8], "checkpoint": [4,2], "spikes": [[4,5,2],[7,3,1]],
		"slimes": [[4,11],[8,4]], "props": [[5,9,"arch"],[26,3,"crystal"],[38,0,"crystal"],[65,3,"arch"]]},
	# A continuous bed of spikes with an uneven path of stone slabs above it.
	{"name": ["荆石", "Thornstone"],
		"surfaces": [[0,12,0],[12,36,0],[48,12,0],[11,4,2,"stone"],[17,4,3,"stone"],
			[24,4,5,"stone"],[30,2,4,"stone"],[35,5,3,"stone"],[43,3,2,"stone"]],
		"route": [0,3,4,5,6,7,8,2], "checkpoint": [5,2], "spikes": [[1,0,36]],
		"slimes": [[4,2],[7,2],[2,6]], "props": [[9,0,"crystal"],[26,5,"stone"],[53,0,"crystal"]]},
	# A compact vertical shaft: terraces alternate sides all the way to the rim.
	{"name": ["深井", "Deep Shaft"],
		"surfaces": [[0,13,0],[11,5,2,"stone"],[6,5,4,"stone"],[12,5,6,"stone"],
			[18,5,8,"stone"],[12,5,10,"stone"],[6,5,12,"stone"],[11,5,14,"stone"],
			[18,5,16,"stone"],[24,7,18]],
		"route": [0,1,2,3,4,5,6,7,8,9], "checkpoint": [5,2],
		"spikes": [[3,3,1],[8,3,1]], "slimes": [[2,2],[7,2]],
		"props": [[5,0,"arch"],[22,8,"crystal"],[7,12,"crystal"],[28,18,"arch"]]},
	# Alternate between pockets of low ground and a narrow gallery above the gaps.
	{"name": ["回声", "Echo Gallery"],
		"surfaces": [[0,14,0],[9,7,3,"stone"],[18,8,4,"stone"],[28,8,0],
			[36,3,2,"stone"],[41,11,2,"stone"],[52,5,0],[57,8,3,"stone"],[67,11,1],
			[40,5,5,"stone"],[47,5,6,"stone"]],
		"route": [0,1,2,3,4,9,10,6,7,8], "checkpoint": [3,3],
		"spikes": [[3,4,2],[5,4,3],[8,3,2]], "slimes": [[2,4],[6,2],[7,4]],
		"props": [[5,0,"arch"],[21,4,"chain"],[44,5,"chain"],[74,1,"crystal"]]},
	# The towers are broad but guarded by purple jumpers, with a high stone exit.
	{"name": ["紫影", "Violet Watch"],
		"surfaces": [[0,8,0],[9,8,2],[19,6,4],[24,6,6,"stone"],[32,7,5],[40,5,3,"stone"],
			[47,11,3],[57,5,5,"stone"],[64,6,7],[71,8,9]],
		"route": [0,1,2,3,4,5,6,7,8,9], "checkpoint": [6,3],
		"spikes": [[1,4,2],[4,3,2],[9,2,2]], "slimes": [[2,3,1],[3,3,1],[6,7,1],[8,3,1]],
		"props": [[13,2,"banner"],[34,5,"arch"],[53,3,"crystal"],[77,9,"banner"]]},
	# A pair of long ferry rides, with room to learn timing at either pier.
	{"name": ["风道", "Windward"],
		"surfaces": [[0,12,3],[26,11,3],[55,10,4],[67,9,3]],
		"route": [0,-1,1,-2,2,3], "checkpoint": [1,3],
		"lifts": [[19,3,4,5,0],[46,4,4,6,0]], "slimes": [[2,5]],
		"props": [[10,3,"wind"],[34,3,"wind"],[59,4,"banner"]]},
	# Two elevators reach a series of high shelves; the last crossing steps down.
	{"name": ["云梯", "Cloud Ladder"],
		"surfaces": [[0,8,0],[12,5,7,"beam"],[18,7,8],[29,5,15,"beam"],[35,7,16],
			[44,4,14,"beam"],[50,9,12]],
		"route": [0,-1,1,2,-2,3,4,5,6], "checkpoint": [2,3],
		"lifts": [[10,3,3,0,3],[27,11,3,0,3]], "spikes": [[4,3,2]], "slimes": [[2,5],[6,5,1]],
		"props": [[7,0,"wind"],[21,8,"chain"],[39,16,"wind"],[55,12,"arch"]]},
	# Almost the whole map is one ravine, with bridges hung at different heights.
	{"name": ["悬桥", "Hanging Bridge"],
		"surfaces": [[0,9,5],[12,11,5,"rope"],[26,8,7,"rope"],[37,5,4,"rope"],
			[44,8,6,"rope"],[54,4,5,"rope"],[72,9,4]],
		"route": [0,1,2,3,4,5,-1,6], "checkpoint": [4,2],
		"lifts": [[65,5,3,4,0]], "spikes": [[2,5,2],[4,5,1]], "slimes": [[1,6],[3,3,1],[6,4,1]],
		"props": [[13,5,"chain"],[32,7,"chain"],[40,4,"chain"],[48,6,"wind"],[76,4,"arch"]]},
	# A diagonal freight lift sends the route left around the tower, then right over it.
	{"name": ["逆风", "Headwind"],
		"surfaces": [[0,15,0],[19,6,5],[12,5,7,"beam"],[6,5,9,"beam"],[11,6,12,"beam"],
			[20,5,14,"beam"],[28,9,15],[41,8,13],[54,8,15]],
		"route": [0,-1,1,2,3,4,5,6,7,-2,8], "checkpoint": [3,2],
		"lifts": [[17,2,3,2,2],[51,14,3,2,-1]], "spikes": [[1,3,2],[5,3,1],[7,4,2]],
		"slimes": [[4,3,1],[6,5,1]], "props": [[8,9,"wind"],[32,15,"wind"],[57,15,"banner"]]},
	# High island hopping, a long plunge, and a lift back to the crown.
	{"name": ["云顶", "Crown of Clouds"],
		"surfaces": [[0,9,14],[13,4,15,"beam"],[21,5,16],[30,4,14,"beam"],[40,8,7],
			[54,4,13,"beam"],[63,6,14],[75,8,16]],
		"route": [0,1,2,3,4,-1,5,6,-2,7], "checkpoint": [4,3],
		"lifts": [[51,10,3,0,3],[71,15,3,2,1]], "spikes": [[2,2,1],[4,5,2],[6,3,1]],
		"slimes": [[1,2,1],[3,2,1],[5,2,1],[7,5,1]],
		"props": [[6,14,"wind"],[31,14,"chain"],[44,7,"arch"],[80,16,"wind"]]},
	# Fall through the broken gate to a furnace and climb back onto its battlements.
	{"name": ["灰门", "Ash Gate"],
		"surfaces": [[0,11,7],[12,5,5,"stone"],[20,12,0],[25,4,3,"beam"],[34,4,4,"beam"],
			[41,8,5],[51,3,7,"beam"],[57,6,10],[64,8,11],[74,10,9]],
		"route": [0,1,2,3,4,5,6,7,8,9], "checkpoint": [5,2],
		"spikes": [[2,4,6],[5,5,2],[7,3,1],[9,4,2]], "slimes": [[1,2,1],[5,4,1],[8,4,1]],
		"props": [[6,7,"arch"],[21,0,"furnace"],[45,5,"banner"],[68,11,"arch"],[80,9,"furnace"]]},
	# Lava underfoot, with a crooked ridge of narrow basalt pillars.
	{"name": ["火脊", "Cinder Ridge"],
		"surfaces": [[0,10,1],[13,3,2],[19,3,4],[25,2,6],[30,4,4],[37,2,3],[42,8,2],
			[53,3,4],[59,2,6],[64,3,8],[70,3,7],[76,8,6]],
		"route": [0,1,2,3,4,5,6,7,8,9,10,11], "checkpoint": [6,2],
		"liquid": "lava", "spikes": [[4,2,1],[6,5,2],[9,1,1],[11,3,2]], "slimes": [[2,1.5,1],[7,1.5,1],[10,1.5,1]],
		"props": [[5,1,"furnace"],[31,4,"furnace"],[46,2,"banner"],[78,6,"arch"]]},
	# Ascend the two faces of a broken tower, then drop into its split foundations.
	{"name": ["断塔", "Broken Tower"],
		"surfaces": [[0,10,0],[10,4,2,"beam"],[6,4,5,"beam"],[12,4,7,"beam"],
			[18,4,10,"beam"],[12,4,12,"beam"],[18,5,15,"beam"],[26,5,16],
			[37,7,5],[45,6,3],[54,4,7,"beam"],[59,5,10],[67,8,12]],
		"route": [0,1,2,3,4,5,6,7,8,9,-1,10,11,12], "checkpoint": [8,3],
		"lifts": [[52,5,2.5,0,2]], "spikes": [[3,2,1],[6,2,1],[9,3,2],[11,2,1]],
		"slimes": [[2,2,1],[7,2,1],[8,5,1],[12,4,1]],
		"props": [[10,2,"chain"],[20,10,"banner"],[29,16,"arch"],[39,5,"furnace"],[71,12,"arch"]]},
	# Enter from the east; the final stretch is a leftward run across the furnace.
	{"name": ["余烬", "Last Cinders"],
		"surfaces": [[0,10,4],[14,4,5,"beam"],[22,6,7],[32,3,6,"beam"],[40,9,8],
			[53,4,6,"beam"],[62,6,6],[72,3,4,"beam"],[80,10,2],[28,11,1]],
		"spawn": [8,7.5], "goal": [0,2.5], "route": [8,7,6,-1,5,4,3,-2,2,1,0],
		"checkpoint": [4,6], "lifts": [[59,7,2.5,1,1],[29.5,7,2.5,2,0]],
		"liquid": "lava", "spikes": [[9,0,11],[6,2,2],[4,2,2],[2,2,1],[0,5,2]],
		"slimes": [[7,1.5,1],[4,7.5,1],[3,1.5,1],[1,2,1]],
		"props": [[5,4,"arch"],[26,7,"banner"],[45,8,"furnace"],[65,6,"chain"],[87,2,"furnace"]]},
	# A long approach and a lift relay lead to a vertical spiral around the summit.
	{"name": ["星火之巅", "Ember Summit"],
		"surfaces": [[0,10,1],[12,5,3],[19,4,5,"stone"],[24,8,6],[49,9,8],
			[59,4,10,"beam"],[65,5,12,"beam"],[59,4,15,"beam"],[64,4,18,"beam"],
			[70,4,20,"beam"],[77,10,22],[33,6,3,"beam"],[43,4,5,"beam"]],
		"route": [0,1,2,3,-1,11,-2,12,4,5,6,7,8,9,10], "checkpoint": [4,3],
		"lifts": [[33,5,2.5,3,-1],[40,5,2.5,2,1]], "liquid": "lava",
		"spikes": [[1,2,1],[3,3,2],[11,2,2],[4,5,3],[6,2,1],[8,2,1],[10,3,2]],
		"slimes": [[2,2,1],[3,6,1],[5,2,1],[7,2,1],[9,2,1],[10,7,1]],
		"props": [[6,1,"furnace"],[26,6,"arch"],[52,8,"furnace"],[62,15,"chain"],[71,20,"banner"],[84,22,"arch"]]},
]
const CORE_STAGES := FIRST_STAGES + Expansion.STAGES
const STAGES := CORE_STAGES + SkyTrails.STAGES

static func build(index: int) -> Dictionary:
	var stage: Dictionary = STAGES[index]
	var zone := floori(float(index) / STAGES_PER_ZONE)
	var columns: Array = Atlas.TERRAIN_STYLES.get(stage.get("terrain", ""), Atlas.GROUND_COLUMNS[zone])
	var result := {"name": stage.name, "zone": zone, "ground_columns": columns, "land": [], "decks": [],
		"coins": [], "slimes": [], "spikes": [], "lifts": [], "fruit": [], "props": [],
		"caches": [], "cascades": [], "path": [], "width": 960.0, "top": 0.0, "liquid": stage.get("liquid", ""),
		"flight": stage.get("flight", false), "drafts": []}
	var surfaces: Array[Rect2] = []
	for row: Array in stage.surfaces:
		var top := _point(row[0], row[2])
		var deck := row.size() == 4
		var rect := Rect2(top, Vector2(row[1] * TILE_SIZE, 16.0 if deck else GROUND_Y + 120.0 - top.y))
		surfaces.append(rect)
		if deck:
			result.decks.append({"rect": rect, "material": row[3]})
		else:
			result.land.append(rect)
		result.width = maxf(result.width, rect.end.x)
		result.top = minf(result.top, rect.position.y - 285.0)
		for i in range(2, int(row[1]), 4):
			result.coins.append(rect.position + Vector2(i * TILE_SIZE - 12.0, -34.0))
		if row[1] <= 3:
			result.coins.append(Vector2(rect.get_center().x, rect.position.y - 38.0))

	for row: Array in stage.get("lifts", []):
		var center := _point(row[0], row[1])
		var travel := Vector2(row[3], -row[4]) * TILE_SIZE
		var cap: String = row[5] if row.size() > 5 else ""
		result.lifts.append({"center": center, "travel": travel, "width": row[2] * TILE_SIZE,
			"phase": float(result.lifts.size()) * 1.7, "speed": minf(1.45 if not cap.is_empty() else 1.78,
				1.20 + (index - 10) * 0.055), "cap": cap})
		result.top = minf(result.top, center.y - absf(travel.y) - 285.0)
	for row: Array in stage.get("drafts", []):
		var top := _point(row[0], row[1] + row[3])
		result.drafts.append(Rect2(top, Vector2(row[2], row[3]) * TILE_SIZE))
		result.top = minf(result.top, top.y - 120.0)
	for row: Array in stage.get("coins_air", []):
		result.coins.append(_point(row[0], row[1]))

	for row: Array in stage.get("spikes", []):
		var origin := _anchor(surfaces, row)
		result.spikes.append(Rect2(origin - Vector2(0, 13), Vector2(row[2] * TILE_SIZE, 13)))
	for row: Array in stage.get("slimes", []):
		var surface := surfaces[row[0]]
		var margin := minf(row[1] * TILE_SIZE, surface.size.x - row[1] * TILE_SIZE)
		result.slimes.append({"at": _anchor(surfaces, row), "range": clampf(margin - 18.0, 4.0, 28.0),
			"purple": row.size() == 3})
	for row: Array in stage.get("props", []):
		result.props.append({"at": _point(row[0], row[1]), "kind": row[2]})
	for row: Array in stage.get("atlas_props", []):
		result.props.append({"at": _point(row[0], row[1]), "kind": row[2]})
	for row: Array in stage.get("cascades", []):
		result.cascades.append({"origin": _point(row[0], row[1] + 7.0), "column": row[2], "width": row[3]})
	for row: Array in stage.get("fruit_art", []):
		result.fruit.append({"at": _anchor(surfaces, row) - Vector2(0, 35), "cell": Vector2(row[2], row[3]), "potion": false})
	for row: Array in stage.get("potions", []):
		result.fruit.append({"at": _anchor(surfaces, row) - Vector2(0, 33), "cell": Vector2(row[2], row[3]), "potion": true})
	for row: Array in stage.get("caches", []):
		result.caches.append({"at": _anchor(surfaces, row) - Vector2(0, 54), "cell": Vector2(row[2], row[3])})
	for loot: Dictionary in result.fruit + result.caches:
		for coin: Vector2 in result.coins.duplicate():
			if coin.distance_squared_to(loot.at) < 32.0 * 32.0:
				result.coins.erase(coin)

	var route: Array = stage.route
	var last := surfaces[route.back()]
	result.spawn = _anchor(surfaces, stage.get("spawn", [route.front(), 1.5]))
	result.goal = _anchor(surfaces, stage.get("goal", [route.back(), last.size.x / TILE_SIZE - 2.25]))
	result.checkpoint = Vector2.ZERO
	if stage.has("checkpoint"):
		result.checkpoint = _anchor(surfaces, stage.checkpoint)
		if not stage.has("fruit_art") and not stage.has("potions"):
			result.fruit.append({"at": result.checkpoint + Vector2(15, -62), "cell": Vector2(0, 2), "potion": false})
	for spike: Rect2 in result.spikes:
		for coin: Vector2 in result.coins.duplicate():
			if spike.grow(9).has_point(coin + Vector2(0, 28)):
				result.coins.erase(coin)
	result.coin_total = result.coins.size() + result.caches.size()

	var path: Array[Vector2] = [result.spawn]
	for j in range(1, route.size() - 1):
		var step: int = route[j]
		if step < 0:
			path.append(result.lifts[-step - 1].center)
		else:
			var surface := surfaces[step]
			path.append(Vector2(surface.get_center().x, surface.position.y))
	path.append(result.goal)
	result.path = path
	return result

static func _point(x: float, elevation: float) -> Vector2:
	return Vector2(x * TILE_SIZE, GROUND_Y - elevation * TILE_SIZE)

static func _anchor(surfaces: Array[Rect2], row: Array) -> Vector2:
	return surfaces[row[0]].position + Vector2(row[1] * TILE_SIZE, 0)
