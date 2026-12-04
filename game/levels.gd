extends RefCounted
## Each segment is [width, rise, gap after it]. Feature locations are
## relative to a segment so editing an early segment keeps later props aligned.

const ZONES := [["苔原", "Mosswild"], ["幽洞", "Hollowdeep"], ["风岭", "Windreach"], ["烬塔", "Ashspire"]]
const STAGES := [
	[["初火","First Ember"], [[16,0,2],[13,0,2],[12,1,2],[13,0,0]], [], [], [], -1],
	[["石阶","Stone Steps"], [[11,0,2],[7,1,2],[7,2,3],[8,0,2],[6,2,2],[11,0,0]], [], [], [], -1],
	[["绿泥","Moss Slimes"], [[11,0,2],[9,0,2],[8,1,3],[9,0,3],[10,1,2],[10,0,0]], [[1,4],[3,4],[4,5]], [], [], -1],
	[["溪口","Brook Crossing"], [[10,0,3],[7,0,4],[6,1,3],[10,0,4],[6,1,4],[8,2,3],[10,0,0]], [[3,5],[5,4]], [], [], 3],
	[["高丘","High Meadow"], [[11,0,3],[7,2,4],[6,1,3],[9,3,4],[8,1,4],[5,2,4],[8,0,3],[10,1,0]], [[1,4],[3,4],[4,4],[6,4]], [], [], 4],
	[["洞口","Into the Hollow"], [[13,0,3],[10,1,3],[8,0,4],[11,2,3],[8,0,4],[11,1,0]], [[2,4],[4,4]], [[0,7,1],[1,5,1],[3,5,2]], [], 3],
	[["荆石","Thornstone"], [[12,0,3],[9,1,4],[8,0,3],[12,2,4],[7,1,4],[9,2,4],[11,0,0]], [[2,4],[4,4]], [[0,7,2],[1,4,2],[3,7,2],[5,4,2]], [], 3],
	[["深井","Deep Shaft"], [[11,1,4],[8,3,4],[7,1,4],[8,3,4],[10,0,4],[7,2,4],[9,0,0]], [[2,4],[4,7]], [[1,4,1],[4,3,2],[5,4,2]], [], 4],
	[["回声","Echo Gallery"], [[11,0,4],[8,2,4],[6,3,4],[10,1,4],[6,2,4],[8,3,4],[10,0,4],[10,1,0]], [[1,4],[3,6,1],[5,4],[6,6,1]], [[0,7,1],[3,3,1],[6,3,2]], [], 3],
	[["紫影","Violet Watch"], [[12,0,4],[9,2,4],[7,1,4],[8,3,4],[10,0,5],[7,1,4],[8,3,4],[10,1,0]], [[1,5,1],[2,4],[3,4,1],[5,4,1],[6,4,1]], [[0,7,2],[4,5,3],[7,4,2]], [], 4],
	[["风道","Windward"], [[12,0,8],[10,1,3],[8,1,9],[12,0,4],[8,1,8],[10,0,0]], [[1,6],[4,4]], [], [[0,1,0],[2,2,1],[4,1,0]], 3],
	[["云梯","Cloud Ladder"], [[12,0,8],[9,2,4],[7,1,9],[10,3,4],[8,1,9],[8,2,4],[10,0,0]], [[1,5],[4,4,1]], [[3,5,2]], [[0,1,1],[2,2,1],[4,2,0]], 3],
	[["悬桥","Hanging Bridge"], [[11,1,9],[8,0,4],[8,2,10],[10,1,4],[6,2,9],[8,3,4],[10,1,0]], [[2,4,1],[5,4,1]], [[1,4,2],[3,5,2]], [[0,1,0],[2,2,0],[4,3,1]], 3],
	[["逆风","Headwind"], [[12,0,10],[7,2,4],[8,1,9],[10,3,4],[6,1,10],[8,2,4],[8,3,9],[10,1,0]], [[1,4,1],[3,6],[5,4,1]], [[0,7,2],[3,3,1],[7,4,2]], [[0,1,0],[2,2,1],[4,2,0],[6,2,1]], 3],
	[["云顶","Crown of Clouds"], [[11,1,9],[7,3,4],[7,2,10],[10,0,5],[6,1,10],[7,3,4],[8,2,10],[11,1,0]], [[1,4,1],[3,6,1],[5,4,1]], [[0,7,2],[3,3,1],[6,4,2],[7,6,2]], [[0,2,1],[2,2,0],[4,1,0],[6,2,0]], 3],
	[["灰门","Ash Gate"], [[12,0,5],[7,1,10],[7,3,5],[10,2,10],[6,1,5],[8,2,10],[7,3,5],[11,0,0]], [[1,4,1],[2,4],[4,3,1],[6,4,1]], [[0,7,2],[3,5,2],[5,4,2],[7,5,2]], [[1,2,0],[3,2,0],[5,2,1]], 3],
	[["火脊","Cinder Ridge"], [[12,1,10],[7,2,5],[7,3,10],[10,1,5],[6,2,10],[8,3,5],[7,1,10],[10,2,0]], [[2,4,1],[3,7,1],[5,5,1],[7,6]], [[0,7,3],[1,4,2],[3,3,2],[4,3,2],[6,4,2]], [[0,2,0],[2,2,0],[4,2,1],[6,1,0]], 3],
	[["断塔","Broken Tower"], [[11,0,11],[7,2,5],[6,3,10],[10,0,5],[6,1,11],[7,2,5],[6,3,10],[10,1,0]], [[1,4,1],[3,7,1],[5,4,1],[7,6,1]], [[0,7,2],[2,3,2],[3,3,2],[4,3,2],[6,3,2]], [[0,1,0],[2,2,0],[4,1,0],[6,2,0]], 3],
	[["余烬","Last Cinders"], [[12,1,11],[6,2,5],[7,3,11],[10,1,5],[6,2,11],[7,3,5],[6,1,11],[9,2,5],[10,0,0]], [[1,3,1],[3,7,1],[5,4,1],[7,5,1]], [[0,7,3],[2,3,2],[3,3,2],[4,3,2],[6,3,2],[8,4,2]], [[0,2,0],[2,2,0],[4,2,0],[6,1,0]], 3],
	[["星火之巅","Ember Summit"], [[12,0,11],[6,2,5],[7,3,11],[8,1,5],[10,2,11],[6,3,5],[7,1,11],[6,2,5],[7,3,11],[12,1,0]], [[1,3,1],[3,5,1],[4,7,1],[6,4,1],[7,3,1],[9,6,1]], [[0,7,3],[2,3,2],[3,3,1],[4,3,2],[5,3,2],[8,3,2],[9,3,2]], [[0,1,0],[2,2,0],[4,2,0],[6,1,0],[8,2,0]], 4],
]

