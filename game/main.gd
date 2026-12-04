extends Node2D

const Levels := preload("res://game/levels.gd")
const World := preload("res://game/world.gd")
const BRAND := World.BRAND
const PIXEL := preload("res://assets/fonts/PixelOperator8-Bold.ttf")
const PIXEL_REGULAR := preload("res://assets/fonts/PixelOperator8.ttf")
const LOCAL_FONT := preload("res://assets/fonts/EmberSans.otf")
const MUSIC := preload("res://assets/music/time_for_adventure.mp3")
const SOUNDS := {
	"coin": preload("res://assets/sounds/coin.wav"),
	"jump": preload("res://assets/sounds/jump.wav"),
	"heal": preload("res://assets/sounds/power_up.wav"),
	"hurt": preload("res://assets/sounds/hurt.wav"),
	"stomp": preload("res://assets/sounds/explosion.wav"),
	"tap": preload("res://assets/sounds/tap.wav"),
}
const GOLD := Color("#ffcf81")
const PAPER := Color("#fff1d4")
const MOSS := Color("#a9d4c9")
const MUTED := Color("#b0becd")
const NIGHT := Color("#121d31")
const PANEL := Color("#111b2dec")
const SAVE_PATH := "user://ember-knight.cfg"
const COIN_RECORD_KEY := "coin_records_redesigned_maps"
const ZONES_PER_PAGE := 4
const STAGES_PER_PAGE := ZONES_PER_PAGE * Levels.STAGES_PER_ZONE
const HINTS := {
	0: ["A / D 或方向键移动　　按住空格跳得更高", "A / D or arrows to move     Hold Space to jump higher"],
	1: ["接近边缘再跳，收集金币，点亮终点信标。", "Jump near the edge, gather coins, and reach the beacon."],
	2: ["从上方踩扁史莱姆，小心碰到它的侧面。", "Land on slimes to defeat them. Avoid their sides."],
	5: ["跳过尖刺。点亮青色信标可在此处重生。", "Jump over spikes. Light the teal beacon to set a checkpoint."],
	9: ["紫色史莱姆也会跳。等它落地再踩。", "Purple slimes jump too. Wait for them to land."],
	10: ["等平台靠近再跳上去，搭到对岸附近再起跳。", "Jump onto the platform as it approaches, then ride it across."],
	20: ["触碰带符号的方块，可取出里面的金币。", "Touch symbol blocks to collect the coins inside."],
	25: ["水果恢复一点生命，药水恢复两点。", "Fruit restores one heart. Potions restore two."],
	40: ["踏上移动蘑菇再跳，可以弹得更高。", "Jump from a moving mushroom to spring higher."],
	45: ["起跳后继续按住跳跃键飞行，松开下降，落地补满。", "Hold Jump through takeoff to fly. Release to descend. Land to refill."],
	47: ["飞进发亮的风柱可补充飞行能量。", "Fly into glowing updrafts to recharge your wings."],
}

var world: Node2D
var overlay: Control
var music: AudioStreamPlayer
var hud: Label
var hud_progress: ProgressBar
var flight_meter: ProgressBar
var mode := "home"
var language := 0
var unlocked := 0
var stage_index := 0
var level_page := 0
var best := {}
var sound_on := true
var has_touch := false
var using_gamepad := false
var audio_started := false
var first_button: Button
var controls_hint: Label

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if OS.has_feature("steamos") and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_register_action("walk_left", [KEY_A, KEY_LEFT])
	_register_action("walk_right", [KEY_D, KEY_RIGHT])
	_register_action("leap", [KEY_SPACE, KEY_W, KEY_UP])
	_register_stick("walk_left", JOY_BUTTON_DPAD_LEFT, -1.0)
	_register_stick("walk_right", JOY_BUTTON_DPAD_RIGHT, 1.0)
	_register_joy_button("leap", JOY_BUTTON_A)
	_register_joy_button("ui_accept", JOY_BUTTON_A)
	_register_joy_button("ui_cancel", JOY_BUTTON_B)
	InputMap.add_action("pause_game")
	_register_joy_button("pause_game", JOY_BUTTON_START)
	_register_action("previous_stage_page", [KEY_PAGEUP])
	_register_action("next_stage_page", [KEY_PAGEDOWN])
	_register_joy_button("previous_stage_page", JOY_BUTTON_LEFT_SHOULDER)
	_register_joy_button("next_stage_page", JOY_BUTTON_RIGHT_SHOULDER)
	using_gamepad = OS.has_feature("steamos") or not Input.get_connected_joypads().is_empty()
	if OS.has_feature("web"):
		has_touch = bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches"))
	_load_save()
	world = World.new()
	add_child(world)
	world.changed.connect(_refresh_hud)
	world.cleared.connect(_on_clear)
	world.sound_requested.connect(_play_sfx)
	var layer := CanvasLayer.new()
	add_child(layer)
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(overlay)
	music = AudioStreamPlayer.new()
	var loop_track := MUSIC.duplicate() as AudioStreamMP3
	loop_track.loop = true
	music.stream = loop_track
	music.volume_db = -24.0
	add_child(music)
	_home()

