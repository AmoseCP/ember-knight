extends RefCounted
## World atlas coordinates. Each motif piece specifies its source rectangle in
## tiles, a bottom-center position offset in pixels, and its display scale.

const TEXTURE := preload("res://assets/sprites/world_tileset.png")
const TILE := 16
const GROUND_COLUMNS := [[0,1],[2,3],[6,8],[4,5],[0,1],[2,3],[7,8],[4,5],[0,1],[2,3],[7,8],[4,5]]
const TERRAIN_STYLES := {"blue_ice": [6, 8]}
const ROPE_ROWS := {"rope_moss": 0, "rope_sand": 1, "rope_ash": 2}

const MOTIFS := {
	"green_cypress": [[0,3,1,3,0,0,3.0]],
	"green_crown": [[1,3,1,1,0,0,3.0]],
	"garden": [[1,4,1,1,-30,0,2.5],[1,6,1,1,0,0,2.3],[1,5,1,1,28,0,2.0]],
	"flower": [[1,6,1,1,-13,0,2.5],[1,6,1,1,16,0,1.8]],
	"sun_cypress": [[5,3,1,3,0,0,3.1]],
	"teal_cypress": [[6,3,1,3,0,0,3.1]],
	"ochre_shrubs": [[5,6,1,1,-28,0,2.7],[5,7,1,1,10,0,2.3],[5,8,1,1,35,0,2.0]],
	"teal_shrubs": [[6,6,1,1,-28,0,2.7],[6,7,1,1,10,0,2.3],[6,8,1,1,35,0,2.0]],
	"pumpkin": [[4,8,1,1,0,0,2.7]],
	"pumpkin_patch": [[4,8,1,1,-28,0,2.1],[4,8,1,1,1,0,3.0],[5,8,1,1,29,0,2.0]],
	"palm": [[3,7,1,2,0,0,2.5],[2,4,3,3,0,-71,2.5]],
	"timber": [[2,8,1,1,-13,0,2.2],[2,8,1,1,12,0,2.2],[2,8,1,1,0,-15,1.8]],
	"scarlet_fungi": [[7,5,1,1,-15,0,2.8],[8,5,1,1,22,0,2.2]],
	"gold_fungi": [[7,6,1,1,-15,0,2.8],[8,6,1,1,22,0,2.2]],
	"violet_fungi": [[7,7,1,1,-15,0,2.8],[8,7,1,1,22,0,2.2]],
	"teal_fungi": [[7,8,1,1,-15,0,2.8],[8,8,1,1,22,0,2.2]],
	"oak_gate": [[9,3,1,1,-39,0,2.4],[7,3,1,1,0,0,3.3],[9,3,1,1,38,0,2.4]],
	"sun_gate": [[5,6,1,1,-40,0,2.4],[7,3,1,1,0,0,3.3],[8,3,1,1,39,0,2.5]],
	"sand_store": [[9,3,1,1,-38,0,2.4],[7,3,1,1,0,0,3.3],[2,8,1,1,39,0,2.4]],
	"ice_gate": [[6,8,1,1,-39,0,2.0],[7,3,1,1,0,0,3.3],[8,3,1,1,38,0,2.4]],
	"furnace_door": [[9,4,1,1,-38,0,2.4],[7,4,1,1,0,0,3.3],[9,4,1,1,38,0,2.4]],
	"blue_sign": [[8,3,1,1,0,0,2.6]],
	"red_sign": [[8,4,1,1,0,0,2.6]],
	"blue_fence": [[9,3,1,1,-17,0,2.3],[9,3,1,1,17,0,2.3]],
	"red_fence": [[9,4,1,1,-17,0,2.3],[9,4,1,1,17,0,2.3]],
}

const POOLS := {
	"water": [4, 9, Color("#13799b")],
	"cold_water": [6, 9, Color("#466b95")],
	"mire": [4, 11, Color("#87427e")],
	"lava": [4, 13, Color("#bb5634")],
}

static func draw_tile(canvas: CanvasItem, cell: Vector2, dest: Rect2, tint := Color.WHITE) -> void:
	canvas.draw_texture_rect_region(TEXTURE, dest, Rect2(cell * TILE, Vector2.ONE * TILE), tint)

