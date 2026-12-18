extends Node2D

signal changed
signal cleared
signal sound_requested(event: String)

const RUN := 270.0
const JUMP := 530.0
const GRAVITY := 1270.0
const CAP_JUMP := 680.0
const FLIGHT_TIME := 1.60
const FLIGHT_SPEED := 325.0
const CAMERA_DEAD_ZONE_X := 24.0
const TILE_SIZE := 32
const FLUID_SURFACE := 496.0
const Atlas := preload("res://game/atlas.gd")
const TILE := Atlas.TEXTURE
const BRAND := preload("res://assets/brand/ember.png")
const PLATFORM := preload("res://assets/sprites/platforms.png")
const KNIGHT := preload("res://assets/sprites/knight.png")
const KNIGHT_IDLE := preload("res://game/knight_idle.tres")
const KNIGHT_FRAME_SIZE := 32
const COIN := preload("res://assets/sprites/coin.png")
const FRUIT := preload("res://assets/sprites/fruit.png")
const GREEN := preload("res://assets/sprites/slime_green.png")
const PURPLE := preload("res://assets/sprites/slime_purple.png")
const PALETTES := [
	["#13283e","#426f72","#f8d98e","#365960","#284c55","#1b3b43","#edb46e"],
	["#191b39","#54466c","#e9acf3","#4a3a62","#382c53","#282744","#86c9e2"],
	["#203054","#6d8fa1","#fff0a9","#5a7f96","#405f7e","#30506a","#f1c67f"],
	["#291f3c","#925064","#ffd089","#63394f","#4d2b47","#39243d","#fa946d"],
	["#193643","#78947d","#fbe0a2","#4f7371","#3f6764","#315552","#bce591"],
	["#372b49","#a97769","#ffe2aa","#9b6d64","#805960","#654657","#f7bd78"],
	["#1d3256","#739cb0","#e2f1fb","#597d9c","#466282","#354e71","#a9e2fb"],
	["#321d47","#985174","#ffe3a0","#744164","#633653","#49294b","#f3a3cb"],
	["#17313b","#6a946f","#ffe5a6","#47736b","#375f58","#294b55","#c9e899"],
	["#3b416d","#9cb6bb","#fff0cf","#7c92ae","#677b9b","#486783","#f7d9ab"],
	["#242c50","#7bb3c8","#e1fbfa","#5c8da7","#426f8e","#365976","#8fdfed"],
	["#3a214a","#a4607e","#ffe5a2","#834965","#6b395c","#492a55","#ffc18a"],
]
const SKY_KINDS := [0, 1, 2, 3, 0, 0, 2, 3, 0, 2, 2, 3]
const TOP_PLATFORM_ROWS := [0, 1, 3, 2, 0, 1, 3, 2, 0, 3, 3, 2]
const CAP_ROWS := {"rose": 5, "gold": 6, "plum": 7, "mint": 8}

var stage: Dictionary
var active := false
var showcase := true
var reduced_time := 0.0
var camera_x := 0.0
var camera_y := 0.0
var feet := Vector2.ZERO
var velocity := Vector2.ZERO
var facing := 1.0
var health := 3
var collected := 0
var falls := 0
var checkpoint_lit := false
var rest_spot := Vector2.ZERO
var on_floor := false
var riding := -1
var coyote := 0.0
var buffered := 0.0
var invincible := 0.0
var hurt_flash := 0.0
var roll_time := 0.0
var defeat_time := 0.0
var defeat_position := Vector2.ZERO
var flight_energy := 0.0
var flying := false
var loose_coins: Array
var caches: Array
var fruit: Array
var slimes: Array
var particles: Array = []
var defeated_slimes: Array = []

func load_stage(layout: Dictionary, preview := false) -> void:
	stage = layout
	showcase = preview
	active = not preview
	reduced_time = 0.0
	feet = Vector2(755, 450) if preview else stage.spawn
	facing = -1.0 if not preview and stage.path[1].x < feet.x else 1.0
	velocity = Vector2.ZERO
	camera_x = 0.0 if preview else _camera_x_target()
	camera_y = 0.0 if preview else _camera_y_target()
	rest_spot = stage.spawn
	health = 3
	collected = 0
	falls = 0
	checkpoint_lit = false
	on_floor = true
	riding = -1
	coyote = 0.0
	buffered = 0.0
	invincible = 0.0
	hurt_flash = 0.0
	roll_time = 0.0
	defeat_time = 0.0
	flying = false
	flight_energy = FLIGHT_TIME if stage.flight else 0.0
	loose_coins = stage.coins.duplicate()
	caches = stage.caches.duplicate()
	fruit = stage.fruit.duplicate()
	slimes = stage.slimes.duplicate()
	particles.clear()
	defeated_slimes.clear()
	queue_redraw()
	changed.emit()

func _physics_process(delta: float) -> void:
	_step(delta, Input.get_axis("walk_left", "walk_right"),
		Input.is_action_just_pressed("leap"), Input.is_action_just_released("leap"), Input.is_action_pressed("leap"))