func _register_action(action: String, keys: Array) -> void:
	InputMap.add_action(action)
	for key: Key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)

func _register_stick(action: String, dpad: JoyButton, direction: float) -> void:
	InputMap.action_set_deadzone(action, 0.25)
	_register_joy_button(action, dpad)
	var event := InputEventJoypadMotion.new()
	event.device = -1
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = direction
	InputMap.action_add_event(action, event)

func _register_joy_button(action: String, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.device = -1
	event.button_index = button
	InputMap.action_add_event(action, event)

func _input(event: InputEvent) -> void:
	var gamepad: bool = (event is InputEventJoypadButton and event.pressed
		or event is InputEventJoypadMotion and absf(event.axis_value) > 0.55)
	if gamepad and not using_gamepad:
		using_gamepad = true
		if is_instance_valid(first_button) and get_viewport().gui_get_focus_owner() == null:
			first_button.grab_focus()
		_refresh_controls_hint()
	elif event is InputEventKey and event.pressed and using_gamepad:
		using_gamepad = false
		_refresh_controls_hint()

func _unhandled_input(event: InputEvent) -> void:
	var cancel := event.is_action_pressed("ui_cancel")
	var pause := event.is_action_pressed("pause_game")
	if mode == "levels" and (event.is_action_pressed("previous_stage_page") or event.is_action_pressed("next_stage_page")):
		_set_level_page(level_page + (1 if event.is_action_pressed("next_stage_page") else -1))
		get_viewport().set_input_as_handled()
	elif cancel or pause:
		if mode == "play":
			_pause()
		elif mode == "pause":
			_resume()
		elif cancel and (mode == "levels" or mode == "clear"):
			_home()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		if mode == "play" or mode == "pause":
			_start_stage(stage_index)
			get_viewport().set_input_as_handled()

func _refresh_controls_hint() -> void:
	if not is_instance_valid(controls_hint):
		return
	if mode == "home":
		if using_gamepad:
			controls_hint.text = _say("方向键或左摇杆移动　　A 跳跃", "D-pad or left stick to move     A to jump")
		elif has_touch:
			controls_hint.text = _say("使用屏幕按键移动和跳跃", "Use the on-screen controls to move and jump")
		else:
			controls_hint.text = _say("移动 A / D 或方向键　　跳跃 空格", "Move A / D or arrows     Jump Space")
	elif mode == "play" and stage_index == 0 and using_gamepad:
		controls_hint.text = _say("方向键或左摇杆移动　　按住 A 跳得更高", "D-pad or left stick to move     Hold A to jump higher")
	elif mode == "play" and HINTS.has(stage_index):
		controls_hint.text = HINTS[stage_index][language]

func _process(_delta: float) -> void:
	if is_instance_valid(hud_progress):
		hud_progress.value = 1.0 if mode == "clear" else world.path_progress()
	if is_instance_valid(flight_meter):
		flight_meter.value = world.flight_energy

func _load_save() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	language = clampi(int(config.get_value("settings", "language", 0)), 0, 1)
	sound_on = bool(config.get_value("settings", "sound", true))
	unlocked = clampi(int(config.get_value("progress", "unlocked", 0)), 0, Levels.STAGES.size() - 1)
	var records: Variant = config.get_value("progress", COIN_RECORD_KEY, {})
	if records is Dictionary:
		best = records
	var original_final := Levels.FIRST_STAGES.size() - 1
	var legacy: Variant = config.get_value("progress", "best", {})
	if unlocked == original_final and (best.has(original_final) or (legacy is Dictionary and legacy.has(original_final))):
		unlocked = original_final + 1
	var second_final := Levels.CORE_STAGES.size() - 1
	if unlocked == second_final and best.has(second_final):
		unlocked = second_final + 1

func _save() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("settings", "language", language)
	config.set_value("settings", "sound", sound_on)
	config.set_value("progress", "unlocked", unlocked)
	config.set_value("progress", COIN_RECORD_KEY, best)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_warning("Ember Knight could not save progress (%s)." % error)

func _say(zh: String, en: String) -> String:
	return zh if language == 0 else en

func _home() -> void:
	mode = "home"
	var preview := Levels.build(0)
	preview.land = [Rect2(0, 450, 960, 600)]
	preview.decks.clear()
	preview.props = [{"at": Vector2(598, 450), "kind": "oak"}]
	world.load_stage(preview, true)
	_render()

func _show_levels() -> void:
	mode = "levels"
	level_page = floori(float(unlocked) / STAGES_PER_PAGE)
	_render()

func _set_level_page(page: int) -> void:
	if page < 0 or page >= ceili(float(Levels.STAGES.size()) / STAGES_PER_PAGE) or page == level_page:
		return
	level_page = page
	_render()

func _start_stage(index: int) -> void:
	_start_audio()
	stage_index = index
	mode = "play"
	world.load_stage(Levels.build(index))
	_render()

func _pause() -> void:
	mode = "pause"
	world.active = false
	_render()

func _resume() -> void:
	mode = "play"
	world.active = true
	_render()

func _on_clear() -> void:
	var record: int = best.get(stage_index, -1)
	best[stage_index] = maxi(record, world.collected)
	unlocked = maxi(unlocked, mini(stage_index + 1, Levels.STAGES.size() - 1))
	_save()
	mode = "clear"
	_render()

func _toggle_language() -> void:
	language = 1 - language
	_save()
	_render(&"Language")

func _toggle_sound() -> void:
	sound_on = not sound_on
	_save()
	if sound_on:
		_start_audio()
	else:
		music.stop()
	_render(&"Sound")

func _start_audio() -> void:
	audio_started = true
	if sound_on and not music.playing:
		music.play()

func _play_sfx(event: String) -> void:
	if not sound_on or not audio_started:
		return
	var sfx := AudioStreamPlayer.new()
	sfx.stream = SOUNDS[event]
	sfx.volume_db = -16.0 if event == "stomp" else -11.0
	add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()

func _render(preferred_focus := &"") -> void:
	var focus_owner := get_viewport().gui_get_focus_owner()
	var restore_focus := focus_owner != null and focus_owner.name == preferred_focus
	for child in overlay.get_children():
		overlay.remove_child(child)
		child.queue_free()
	first_button = null
	hud = null
	hud_progress = null
	flight_meter = null
	controls_hint = null
	match mode:
		"home":
			_home_screen()
		"levels":
			_level_screen()
		"play":
			_play_screen()
		"pause", "clear":
			_play_screen()
			_modal_screen()
	if restore_focus:
		overlay.get_node(NodePath(preferred_focus)).grab_focus()
	elif is_instance_valid(first_button) and (not has_touch or using_gamepad):
		first_button.grab_focus()
	_refresh_controls_hint()

func _home_screen() -> void:
	_box(Rect2(33, 33, 491, 445), PANEL, Color("#547771"), 13)
	_box(Rect2(34, 54, 3, 79), GOLD)
	var icon := TextureRect.new()
	icon.texture = BRAND
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(icon, Rect2(61, 62, 56, 56))
	_label(_say("星火骑士", "EMBER KNIGHT"), Rect2(62, 125, 427, 65), 46 if language == 0 else 39, PAPER)
	_label(_say("穿越 %d 个区域，点亮 %d 座信标。", "Explore %d regions and relight %d beacons.") %
		[Levels.ZONES.size(), Levels.STAGES.size()],
		Rect2(65, 197, 424, 39), 19, MOSS)
	_box(Rect2(65, 254, 426, 1), Color("#5b776f"))
	var play := _button(_say("继续 · 第 %02d 关" % (unlocked + 1), "Continue · Stage %02d" % (unlocked + 1)) if unlocked > 0 else _say("开始冒险", "Start Adventure"),
		Rect2(65, 278, 426, 57), _start_stage.bind(unlocked), true)
	var steam_build := OS.has_feature("steamos")
	_button(_say("选择关卡", "Stage Select"), Rect2(65, 347, 305 if steam_build else 426, 50), _show_levels)
	if steam_build:
		_button(_say("退出", "Quit"), Rect2(381, 347, 110, 50), get_tree().quit)
	controls_hint = _label("", Rect2(66, 416, 427, 37), 16, MUTED)
	_options(650, 38)
	var language_button := overlay.get_node("Language") as Button
	var sound_button := overlay.get_node("Sound") as Button
	play.focus_neighbor_top = play.get_path_to(language_button)
	language_button.focus_neighbor_bottom = language_button.get_path_to(play)
	sound_button.focus_neighbor_bottom = sound_button.get_path_to(play)

func _level_screen() -> void:
	_box(Rect2(34, 26, 892, 484), PANEL, Color("#527675"), 13)
	_label(_say("选择关卡", "Stage Select"), Rect2(60, 46, 345, 49), 32, PAPER)
	var start_zone := level_page * ZONES_PER_PAGE
	for column in mini(ZONES_PER_PAGE, Levels.ZONES.size() - start_zone):
		var x := 60.0 + column * 211.0
		var group := start_zone + column
		var zone: String = Levels.ZONES[group][language]
		var zone_color := Color(World.PALETTES[group][6])
		_label(zone, Rect2(x, 104, 182, 37), 21, zone_color)
		_box(Rect2(x, 142, 190, 1), zone_color.darkened(0.45))
		for row in Levels.STAGES_PER_ZONE:
			var index := group * Levels.STAGES_PER_ZONE + row
			var title: String = Levels.STAGES[index].name[language]
			var locked := index > unlocked
			var caption := "%02d  %s" % [index + 1, title]
			var button := _button(caption, Rect2(x, 154 + row * 51, 190, 44), _start_stage.bind(index), index == unlocked, locked, 15)
			if best.has(index):
				button.tooltip_text = _say("金币纪录 %d", "Coin record %d") % int(best[index])
			elif locked:
				button.tooltip_text = _say("通关上一关解锁", "Clear the previous stage to unlock")
	var page_count := ceili(float(Levels.STAGES.size()) / STAGES_PER_PAGE)
	var has_playable_stage := first_button != null
	for page in page_count:
		var first := page * STAGES_PER_PAGE + 1
		var last := mini(Levels.STAGES.size(), first + STAGES_PER_PAGE - 1)
		var tab := _button("%02d-%02d" % [first, last], Rect2(324 + page * 156, 432, 144, 49),
			_set_level_page.bind(page), level_page == page, false, 14)
		tab.add_theme_font_override("font", PIXEL_REGULAR)
		if not has_playable_stage and page == level_page:
			first_button = tab
	if using_gamepad:
		_label("LB / RB", Rect2(798, 432, 87, 49), 16, MUTED)
	_button(_say("返回标题", "Back"), Rect2(60, 432, 190, 49), _home)
	_options(625, 45)

func _options(x: float, y: float) -> void:
	_button(_say("English", "简体中文"), Rect2(x, y, 133, 42), _toggle_language, false, false, 16).name = &"Language"
	_button(_say("声音 开", "Sound On") if sound_on else _say("声音 关", "Sound Off"),
		Rect2(x + 143, y, 125, 42), _toggle_sound, false, false, 16).name = &"Sound"

func _play_screen() -> void:
	_box(Rect2(23, 18, 914, 67), PANEL, Color("#5d767d"), 10)
	var zone: String = Levels.ZONES[world.stage.zone][language]
	var title: String = world.stage.name[language]
	var counter := _label("%02d" % (stage_index + 1), Rect2(43, 25, 28, 22), 12, GOLD)
	counter.add_theme_font_override("font", PIXEL)
	var total := _label("/%02d" % Levels.STAGES.size(), Rect2(69, 25, 46, 22), 12, MUTED)
	total.add_theme_font_override("font", PIXEL_REGULAR)
	_label(zone, Rect2(118, 24, 230, 22), 14, MOSS)
	_label(title, Rect2(42, 46, 305, 31), 23, PAPER)
	hud = _label("", Rect2(370, 25, 340, 38), 17, GOLD)
	hud_progress = ProgressBar.new()
	hud_progress.max_value = 1.0
	hud_progress.step = 0.0
	hud_progress.show_percentage = false
	hud_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_progress.add_theme_stylebox_override("background", _style(Color("#354656"), Color.TRANSPARENT, 3))
	hud_progress.add_theme_stylebox_override("fill", _style(GOLD, Color.TRANSPARENT, 3))
	_place(hud_progress, Rect2(370, 64, 306, 5))
	if world.stage.flight:
		_label(_say("飞行", "Flight"), Rect2(690, 26, 109, 28), 14, MOSS)
		flight_meter = ProgressBar.new()
		flight_meter.max_value = World.FLIGHT_TIME
		flight_meter.step = 0.0
		flight_meter.show_percentage = false
		flight_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flight_meter.add_theme_stylebox_override("background", _style(Color("#354656"), Color.TRANSPARENT, 3))
		flight_meter.add_theme_stylebox_override("fill", _style(Color("#b0e9e8"), Color.TRANSPARENT, 3))
		_place(flight_meter, Rect2(690, 64, 104, 5))
	_button(_say("暂停", "Pause"), Rect2(815, 29, 101, 44), _pause, false, mode != "play", 16, false)
	_refresh_hud()
	if mode != "play":
		return
	if has_touch:
		_touch_button("◀", "walk_left", Rect2(22, 449, 72, 72))
		_touch_button("▶", "walk_right", Rect2(108, 449, 72, 72))
		var jump_caption := _say("跳 / 飞", "Jump / Fly") if world.stage.flight else _say("跳", "Jump")
		_touch_button(jump_caption, "leap", Rect2(834, 449, 103, 72))
	if HINTS.has(stage_index) and (not has_touch or stage_index >= Levels.CORE_STAGES.size()):
		var frame := Rect2(198, 489, 615, 33) if has_touch else Rect2(24, 489, 570, 33)
		_box(frame, PANEL, Color("#5d767d"), 5)
		controls_hint = _label("", frame.grow_individual(-12, 0, -12, 0), 14, PAPER)

func _refresh_hud() -> void:
	if not is_instance_valid(hud):
		return
	hud.text = _say("生命 %d/3   金币 %d/%d", "HP %d/3   Coins %d/%d") % [world.health, world.collected, world.stage.coin_total]
	if world.checkpoint_lit:
		hud.text += _say("   · 已存点", "   · Saved")

func _touch_button(caption: String, action: String, rect: Rect2) -> void:
	_box(rect, Color("#14243bd4"), Color("#b5cabc"), 12)
	var title := _label(caption, rect, 18 if caption.length() > 5 else 22, PAPER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var control := TouchScreenButton.new()
	control.position = rect.get_center()
	control.action = action
	control.shape_centered = false
	var area := RectangleShape2D.new()
	area.size = rect.size
	control.shape = area
	overlay.add_child(control)

func _modal_screen() -> void:
	var shade := _box(Rect2(0, 0, 960, 540), Color("#0b1023a9"))
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_box(Rect2(252, 111, 456, 327), Color("#172137"), Color("#b38961"), 13)
	var finished := mode == "clear"
	var final_stage := stage_index == Levels.STAGES.size() - 1
	var heading := _say("暂停", "Paused")
	if finished:
		heading = _say("全部通关", "All Stages Cleared") if final_stage else _say("信标已点亮", "Beacon Lit")
	var header := _label(heading, Rect2(278, 137, 404, 62), 36, PAPER)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var description := _say("第 %02d 关 · %s", "Stage %02d · %s") % [stage_index + 1, world.stage.name[language]]
	if finished:
		description = _say("金币 %d / %d   ·   失误 %d", "Coins %d / %d   ·   Falls %d") % [world.collected, world.stage.coin_total, world.falls]
	var note := _label(description, Rect2(267, 205, 426, 38), 19, MOSS)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if finished and final_stage:
		_button(_say("选择关卡", "Stage Select"), Rect2(282, 259, 396, 54), _show_levels_from_game, true)
	elif finished:
		_button(_say("下一关", "Next Stage"), Rect2(282, 259, 396, 54), _start_stage.bind(stage_index + 1), true)
	else:
		_button(_say("继续", "Resume"), Rect2(282, 259, 396, 54), _resume, true)
	_button(_say("重玩本关", "Replay Stage"), Rect2(282, 326, 187, 43), _start_stage.bind(stage_index), false, false, 16)
	_button(_say("标题画面", "Title Screen"), Rect2(481, 326, 197, 43), _home, false, false, 16)
	_options(345, 383)

func _show_levels_from_game() -> void:
	_home()
	_show_levels()

func _style(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0 else 0)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 9
	style.content_margin_right = 9
	return style

func _box(rect: Rect2, fill: Color, border := Color.TRANSPARENT, radius := 0) -> Panel:
	var control := Panel.new()
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.add_theme_stylebox_override("panel", _style(fill, border, radius))
	_place(control, rect)
	return control

func _label(caption: String, rect: Rect2, size: int, color: Color) -> Label:
	var control := Label.new()
	control.text = caption
	control.clip_text = true
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	control.add_theme_font_override("font", LOCAL_FONT)
	control.add_theme_font_size_override("font_size", size)
	control.add_theme_color_override("font_color", color)
	_place(control, rect)
	return control

func _button(caption: String, rect: Rect2, action: Callable, primary := false, disabled := false, size := 18, focus := true) -> Button:
	var control := Button.new()
	control.text = caption
	control.disabled = disabled
	control.focus_mode = Control.FOCUS_ALL if focus else Control.FOCUS_NONE
	control.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var fill := GOLD if primary else Color("#202e44")
	var edge := Color("#ffe4b2") if primary else Color("#627989")
	var ink := NIGHT if primary else PAPER
	control.add_theme_font_override("font", LOCAL_FONT)
	control.add_theme_font_size_override("font_size", size)
	control.add_theme_color_override("font_color", ink)
	control.add_theme_color_override("font_pressed_color", ink)
	control.add_theme_color_override("font_focus_color", ink)
	control.add_theme_color_override("font_hover_color", ink)
	control.add_theme_color_override("font_disabled_color", Color("#a0adba"))
	control.add_theme_stylebox_override("normal", _style(fill, edge, 6))
	control.add_theme_stylebox_override("hover", _style(fill.lightened(0.16), edge.lightened(0.25), 6))
	control.add_theme_stylebox_override("pressed", _style(fill.darkened(0.12), edge, 6))
	control.add_theme_stylebox_override("disabled", _style(Color("#192639"), Color("#3f4d62"), 6))
	var ring := _style(Color.TRANSPARENT, Color("#fff3be"), 6)
	ring.set_border_width_all(2)
	ring.set_expand_margin_all(2)
	control.add_theme_stylebox_override("focus", ring)
	control.pressed.connect(func():
		_play_sfx("tap")
		action.call())
	_place(control, rect)
	if first_button == null and not disabled and focus:
		first_button = control
	return control

func _place(control: Control, rect: Rect2) -> void:
	overlay.add_child(control)
	control.position = rect.position
	control.size = rect.size
