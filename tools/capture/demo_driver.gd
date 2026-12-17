extends Node

# Plays a scripted run of Push Puzzle for the preview video and checks the rules
# as it goes. It follows the real flow: the opener, then board_two after the solve.
# Run it with: blazium --path . res://tools/capture/capture.tscn
# Nothing here runs in the editor. It only drives input while the scene plays.

const OPENER := "res://scenes/opener.tscn"

# Each beat presses one key at a time in seconds, then checks the crate cell
# and the scene that should be live a short moment later.
const BEATS := [
	{"at": 1.2, "key": KEY_A, "note": "Shove west: a wall block sits there, so it is rejected", "scene": "Opener", "cell": Vector2i(1, 1)},
	{"at": 2.6, "key": KEY_S, "note": "Shove south: the crate slides", "scene": "Opener", "cell": Vector2i(1, 2)},
	{"at": 4.0, "key": KEY_SPACE, "note": "Space undoes the last shove", "scene": "Opener", "cell": Vector2i(1, 1)},
	{"at": 5.4, "key": KEY_D, "note": "Shove east", "scene": "Opener", "cell": Vector2i(2, 1)},
	{"at": 6.8, "key": KEY_D, "note": "Shove east again: the crate lands on the plate", "scene": "Opener", "cell": Vector2i(3, 1)},
	{"at": 8.6, "key": KEY_NONE, "note": "Solved. On to board two", "scene": "Follow", "cell": Vector2i(2, 0)},
	{"at": 9.4, "key": KEY_D, "note": "Board two: shove east", "scene": "Follow", "cell": Vector2i(3, 0)},
	{"at": 10.8, "key": KEY_D, "note": "Shove into the edge: rejected", "scene": "Follow", "cell": Vector2i(3, 0)},
	{"at": 12.2, "key": KEY_SPACE, "note": "Space tries a pull. Pull is rejected, so the shove is undone", "scene": "Follow", "cell": Vector2i(2, 0)},
	{"at": 13.6, "key": KEY_S, "note": "Shove south", "scene": "Follow", "cell": Vector2i(2, 1)},
	{"at": 15.0, "key": KEY_S, "note": "Shove south into a wall block: rejected", "scene": "Follow", "cell": Vector2i(2, 1)},
	{"at": 16.4, "key": KEY_D, "note": "Shove east onto the plate: board two is clear", "scene": "Follow", "cell": Vector2i(3, 1)},
]

# Seconds at which the driver pauses, then resumes and finishes.
const HALT_AT := 18.2
const RESUME_AT := 19.2

var elapsed := 0.0
var next_beat := 0
var pending: Dictionary = {}
var pending_at := 0.0
var failures := 0
var caption: Label
var halt_before := Vector2i(-1, -1)
var halt_done := false

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_begin.call_deferred()

func _begin() -> void:
	# Move to the root so this node outlives the capture scene, then load the real opener.
	reparent(get_tree().root)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.layer = 5
	caption = Label.new()
	caption.position = Vector2(48, 430)
	caption.size = Vector2(250, 0)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_override("font", load("res://assets/font_m5x7/m5x7.ttf"))
	caption.add_theme_font_size_override("font_size", 32)
	caption.add_theme_color_override("font_color", Color("#FFD966"))
	# DEMO_NO_CAPTIONS=1 records a clean run for header art.
	caption.visible = OS.get_environment("DEMO_NO_CAPTIONS") != "1"
	layer.add_child(caption)
	# Wait until BootGuard has seen this scene's camera, so its check stays quiet.
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().change_scene_to_file(OPENER)

func _process(delta: float) -> void:
	elapsed += delta
	if not pending.is_empty() and elapsed >= pending_at:
		_verify(pending)
		pending = {}
	if next_beat < BEATS.size() and elapsed >= BEATS[next_beat]["at"]:
		var beat: Dictionary = BEATS[next_beat]
		next_beat += 1
		caption.text = beat["note"]
		if beat["key"] != KEY_NONE:
			_tap(beat["key"])
		pending = beat
		pending_at = elapsed + 0.3
	if not halt_done and elapsed >= HALT_AT and halt_before == Vector2i(-1, -1):
		_halt_begin()
	if not halt_done and elapsed >= RESUME_AT and halt_before != Vector2i(-1, -1):
		_halt_end()
		halt_done = true
		print("DEMO done: failures=%d" % failures)
		set_process(false)

# Drop real mouse and keyboard input so every recording plays the same.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		get_viewport().set_input_as_handled()

func _tap(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)

func _verify(beat: Dictionary) -> void:
	var scene := get_tree().current_scene
	var name_now := String(scene.name) if scene else "none"
	var cell: Vector2i = scene.rules.crate if scene and "rules" in scene else Vector2i(-1, -1)
	var ok: bool = name_now == beat["scene"] and cell == beat["cell"]
	if not ok:
		failures += 1
	print("DEMO %s t=%.1f %s | scene=%s crate=%s" % ["ok" if ok else "FAIL", elapsed, beat["note"], name_now, cell])

# Escape pauses through BootGuard. A shove while halted must not move the crate.
func _halt_begin() -> void:
	var scene := get_tree().current_scene
	halt_before = scene.rules.crate
	caption.text = "Escape pauses. A shove while paused does nothing"
	BootGuard.toggle_halt()
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_D
	ev.pressed = true
	get_viewport().push_input(ev)

func _halt_end() -> void:
	var scene := get_tree().current_scene
	var ok: bool = get_tree().paused and scene.rules.crate == halt_before
	BootGuard.toggle_halt()
	if not ok:
		failures += 1
	print("DEMO %s halt blocks shoves | paused_then=%s crate=%s" % ["ok" if ok else "FAIL", ok, scene.rules.crate])
