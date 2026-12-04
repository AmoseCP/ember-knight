extends SceneTree
## Run after importing the project: godot --headless --script res://tests/check_assets.gd

const Atlas := preload("res://game/atlas.gd")
const Levels := preload("res://game/levels.gd")
const World := preload("res://game/world.gd")
const Game := preload("res://game/main.gd")

var cells: Dictionary[Vector2i, bool] = {}
var fruit_cells: Dictionary[Vector2i, bool] = {}
var passed := true

func _initialize() -> void:
	for i in Levels.STAGES.size():
		_count_map_art(i)
	_check_world_tiles()
	_check_fruit()
	_check_knight_idle()
	_check_files()
	quit(0 if passed else 1)

func _count_map_art(index: int) -> void:
	var stage := Levels.build(index)
	for col: int in Atlas.GROUND_COLUMNS[stage.zone]:
		_count_region(Rect2i(col, 0, 1, 2))
	for deck: Dictionary in stage.decks:
		if deck.material.begins_with("rope"):
			var row: int = Atlas.ROPE_ROWS.get(deck.material, stage.zone % 3)
			_count_region(Rect2i(9, row, 3, 1))
	for prop: Dictionary in stage.props:
		if Atlas.MOTIFS.has(prop.kind):
			for part: Array in Atlas.MOTIFS[prop.kind]:
				_count_region(Rect2i(part[0], part[1], part[2], part[3]))
	if not stage.liquid.is_empty():
		var palette: Array = Atlas.POOLS[stage.liquid]
		_count_region(Rect2i(palette[0], palette[1], 2, 1))
		_count_region(Rect2i(palette[0], palette[1] + 1, 1, 1))
	for cascade: Dictionary in stage.cascades:
		_count_region(Rect2i(cascade.column, 9, 1, 7))
	for cache: Dictionary in stage.caches:
		cells[Vector2i(cache.cell)] = true
	for pickup: Dictionary in stage.fruit:
		if pickup.potion:
			cells[Vector2i(pickup.cell)] = true
		else:
			fruit_cells[Vector2i(pickup.cell)] = true

func _count_region(region: Rect2i) -> void:
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			cells[Vector2i(x, y)] = true

func _populated_cells(path: String) -> Array[Vector2i]:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	var found: Array[Vector2i] = []
	if image == null:
		_fail("Could not load " + path)
		return found
	for y in range(0, image.get_height(), Atlas.TILE):
		for x in range(0, image.get_width(), Atlas.TILE):
			var tile := image.get_region(Rect2i(x, y, Atlas.TILE, Atlas.TILE))
			if tile.get_used_rect().has_area():
				found.append(Vector2i(floori(float(x) / Atlas.TILE), floori(float(y) / Atlas.TILE)))
	return found

func _check_world_tiles() -> void:
	var populated := _populated_cells(Atlas.TEXTURE.resource_path)
	var used := 0
	for cell in populated:
		if cells.has(cell):
			used += 1
		else:
			_fail("World tile missing from the maps: %s" % cell)
	print("World tiles assigned to maps: %d/%d" % [used, populated.size()])

func _check_fruit() -> void:
	var populated := _populated_cells(World.FRUIT.resource_path)
	var used := 0
	for cell in populated:
		if fruit_cells.has(cell):
			used += 1
		else:
			_fail("Fruit sprite missing from the maps: %s" % cell)
	print("Fruit assigned to maps: %d/%d" % [used, populated.size()])

func _check_files() -> void:
	var resources := [Atlas.TEXTURE, World.PLATFORM, World.KNIGHT, World.COIN, World.FRUIT, World.GREEN,
		World.PURPLE, Game.BRAND, Game.PIXEL, Game.PIXEL_REGULAR, Game.LOCAL_FONT, Game.MUSIC] + Game.SOUNDS.values()
	var used := [ProjectSettings.get_setting("application/config/windows_native_icon")]
	for resource: Resource in resources:
		used.append(resource.resource_path)
	var registered := 0
	for directory in ["brand", "fonts", "music", "sounds", "sprites"]:
		for filename in DirAccess.get_files_at("res://assets/" + directory):
			if filename.get_extension() in ["png", "ico", "ttf", "otf", "mp3", "wav"]:
				var path := "res://assets/%s/%s" % [directory, filename]
				registered += 1
				if not used.has(path):
					_fail("Game asset missing from the runtime or export settings: " + path)
	print("Playable asset files registered: %d" % registered)

func _check_knight_idle() -> void:
	var clip: AtlasTexture = World.KNIGHT_IDLE
	var frame_size: int = World.KNIGHT_FRAME_SIZE
	if clip.atlas != World.KNIGHT or clip.region != Rect2(0, 0, 4 * frame_size, frame_size):
		_fail("The idle clip must end before the sprite sheet's IDLE label.")
		return
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(World.KNIGHT.resource_path))
	if sheet == null:
		_fail("Could not read the knight sprite sheet.")
		return
	for frame in range(4):
		var bounds := sheet.get_region(Rect2i(frame * frame_size, 0, frame_size, frame_size)).get_used_rect()
		if not bounds.has_area() or bounds.position.x < 8 or bounds.end.x > 24:
			_fail("Unexpected pixels in knight idle frame %d." % frame)
	print("Checked all four knight idle frames against the source artwork")

func _fail(message: String) -> void:
	passed = false
	push_error(message)