static func draw_motif(canvas: CanvasItem, kind: String, at: Vector2) -> void:
	for part: Array in MOTIFS[kind]:
		var region := Rect2(part[0] * TILE, part[1] * TILE, part[2] * TILE, part[3] * TILE)
		var size := region.size * float(part[6])
		var origin := (at + Vector2(part[4], part[5]) - Vector2(size.x * 0.5, size.y)).round()
		canvas.draw_texture_rect_region(TEXTURE, Rect2(origin, size), region)

static func draw_rope(canvas: CanvasItem, rect: Rect2, style: String, zone: int) -> void:
	var row: int = ROPE_ROWS.get(style, zone % 3)
	var count := maxi(3, roundi(rect.size.x / 32.0))
	var piece := rect.size.x / count
	var left := rect.position
	var right := Vector2(rect.end.x, left.y)
	var sag := (left + right) * 0.5 + Vector2(0, 31)
	var ink := Color("#6a5253")
	canvas.draw_polyline(PackedVector2Array([left + Vector2(0, 8), sag, right + Vector2(0, 8)]), ink, 3)
	for i in count:
		var cell := 9 if i == 0 else (11 if i == count - 1 else 10)
		draw_tile(canvas, Vector2(cell, row), Rect2(Vector2(left.x + i * piece, left.y), Vector2(piece, 30)))
	for post in [left, right - Vector2(5, 0)]:
		canvas.draw_rect(Rect2(post - Vector2(0, 12), Vector2(5, 19)), Color("#b08361"))

static func draw_cascade(canvas: CanvasItem, cascade: Dictionary, time: float) -> void:
	var origin: Vector2 = cascade.origin
	var width: int = cascade.width
	var column: int = cascade.column
	var tint := Color(1, 1, 1, 0.81)
	var lip := Rect2(origin - Vector2(7, 19), Vector2(width * 32 + 14, 23))
	var rim := Color("#9aa9b5") if column == 3 else Color("#a57d6d")
	canvas.draw_rect(lip, rim.darkened(0.45))
	canvas.draw_rect(Rect2(lip.position, Vector2(lip.size.x, 4)), rim)
	canvas.draw_rect(Rect2(lip.position + Vector2(6, 8), Vector2(lip.size.x - 12, 8)), rim.darkened(0.70))
	for row in range(7):
		for piece in range(width):
			var dest := Rect2(origin.x + piece * 32, origin.y + row * 32, 32, 32)
			draw_tile(canvas, Vector2(column, row + 9), dest, tint)
			if row in [1, 3, 5]:
				var gleam := fposmod(time * 38.0 + piece * 17.0 + row * 5.0, 24.0)
				canvas.draw_rect(Rect2(dest.position + Vector2(4.0 + gleam * 0.30, gleam), Vector2(2, 7)),
					Color(1, 1, 1, 0.26))
	for i in range(5):
		var glint := fposmod(time * 23.0 + i * 7.0, 34.0)
		var at := origin + Vector2(i * width * 7.0 - 6.0 + glint * 0.3, 227.0 - glint * 0.4)
		canvas.draw_rect(Rect2(at.round(), Vector2(4, 2)), Color(1, 1, 1, 0.4 - glint * 0.008))

static func draw_pool(canvas: CanvasItem, kind: String, x: float, y: float, time: float) -> void:
	var palette: Array = POOLS[kind]
	var col: int = palette[0]
	var row: int = palette[1]
	canvas.draw_rect(Rect2(x, y + 15, 1056, 150), palette[2])
	for i in range(33):
		var left := x + i * 32
		var ripple := roundf(sin(left * 0.03 + time * 3.0) * 2.0)
		draw_tile(canvas, Vector2(col, row + 1), Rect2(left, y + 25, 32, 32))
		draw_tile(canvas, Vector2(col, row), Rect2(left, y + ripple, 32, 32))
		if i % 3 == 1:
			draw_tile(canvas, Vector2(col + 1, row), Rect2(left, y - 20 - ripple, 32, 32))
