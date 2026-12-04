extends SceneTree
## Run after importing the project: godot --headless --script res://tests/check_sky_trails.gd

const Levels := preload("res://game/levels.gd")
const World := preload("res://game/world.gd")
const STEP := 1.0 / 60.0

var world := World.new()
var failures := 0

class TestGame extends "res://game/main.gd":
	func _save() -> void:
		pass

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_check_campaign()
	_check_mushroom()
	_check_flight()
	_check_draft()
	_check_finale()
	world.free()
	await process_frame
	await process_frame
	print("Sky Trails mechanic checks: %d failures" % failures)
	quit(0 if failures == 0 else 1)

func _check_campaign() -> void:
	_expect(Levels.STAGES.size() == 60 and Levels.ZONES.size() == 12, "60 stages in 12 regions")
	var routes := {}
	for index in range(Levels.CORE_STAGES.size(), Levels.STAGES.size()):
		var stage := Levels.build(index)
		_expect(stage.flight or stage.lifts.any(func(lift): return not lift.cap.is_empty()),
			"Stage %d uses a Sky Trails mechanic" % (index + 1))
		var layout := str(stage.land) + str(stage.decks) + str(stage.lifts)
		_expect(not routes.has(layout), "Stage %d has its own layout" % (index + 1))
		routes[layout] = true

func _check_mushroom() -> void:
	world.load_stage(Levels.build(Levels.CORE_STAGES.size()))
	var cap := world._lift_rect(0, 0.0)
	world.feet = Vector2(cap.get_center().x, cap.position.y)
	world.riding = 0
	world._step(STEP, 0.0, false, false)
	var next := world._lift_rect(0, STEP)
	_expect(world.riding == 0 and is_equal_approx(world.feet.x, next.get_center().x), "Mushroom carries its rider")
	world._step(STEP, 0.0, true, false, true)
	_expect(world.riding == -1 and world.velocity.y < -World.JUMP,
		"Jumping off a mushroom launches higher")

func _check_flight() -> void:
	world.load_stage(Levels.build(45))
	world._step(STEP, 0.0, true, false, true)
	for i in range(38):
		world._step(STEP, 0.0, false, false, true)
	_expect(world.flying and world.flight_energy < World.FLIGHT_TIME, "Held jump activates and drains flight")
	world._step(STEP, 0.0, false, true)
	_expect(not world.flying, "Releasing jump stops flight")
	for i in range(100):
		world._step(STEP, 0.0, false, false)
	_expect(world.on_floor and is_equal_approx(world.flight_energy, World.FLIGHT_TIME), "Landing fully recharges flight")
	world._step(STEP, 0.0, true, false, true)
	var exhausted := false
	for i in range(160):
		world._step(STEP, 0.0, false, false, true)
		if world.flight_energy <= 0.0 and not world.flying:
			exhausted = true
			break
	_expect(exhausted, "Flight ends when energy runs out")

	world.load_stage(Levels.build(0))
	world._step(STEP, 0.0, true, false, true)
	for i in range(38):
		world._step(STEP, 0.0, false, false, true)
	_expect(not world.flying and world.flight_energy == 0.0, "Normal stages keep their original jump")

func _check_draft() -> void:
	world.load_stage(Levels.build(48))
	var column: Rect2 = world.stage.drafts.front()
	world.feet = column.get_center() + Vector2(0, 16)
	world.on_floor = false
	world.flight_energy = 0.25
	var start_y := world.feet.y
	for i in range(20):
		world._step(STEP, 0.0, false, false, true)
	_expect(world.flying and world.flight_energy > 0.25 and world.feet.y < start_y,
		"An updraft lifts and recharges an airborne knight")

func _check_finale() -> void:
	var game := TestGame.new()
	root.add_child(game)
	game.sound_on = false
	game.language = 1
	game.unlocked = 58
	game._start_stage(58)
	game._on_clear()
	_expect(game.unlocked == 59, "Clearing stage 59 unlocks the last stage")
	game._start_stage(59)
	game._on_clear()
	var finale := game.overlay.get_children().any(func(child):
		return child is Label and child.text == "All Stages Cleared")
	_expect(game.mode == "clear" and game.unlocked == 59 and finale, "Stage 60 shows the campaign finale")
	game.queue_free()

func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)