func _step(delta: float, direction: float, jump_pressed: bool, jump_released: bool, jump_held := false) -> void:
	if stage.is_empty() or not (active or showcase):
		return
	var old_time := reduced_time
	reduced_time += delta
	queue_redraw()
	if showcase:
		return
	_update_particles(delta)
	invincible = maxf(0.0, invincible - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	roll_time = maxf(0.0, roll_time - delta)
	defeat_time = maxf(0.0, defeat_time - delta)
	var grounded_for_input := on_floor
	if direction != 0:
		facing = signf(direction)
	if jump_pressed:
		buffered = 0.13
	else:
		buffered = maxf(0.0, buffered - delta)
	coyote = 0.105 if on_floor else maxf(0.0, coyote - delta)

	if riding >= 0:
		feet += _lift_rect(riding, reduced_time).position - _lift_rect(riding, old_time).position
	if buffered > 0.0 and coyote > 0.0:
		var spring: bool = riding >= 0 and not stage.lifts[riding].cap.is_empty()
		velocity.y = -CAP_JUMP if spring else -JUMP
		coyote = 0.0
		buffered = 0.0
		on_floor = false
		riding = -1
		if spring:
			_burst(feet, Color("#f6ab9d"))
		sound_requested.emit("heal" if spring else "jump")
	if jump_released and velocity.y < -215.0:
		velocity.y = -215.0

	var was_flying := flying
	_update_flight(delta, jump_held)
	if flying and not was_flying:
		buffered = 0.0
		sound_requested.emit("heal")
	velocity.x = move_toward(velocity.x, direction * (FLIGHT_SPEED if flying else RUN),
		(2400.0 if grounded_for_input else 1750.0) * delta)
	var before := feet
	feet.x = clampf(feet.x + velocity.x * delta, 14.0, stage.width - 14.0)
	for land: Rect2 in stage.land:
		if before.y > land.position.y + 0.6 and before.y < land.end.y:
			if before.x + 9.0 <= land.position.x and feet.x + 9.0 > land.position.x:
				feet.x = land.position.x - 9.0
				velocity.x = 0.0
			elif before.x - 9.0 >= land.end.x and feet.x - 9.0 < land.end.x:
				feet.x = land.end.x + 9.0
				velocity.x = 0.0

	if not flying:
		velocity.y = minf(760.0, velocity.y + GRAVITY * delta)
	feet.y += velocity.y * delta
	if stage.flight and feet.y < stage.top + 88.0:
		feet.y = stage.top + 88.0
		velocity.y = maxf(0.0, velocity.y)
	on_floor = false
	riding = -1
	if velocity.y >= 0.0:
		for land: Rect2 in stage.land:
			_try_land(land, land.position.y, before.y, -1)
		for deck: Dictionary in stage.decks:
			var surface: Rect2 = deck.rect
			_try_land(surface, surface.position.y, before.y, -1)
		for i in stage.lifts.size():
			_try_land(_lift_rect(i, reduced_time), _lift_rect(i, old_time).position.y, before.y, i)
	if on_floor and stage.flight:
		flight_energy = FLIGHT_TIME
		flying = false

	if feet.y > (565.0 if stage.liquid.is_empty() else FLUID_SURFACE + 12.0):
		_recover()
		changed.emit()
	else:
		_interact(before)
	# Follow only the distance beyond the dead zone, with no drift after a stop.
	camera_x = _camera_x_target(CAMERA_DEAD_ZONE_X)
	camera_y = lerpf(camera_y, _camera_y_target(), minf(1.0, delta * 8.0))

func _update_flight(delta: float, jump_held: bool) -> void:
	if not stage.flight or on_floor:
		flying = false
		return
	var in_draft := false
	for column: Rect2 in stage.drafts:
		if column.has_point(feet - Vector2(0, 16)):
			in_draft = true
			break
	if in_draft:
		flight_energy = minf(FLIGHT_TIME, flight_energy + delta * 0.95)
	flying = jump_held and flight_energy > 0.0 and (flying or velocity.y >= -48.0)
	if flying:
		if not in_draft:
			flight_energy = maxf(0.0, flight_energy - delta)
		velocity.y = move_toward(velocity.y, -185.0 if in_draft else -147.0, 1180.0 * delta)

func _camera_x_target(dead_zone := 0.0) -> float:
	var center_x := feet.x - 480.0
	var target := clampf(camera_x, center_x - dead_zone, center_x + dead_zone)
	return clampf(target, 0.0, stage.width - 960.0)

func _camera_y_target() -> float:
	return clampf(feet.y - 305.0, stage.top, 0.0)

func path_progress() -> float:
	var path: Array = stage.path
	var path_length := 0.0
	var best_distance := INF
	var best_progress := 0.0
	for i in range(1, path.size()):
		var start: Vector2 = path[i - 1]
		var segment: Vector2 = path[i] - start
		var nearest := clampf((feet - start).dot(segment) / maxf(1.0, segment.length_squared()), 0.0, 1.0)
		var distance := feet.distance_squared_to(start + segment * nearest)
		var segment_length := segment.length()
		if distance < best_distance:
			best_distance = distance
			best_progress = path_length + segment_length * nearest
		path_length += segment_length
	return best_progress / path_length if path_length > 0.0 else 0.0

func _try_land(surface: Rect2, previous_y: float, before_y: float, lift: int) -> void:
	if before_y > maxf(previous_y, surface.position.y) + 0.8 or feet.y < surface.position.y:
		return
	if feet.x + 9.0 <= surface.position.x or feet.x - 9.0 >= surface.end.x:
		return
	feet.y = surface.position.y
	velocity.y = 0.0
	on_floor = true
	riding = lift

func _interact(before: Vector2) -> void:
	var body := Rect2(feet - Vector2(9, 27), Vector2(18, 26))
	var center := feet - Vector2(0, 15)
	for coin: Vector2 in loose_coins.duplicate():
		if center.distance_squared_to(coin) < 34.0 * 34.0:
			loose_coins.erase(coin)
			collected += 1
			_burst(coin, Color("#ffd17a"))
			sound_requested.emit("coin")
			changed.emit()
	for cache: Dictionary in caches.duplicate():
		if center.distance_squared_to(cache.at) < 33.0 * 33.0:
			caches.erase(cache)
			collected += 1
			_burst(cache.at, Color("#ffd17a"))
			sound_requested.emit("tap")
			changed.emit()
	for pickup: Dictionary in fruit.duplicate():
		if health < 3 and center.distance_squared_to(pickup.at) < 31.0 * 31.0:
			fruit.erase(pickup)
			health = mini(3, health + (2 if pickup.potion else 1))
			_burst(pickup.at, Color("#8fd9f4") if pickup.potion else Color("#9aeb97"))
			sound_requested.emit("heal")
			changed.emit()

	var checkpoint: Vector2 = stage.checkpoint
	if not checkpoint_lit and checkpoint != Vector2.ZERO and absf(feet.x - checkpoint.x) < 42 and absf(feet.y - checkpoint.y) < 34:
		checkpoint_lit = true
		rest_spot = checkpoint
		_burst(checkpoint - Vector2(0, 52), Color("#8fe4ca"))
		sound_requested.emit("heal")
		changed.emit()

	for slime: Dictionary in slimes.duplicate():
		var target := _slime_position(slime)
		var head := target.y - 21.0
		if absf(feet.x - target.x) >= 25.0:
			continue
		if velocity.y > 0.0 and before.y <= head + 6.0 and feet.y >= head:
			slimes.erase(slime)
			defeated_slimes.append({"at": target, "purple": slime.purple, "life": 0.32})
			feet.y = head
			velocity.y = -340.0
			on_floor = false
			roll_time = 0.40
			_burst(target - Vector2(0, 13), Color("#bce08b") if not slime.purple else Color("#ed9bd5"))
			sound_requested.emit("stomp")
		elif body.intersects(Rect2(target - Vector2(14, 21), Vector2(28, 21))):
			_hurt(target.x)
			return
	for spike: Rect2 in stage.spikes:
		if body.intersects(spike.grow(-2.0)):
			_hurt(spike.get_center().x)
			return
	var goal: Vector2 = stage.goal
	var beacon_height := feet.y - goal.y
	if absf(feet.x - goal.x) < 32 and beacon_height >= -104 and beacon_height <= 24:
		active = false
		_burst(goal - Vector2(0, 62), Color("#ffc376"))
		sound_requested.emit("heal")
		cleared.emit()

func _hurt(hazard_x: float) -> void:
	if invincible > 0.0:
		return
	health -= 1
	if health == 0:
		_recover()
	else:
		invincible = 1.05
		hurt_flash = 0.28
		velocity = Vector2((-215.0 if feet.x < hazard_x else 215.0), -315.0)
		on_floor = false
		riding = -1
		sound_requested.emit("hurt")
	changed.emit()

func _recover() -> void:
	falls += 1
	health = 3
	defeat_position = feet
	defeat_time = 0.40
	hurt_flash = 0.0
	roll_time = 0.0
	feet = rest_spot
	camera_x = _camera_x_target()
	camera_y = _camera_y_target()
	velocity = Vector2.ZERO
	on_floor = true
	riding = -1
	coyote = 0.0
	buffered = 0.0
	invincible = 0.65
	flying = false
	flight_energy = FLIGHT_TIME if stage.flight else 0.0
	sound_requested.emit("hurt")

func _lift_rect(i: int, time: float) -> Rect2:
	var lift: Dictionary = stage.lifts[i]
	var cycle := sin(time * float(lift.speed) + float(lift.phase))
	var travel: Vector2 = lift.travel * cycle
	var origin: Vector2 = lift.center + travel - Vector2(float(lift.width) * 0.5, 0)
	return Rect2(origin, Vector2(lift.width, 16))

func _slime_position(slime: Dictionary) -> Vector2:
	var mark: Vector2 = slime.at
	var cycle := reduced_time * (3.2 if slime.purple else 1.9) + mark.x * 0.015
	var hop := maxf(0.0, sin(cycle)) * 32.0 if slime.purple else 0.0
	return mark + Vector2(sin(cycle * 0.58) * float(slime.range), -hop)

func _burst(at: Vector2, tint: Color) -> void:
	for i in 8:
		var angle := i * TAU / 8.0
		particles.append({"pos": at, "vel": Vector2.from_angle(angle) * (50.0 + (i % 3) * 22), "life": 0.45, "color": tint})

func _update_particles(delta: float) -> void:
	for item: Dictionary in particles.duplicate():
		item.life -= delta
		if item.life <= 0.0:
			particles.erase(item)
			continue
		item.pos += item.vel * delta
		item.vel.y += delta * 130.0
	for slime: Dictionary in defeated_slimes.duplicate():
		slime.life -= delta
		if slime.life <= 0.0:
			defeated_slimes.erase(slime)

func _draw() -> void:
	if stage.is_empty():
		return
	var palette: Array = PALETTES[stage.zone]
	_draw_sky(palette)
	draw_set_transform(_camera_offset())
	var visible_area := Rect2(Vector2(camera_x, camera_y), Vector2(960, 540)).grow(64)
	for column: Rect2 in stage.drafts:
		if visible_area.intersects(column):
			_draw_draft(column)
	for cascade: Dictionary in stage.cascades:
		var area := Rect2(cascade.origin, Vector2(cascade.width * TILE_SIZE, 7 * TILE_SIZE))
		if visible_area.intersects(area):
			Atlas.draw_cascade(self, cascade, reduced_time)
	if not stage.liquid.is_empty() and visible_area.end.y >= FLUID_SURFACE:
		_draw_liquid()
	for prop: Dictionary in stage.props:
		if visible_area.grow(100).has_point(prop.at):
			if Atlas.MOTIFS.has(prop.kind):
				Atlas.draw_motif(self, prop.kind, prop.at)
			else:
				_draw_prop(prop)
	for land: Rect2 in stage.land:
		if visible_area.intersects(land):
			_draw_terrain(land)
	for deck: Dictionary in stage.decks:
		if visible_area.intersects(deck.rect):
			_draw_deck(deck.rect, deck.material)
	for i in stage.lifts.size():
		_draw_lift(i)
	for spike: Rect2 in stage.spikes:
		if visible_area.intersects(spike):
			_draw_spikes(spike)
	if not showcase and stage.lifts.is_empty():
		_draw_turn_markers()
	if stage.checkpoint != Vector2.ZERO and not showcase:
		_draw_beacon(stage.checkpoint, checkpoint_lit, false)
	if showcase:
		draw_line(Vector2(0, 445), Vector2(960, 445), Color("#759b87"), 2)
		_draw_beacon(Vector2(826, 450), true, true)
	else:
		_draw_beacon(stage.goal, true, true)
	for coin: Vector2 in loose_coins:
		if not showcase and visible_area.has_point(coin):
			var frame := int(reduced_time * 11.0 + coin.x * 0.02) % 12
			_sprite(COIN, Vector2(frame, 0), 16, Rect2(coin - Vector2(16, 16), Vector2(32, 32)))
	for cache: Dictionary in caches:
		if visible_area.has_point(cache.at):
			Atlas.draw_tile(self, cache.cell, Rect2(cache.at - Vector2(17, 17), Vector2(34, 34)))
	for pickup: Dictionary in fruit:
		if visible_area.has_point(pickup.at):
			_sprite(TILE if pickup.potion else FRUIT, pickup.cell, 16,
				Rect2(pickup.at - Vector2(17, 17), Vector2(34, 34)))
	for slime: Dictionary in slimes:
		var origin := _slime_position(slime)
		if not visible_area.has_point(origin):
			continue
		var frame := int(reduced_time * (9.0 if slime.purple else 6.0)) % 4
		var animation_row := 1 if (slime.purple and origin.y < slime.at.y - 3.0) or (not slime.purple and absf(origin.x - feet.x) < 170.0) else 0
		_sprite(PURPLE if slime.purple else GREEN, Vector2(frame, animation_row), 24,
			Rect2(origin - Vector2(24, 48), Vector2(48, 48)))
	for slime: Dictionary in defeated_slimes:
		var frame := clampi(3 - floori(slime.life * 12.5), 0, 3)
		_sprite(PURPLE if slime.purple else GREEN, Vector2(frame, 2), 24,
			Rect2(slime.at - Vector2(24, 48), Vector2(48, 48)), Color(1, 1, 1, minf(1.0, slime.life * 7.0)))
	for item: Dictionary in particles:
		var tint: Color = item.color
		tint.a = minf(1.0, item.life * 4.0)
		draw_rect(Rect2(item.pos.round(), Vector2(4, 4)), tint)
	if defeat_time > 0.0:
		var frame := clampi(3 - floori(defeat_time * 10.0), 0, 3)
		_sprite(KNIGHT, Vector2(frame, 7), 32,
			Rect2(defeat_position - Vector2(39, 68.5), Vector2(78, 78)), Color(1, 1, 1, minf(1.0, defeat_time * 4.0)))
	if flying:
		_draw_wings()
	if hurt_flash > 0.0 or invincible <= 0.0 or int(reduced_time * 18.0) % 2 == 0:
		_draw_knight()

func _draw_wings() -> void:
	var origin := feet.round() - Vector2(0, 28)
	var flap := sin(reduced_time * 28.0) * 12.0
	for side in [-1, 1]:
		var reach := Vector2(side * 45, -18 + flap)
		var fan := PackedVector2Array([origin + Vector2(0, 8), origin + Vector2(side * 16, -14),
			origin + reach, origin + reach + Vector2(-side * 8, 12), origin + Vector2(side * 19, 9)])
		draw_colored_polygon(fan, Color("#ffdd9ad6"))
		draw_line(origin + Vector2(side * 9, 4), origin + reach, Color("#fff4d9"), 2)
		draw_line(origin + Vector2(side * 20, 8), origin + reach + Vector2(-side * 11, 9), Color("#ffc27b"), 2)

func _draw_draft(column: Rect2) -> void:
	draw_rect(column, Color("#b3e3ef18"))
	draw_rect(Rect2(column.position, Vector2(2, column.size.y)), Color("#b6f0f64c"))
	draw_rect(Rect2(column.end.x - 2, column.position.y, 2, column.size.y), Color("#b6f0f64c"))
	for i in range(17):
		var altitude := fposmod(i * 31.0 + reduced_time * (40.0 + i % 5 * 9.0), column.size.y)
		var x := column.position.x + fposmod(i * 41.0 + 9.0, column.size.x - 8.0)
		var y := column.end.y - altitude
		draw_rect(Rect2(roundf(x), roundf(y), 2, 6.0 + (i % 4) * 3.0), Color("#cbf4f580"))

func _draw_knight() -> void:
	var texture: Texture2D = KNIGHT
	var cell: Vector2
	if hurt_flash > 0.0:
		cell = Vector2(clampi(3 - floori(hurt_flash * 14.3), 0, 3), 6)
	elif roll_time > 0.0:
		cell = Vector2(clampi(7 - floori(roll_time * 20.0), 0, 7), 5)
	elif not on_floor:
		cell = Vector2(4, 2)
	elif absf(velocity.x) > 24.0:
		cell = Vector2(int(reduced_time * 13.0) % 8, 2 if absf(velocity.x) > 150.0 else 3)
	else:
		# The original sheet labels the idle strip just beyond these frames.
		texture = KNIGHT_IDLE
		var frame_count := floori(float(KNIGHT_IDLE.get_width()) / KNIGHT_FRAME_SIZE)
		cell = Vector2(floori(reduced_time * 5.0) % frame_count, 0)
	var sprite_scale := 3.0 if showcase else 2.45
	var size_on_screen := KNIGHT_FRAME_SIZE * sprite_scale
	var origin := feet.round() - Vector2(size_on_screen * 0.5, 28.0 * sprite_scale)
	if facing < 0:
		draw_set_transform(Vector2(roundf(feet.x) * 2.0, 0) + _camera_offset(), 0.0, Vector2(-1, 1))
	_sprite(texture, cell, KNIGHT_FRAME_SIZE, Rect2(origin, Vector2.ONE * size_on_screen))
	draw_set_transform(_camera_offset())

func _camera_offset() -> Vector2:
	return -Vector2(roundf(camera_x), roundf(camera_y))

func _draw_sky(palette: Array) -> void:
	var sky_kind: int = SKY_KINDS[stage.zone]
	var sky_top := Color(palette[0])
	var sky_bottom := Color(palette[1])
	for band in 30:
		draw_rect(Rect2(0, band * 18.0, 960, 18.5), sky_top.lerp(sky_bottom, band / 29.0))
	var sun := Vector2(765 - camera_x * 0.025, 144 if showcase else 110)
	if sky_kind != 1:
		draw_circle(sun, 69 if showcase else 41, Color(palette[2]).darkened(0.22), true, -1, true)
		draw_circle(sun, 62 if showcase else 36, Color(palette[2]), true, -1, true)
		if sky_kind == 3:
			draw_circle(sun + Vector2(9, -8), 29, sky_top, true, -1, true)
	for i in 30:
		var x := fposmod(i * 227.3 - camera_x * 0.09, 1030.0)
		var y := 35.0 + fposmod(i * i * 13.8, 205.0)
		var tint := Color(palette[2])
		tint.a = 0.22 + float(i % 4) * 0.10
		draw_rect(Rect2(roundf(x), roundf(y), 2 if i % 3 else 4, 2 if i % 3 else 4), tint)
	for layer in 3:
		var at := camera_x * (0.10 + layer * 0.14)
		var spacing := 180.0 - layer * 25
		var column := int(floor(at / spacing))
		var offset := fposmod(at, spacing)
		for i in range(-1, 9):
			var pattern := posmod((column + i) * 47 + layer * 23, 81)
			var x := i * spacing - offset
			var y := 247.0 + layer * 53 - pattern
			var ridge := PackedVector2Array([Vector2(x - 1, 540), Vector2(x - 1, y + 76), Vector2(x + spacing * 0.12, y + 48),
				Vector2(x + spacing * 0.33, y + 48), Vector2(x + spacing * 0.52, y), Vector2(x + spacing * 0.69, y),
				Vector2(x + spacing * 0.87, y + 55), Vector2(x + spacing + 1, y + 73), Vector2(x + spacing + 1, 540)])
			draw_colored_polygon(ridge, Color(palette[3 + layer]))
			if layer == 1 and sky_kind != 2:
				_draw_ruin(Vector2(x + 52, y + 66), Color(palette[4]).darkened(0.16), pattern)
	if sky_kind == 1:
		for i in 13:
			var x := fposmod(i * 171.0 - camera_x * 0.13, 1080.0) - 62.0
			var depth := float(posmod(i * 37, 95)) + 71.0
			var point := PackedVector2Array([Vector2(x, 0), Vector2(x + 102, 0),
				Vector2(x + 77, depth * 0.62), Vector2(x + 59, depth), Vector2(x + 27, depth * 0.73)])
			draw_colored_polygon(point, sky_top.darkened(0.26))
			if i % 2 == 0:
				var glint := Vector2(x + 59, depth + 9)
				draw_rect(Rect2(glint, Vector2(3, 8)), Color("#8dcce078"))
	elif sky_kind == 2:
		for i in 8:
			var x := fposmod(i * 173.0 + reduced_time * 7.0 - camera_x * 0.18, 1120.0) - 135.0
			var y := 133.0 + fposmod(i * 67.0, 190.0)
			var mist := Color("#c4d5cf55")
			draw_rect(Rect2(x + 14, y - 7, 75, 7), mist)
			draw_rect(Rect2(x, y, 124, 7), mist)
			draw_rect(Rect2(x + 29, y + 7, 67, 5), mist)
	elif sky_kind == 3:
		for i in 10:
			var x := fposmod(i * 134.0 - camera_x * 0.23, 1060.0) - 70.0
			var height := float(posmod(i * 43, 144)) + 106.0
			_draw_ruin(Vector2(x, 380), Color("#39243d"), int(height))
	var mote := Color(palette[6])
	for i in 17:
		var x := fposmod(i * 179.0 + reduced_time * (6.0 + i % 3) - camera_x * 0.32, 970.0)
		var y := 207.0 + fposmod(i * 63.1 - reduced_time * 8.0, 290.0)
		mote.a = 0.25 + 0.23 * (sin(reduced_time * 1.7 + i) + 1.0)
		draw_rect(Rect2(roundf(x), roundf(y), 2 + i % 3, 2 + i % 2), mote)

func _draw_ruin(at: Vector2, ink: Color, pattern: int) -> void:
	var height := 36.0 + pattern * 0.65
	draw_rect(Rect2(at.x, at.y - height, 39, height + 66), ink)
	for i in 3:
		draw_rect(Rect2(at.x + i * 15, at.y - height - 10, 9, 10), ink)
	draw_rect(Rect2(at.x + 16, at.y - height + 20, 7, 18), ink.lightened(0.20))

func _draw_terrain(land: Rect2) -> void:
	var first := maxi(0, floori((camera_x - land.position.x) / TILE_SIZE) - 1)
	var last := mini(int(land.size.x / TILE_SIZE), first + 34)
	var top_row := maxi(0, floori((camera_y - land.position.y) / TILE_SIZE) - 1)
	var bottom_row := mini(ceili(land.size.y / TILE_SIZE), ceili((camera_y + 540.0 - land.position.y) / TILE_SIZE))
	var columns: Array = stage.ground_columns
	for i in range(first, last):
		var x := land.position.x + i * TILE_SIZE
		for row in range(top_row, bottom_row):
			var tile := Rect2(x, land.position.y + row * TILE_SIZE, TILE_SIZE, TILE_SIZE)
			var col: int = columns[1] if (i + row * 3) % 7 == 0 else columns[0]
			if row == 0:
				Atlas.draw_tile(self, Vector2(col, 0), tile)
			else:
				var tint := Color.WHITE.darkened(minf(0.75, 0.20 + row * 0.11))
				Atlas.draw_tile(self, Vector2(col, 1), tile, tint)
		if top_row == 0 and i > 0 and i < int(land.size.x / TILE_SIZE) - 1 and (i * 7 + int(land.position.x / TILE_SIZE)) % 19 == 0:
			var prop := Vector2(5, 5) if stage.zone != 0 else Vector2(1, 6)
			_sprite(TILE, prop, 16, Rect2(x + 8, land.position.y - 20, 20, 20), Color(1, 1, 1, 0.65))

func _draw_deck(deck: Rect2, material: String) -> void:
	var x := deck.position.x
	var y := deck.position.y
	var width := deck.size.x
	match material:
		"leaf":
			draw_rect(Rect2(x + 5, y + 5, width - 10, 13), Color("#2c5246"))
			for i in int(width / TILE_SIZE):
				_sprite(PLATFORM, Vector2(i % 3, 0), 16, Rect2(x + i * TILE_SIZE, y, TILE_SIZE, TILE_SIZE))
			draw_rect(Rect2(x + width * 0.5 - 6, y + 14, 12, 12), Color("#3e664e"))
		"stone", "snow":
			var col: int = 7 if material == "snow" else stage.ground_columns[0]
			for i in int(width / TILE_SIZE):
				_sprite(TILE, Vector2(col, 0), 16, Rect2(x + i * TILE_SIZE, y, TILE_SIZE, 17), Color("#ded6ce"))
			draw_rect(Rect2(x + 5, y + 15, width - 10, 5), Color("#423951"))
		"wood":
			draw_rect(Rect2(x, y, width, 14), Color("#80624b"))
			draw_rect(Rect2(x, y, width, 3), Color("#efbd82"))
			for rung in int(width / 16.0):
				draw_rect(Rect2(x + rung * 16.0 + 13, y + 3, 2, 9), Color("#574754"))
		"rope", "rope_moss", "rope_sand", "rope_ash":
			Atlas.draw_rope(self, deck, material, stage.zone)
		"beam":
			var cool: bool = SKY_KINDS[stage.zone] == 2
			var rim := Color("#9fcbd7") if cool else Color("#dd987b")
			draw_rect(Rect2(x, y, width, 13), Color("#4d576e") if cool else Color("#694253"))
			draw_rect(Rect2(x, y, width, 3), rim)
			for i in int(width / TILE_SIZE):
				draw_rect(Rect2(x + i * TILE_SIZE + 9, y + 6, 4, 4), rim.darkened(0.13))
				draw_line(Vector2(x + i * TILE_SIZE + 24, y + 12), Vector2(x + i * TILE_SIZE + 30, y + 21), rim.darkened(0.55), 3.0)

func _draw_liquid() -> void:
	var x := floorf(camera_x / 32.0) * 32.0 - 32.0
	Atlas.draw_pool(self, stage.liquid, x, FLUID_SURFACE, reduced_time)

func _draw_prop(prop: Dictionary) -> void:
	var at: Vector2 = prop.at
	var ink := Color(PALETTES[stage.zone][4]).darkened(0.16)
	match prop.kind:
		"oak":
			draw_rect(Rect2(at - Vector2(11, 86), Vector2(22, 86)), Color("#524256"))
			draw_rect(Rect2(at - Vector2(7, 78), Vector2(4, 76)), Color("#705859"))
			for part in [Rect2(-57, -114, 114, 54), Rect2(-41, -132, 82, 52), Rect2(-20, -146, 50, 49)]:
				draw_rect(Rect2(at + part.position, part.size), Color("#325752").lightened(absf(part.position.y) * 0.001))
			draw_rect(Rect2(at - Vector2(33, 122), Vector2(24, 5)), Color("#6b9c74"))
		"arch":
			for side in [-1, 1]:
				draw_rect(Rect2(at.x + side * 41 - 9, at.y - 100, 18, 100), ink)
				draw_rect(Rect2(at.x + side * 41 - 9, at.y - 100, 4, 100), ink.lightened(0.22))
			draw_rect(Rect2(at - Vector2(55, 108), Vector2(110, 14)), ink)
			draw_rect(Rect2(at - Vector2(39, 121), Vector2(78, 15)), ink)
			draw_rect(Rect2(at - Vector2(16, 133), Vector2(32, 13)), ink.lightened(0.16))
		"stone":
			draw_rect(Rect2(at - Vector2(31, 17), Vector2(62, 17)), ink)
			draw_rect(Rect2(at - Vector2(22, 29), Vector2(43, 14)), ink.lightened(0.24))
			draw_rect(Rect2(at - Vector2(8, 35), Vector2(26, 8)), ink.lightened(0.32))
		"reeds":
			for i in range(5):
				var h := 19.0 + float((i * 13) % 22)
				var x := at.x - 24 + i * 11
				draw_rect(Rect2(x, at.y - h, 3, h), Color("#74a998"))
				draw_rect(Rect2(x - 2, at.y - h - 2, 7, 8), Color("#b5a077"))
		"crystal":
			for i in range(3):
				var base := at + Vector2(i * 21 - 21, 0)
				var h := 28.0 + float((i * 53) % 47)
				var points := PackedVector2Array([base - Vector2(11, 0), base - Vector2(8, h - 7),
					base + Vector2(1, -h), base + Vector2(9, -h + 8), base + Vector2(11, 0)])
				draw_colored_polygon(points, Color("#6989ad"))
				draw_line(base + Vector2(0, -1), base + Vector2(0, -h + 6), Color("#b1d9ea"), 2)
		"chain":
			for i in range(7):
				draw_rect(Rect2(at.x - 4, at.y - 15 * (i + 1), 8, 16), ink.lightened(0.25), false, 2)
		"banner":
			draw_rect(Rect2(at - Vector2(3, 74), Vector2(6, 74)), ink.lightened(0.27))
			draw_colored_polygon(PackedVector2Array([at + Vector2(3, -72), at + Vector2(34, -66),
				at + Vector2(27, -50), at + Vector2(33, -40), at + Vector2(3, -46)]), Color("#b67264"))
		"wind":
			draw_rect(Rect2(at - Vector2(2, 62), Vector2(5, 62)), ink.lightened(0.29))
			for i in range(3):
				var rise := sin(reduced_time * 4.0 + i * 0.8) * 5.0
				draw_line(at + Vector2(3 + i * 14, -56 + rise), at + Vector2(23 + i * 14, -50 + rise), Color("#e6bb86"), 4)
		"furnace":
			draw_rect(Rect2(at - Vector2(29, 39), Vector2(58, 39)), ink.lightened(0.14))
			draw_rect(Rect2(at - Vector2(19, 46), Vector2(38, 15)), ink.lightened(0.23))
			var mouth := Rect2(at - Vector2(13, 23), Vector2(26, 14))
			draw_rect(mouth.grow(4), Color("#492739"))
			draw_rect(mouth, Color("#ee955e").lerp(Color("#d36453"), (1.0 + sin(reduced_time * 3.0)) * 0.45))

func _draw_turn_markers() -> void:
	var path: Array = stage.path
	for i in range(path.size() - 1):
		var here: Vector2 = path[i]
		var dx: float = path[i + 1].x - here.x
		if i == 0 and dx >= 0.0:
			continue
		if i > 0 and signf(dx) == signf(here.x - path[i - 1].x):
			continue
		var heading := signf(dx)
		var pointer := here + Vector2(heading * 33, -56)
		draw_rect(Rect2(pointer - Vector2(15, 12), Vector2(30, 24)), Color("#283144"))
		if heading != 0.0:
			draw_line(pointer - Vector2(8 * heading, 0), pointer + Vector2(7 * heading, 0), Color("#f0c985"), 2)
			draw_polyline(PackedVector2Array([pointer + Vector2(3 * heading, -5), pointer + Vector2(8 * heading, 0),
				pointer + Vector2(3 * heading, 5)]), Color("#f0c985"), 2)

func _draw_lift(i: int) -> void:
	var lift: Dictionary = stage.lifts[i]
	var platform := _lift_rect(i, reduced_time)
	var center: Vector2 = lift.center
	var rail: Vector2 = lift.travel
	if not lift.cap.is_empty():
		draw_line(center - rail + Vector2(0, 18), center + rail + Vector2(0, 18), Color("#cfbba769"), 2)
		var atlas_row: int = CAP_ROWS[lift.cap]
		Atlas.draw_tile(self, Vector2(7, atlas_row), Rect2(platform.position, Vector2(platform.size.x, 58)))
		draw_line(platform.position + Vector2(7, 1), platform.position + Vector2(platform.size.x - 7, 1), Color("#ffe6b4"), 2)
		return
	draw_line(center - rail + Vector2(0, 9), center + rail + Vector2(0, 9), Color("#a9bb9e"), 2)
	for at in [center - rail + Vector2(0, 9), center + rail + Vector2(0, 9)]:
		draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), Color("#dcc7a0"))
	var row: int = TOP_PLATFORM_ROWS[stage.zone]
	var piece := platform.size.x / 3.0
	for j in 3:
		_sprite(PLATFORM, Vector2(j, row), 16, Rect2(platform.position.x + j * piece, platform.position.y, piece, 33))
	draw_rect(Rect2(platform.get_center() - Vector2(3, 0), Vector2(6, 4)), Color("#ffe6a3"))