static func build(index: int) -> Dictionary:
	var stage: Array = STAGES[index]
	var tiles: Array = stage[1]
	var result := {"name": stage[0], "zone": int(index / 5.0), "land": [], "coins": [],
		"slimes": [], "spikes": [], "lifts": [], "fruit": []}
	var x := 0.0
	for i in tiles.size():
		var row: Array = tiles[i]
		var height: float = 450.0 - row[1] * 32.0
		var width: float = row[0] * 32.0
		var ledge := Rect2(x, height, width, 600)
		result.land.append(ledge)
		if i < tiles.size() - 1:
			var gap: float = row[2] * 32.0
			for j in range(3):
				var ratio := (j + 1) * 0.25
				var next_height: float = 450.0 - tiles[i + 1][1] * 32.0
				result.coins.append(Vector2(ledge.end.x + gap * ratio,
					lerpf(height, next_height, ratio) - 54.0 - sin(ratio * PI) * 28.0))
		for offset in [2, row[0] - 2]:
			result.coins.append(Vector2(x + offset * 32 + 16, height - 45))
		x = ledge.end.x + row[2] * 32.0

	for item: Array in stage[2]:
		var land: Rect2 = result.land[item[0]]
		result.slimes.append({"at": Vector2(land.position.x + item[1] * 32.0, land.position.y),
			"range": (21.0 if index < 5 else 26.0), "purple": item.size() == 3})
	for item: Array in stage[3]:
		var land: Rect2 = result.land[item[0]]
		result.spikes.append(Rect2(land.position.x + item[1] * 32, land.position.y - 13, item[2] * 32, 13))
	for item: Array in stage[4]:
		var land: Rect2 = result.land[item[0]]
		var landing: Rect2 = result.land[item[0] + 1]
		var gap := landing.position.x - land.end.x
		var y := (land.position.y + landing.position.y) * 0.5 + 8.0
		var travel := gap * 0.20 if item[2] == 0 else 0.0
		var center := Vector2(land.end.x + gap * 0.5, y)
		result.lifts.append({"center": center, "span": travel, "vertical": item[2] == 1,
			"phase": item[1] * 0.70, "speed": 1.3 + float(index - 10) * 0.09,
			"width": (112.0 if index < 15 else 96.0)})
		var kept: Array = []
		for coin: Vector2 in result.coins:
			if coin.x < land.end.x or coin.x > landing.position.x:
				kept.append(coin)
		kept.append(center - Vector2(0, 70 if item[2] == 0 else 22))
		result.coins = kept

	var first: Rect2 = result.land.front()
	var last: Rect2 = result.land.back()
	result.spawn = Vector2(48, first.position.y)
	result.goal = Vector2(last.end.x - 72, last.position.y)
	result.width = last.end.x
	result.checkpoint = Vector2.ZERO
	if stage[5] >= 0:
		var rest: Rect2 = result.land[stage[5]]
		result.checkpoint = rest.position + Vector2(54, 0)
		result.fruit.append(rest.position + Vector2(56, -53))
	return result