func _draw_spikes(area: Rect2) -> void:
	for i in int(area.size.x / 16.0):
		var x := area.position.x + 16.0 * i
		var y := area.end.y
		draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + 8, y - 14), Vector2(x + 16, y)]), Color("#321d39"))
		draw_colored_polygon(PackedVector2Array([Vector2(x + 3, y - 1), Vector2(x + 8, y - 12), Vector2(x + 11, y - 1)]), Color("#eea7a0"))

func _draw_beacon(at: Vector2, lit: bool, finish: bool) -> void:
	var height := 86.0 if finish else 56.0
	var tint := Color("#ffd075") if finish else Color("#9df2cb")
	if not lit:
		tint = Color("#71808d")
	draw_rect(Rect2(at.x - 20, at.y - 8, 40, 8), Color("#2d2942"))
	draw_rect(Rect2(at.x - 12, at.y - 18, 24, 12), Color("#49445f"))
	draw_rect(Rect2(at.x - 5, at.y - height + 10, 10, height - 24), Color("#5a5369"))
	draw_rect(Rect2(at.x - 5, at.y - height + 10, 3, height - 24), Color("#92837e"))
	var lamp := at - Vector2(0, height)
	if lit:
		var pulse := sin(reduced_time * 4.0) * 4.0
		draw_circle(lamp, 28.0 + pulse, Color(tint, 0.12))
		draw_circle(lamp, 21.0 + pulse * 0.5, Color(tint, 0.16))
	if finish:
		draw_texture_rect(BRAND, Rect2(lamp - Vector2(22, 22), Vector2(44, 44)), false)
		return
	draw_colored_polygon(PackedVector2Array([lamp + Vector2(0, -15), lamp + Vector2(13, 0),
		lamp + Vector2(0, 15), lamp + Vector2(-13, 0)]), tint.darkened(0.26))
	draw_colored_polygon(PackedVector2Array([lamp + Vector2(0, -11), lamp + Vector2(7, 1),
		lamp + Vector2(0, 9), lamp + Vector2(-7, 1)]), tint)

func _sprite(texture: Texture2D, cell: Vector2, pixels: int, dest: Rect2, tint := Color.WHITE) -> void:
	draw_texture_rect_region(texture, dest, Rect2(cell * pixels, Vector2.ONE * pixels), tint)
