extends Node2D

# Draws one board from its rules (floor, brick ring, blockers, plate) and plays
# every reaction: the slide, the bump on a reject, the undo rewind, and the solve.
# It never changes a cell. rules.gd owns the rules; this script only shows them.

const STEP := 52
const SIDE := 4
const ART := "res://assets/0x72_dungeontileset_ii/"
const HUB_PURPLE := Color("#AD41DE")
const REJECT_RED := Color(1.0, 0.42, 0.42)
const SLIDE_TIME := 0.14
const REWIND_TIME := 0.3
const SOUNDS := {
	"shove": ["res://assets/pixelboy_ninja_adventure/shove_thud.wav", -6.0],
	"reject": ["res://assets/obsydianx_interface_sfx/reject_tone.ogg", -12.0],
	"undo": ["res://assets/pixelboy_ninja_adventure/undo_whoosh.wav", -8.0],
	"solved": ["res://assets/pixelboy_ninja_adventure/solved_jingle.wav", -6.0],
}

@export var solved_line := "SOLVED!"
@export var solved_sub := ""

@onready var crate_mark: Sprite2D = $CrateMark
@onready var pusher: AnimatedSprite2D = $Pusher
@onready var hud: Node = get_node_or_null("../Hud")
@onready var lens: Camera2D = get_node_or_null("../SheetLens")

var pusher_cell := Vector2i.ZERO
var pusher_before := Vector2i.ZERO
var shoves := 0
var plate_mark: Sprite2D
var plate_pulse: Tween
var crate_motion: Tween
var players := {}

func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * STEP + 24, cell.y * STEP + 24)

# Called once by the board script after the rules hold the starting crate cell.
func show_board(rules) -> void:
	_lay_ground(rules)
	_lay_ring()
	for cell in rules.blockers:
		_lay_block(cell)
	_lay_sounds()
	_dress_pusher()
	crate_mark.position = cell_center(rules.crate)
	pusher_cell = _free_side(rules)
	pusher_before = pusher_cell
	pusher.position = cell_center(pusher_cell)
	_mark_plate(rules)
	_tell_tally()

# result is what rules.try_shove returned: "moved", "solved" or "blocked".
func react_shove(result: String, step: Vector2i, rules) -> void:
	if result == "blocked":
		_bump(step, rules)
		return
	shoves += 1
	pusher_before = pusher_cell
	pusher_cell = rules.prior
	if step.x != 0:
		pusher.flip_h = step.x < 0
	pusher.play("run")
	_move_crate(rules.crate, SLIDE_TIME, Tween.TRANS_QUAD)
	var walk := _glide(pusher, pusher_cell, SLIDE_TIME)
	walk.tween_callback(pusher.play.bind("default"))
	_squash()
	_puff(cell_center(rules.prior))
	_sound("shove")
	_mark_plate(rules)
	_tell_tally()
	_tell("Shoved %s" % _heading(step), Color.WHITE)
	if result == "solved":
		_celebrate(rules)
	elif hud:
		hud.hide_banner()

# result is what rules.undo_shove returned: "undone" or "none".
func react_undo(result: String, rules, lead := "") -> void:
	if result == "none":
		_sound("reject")
		_tell(lead + "Nothing to undo yet", REJECT_RED)
		return
	shoves -= 1
	_ghosts()
	pusher_cell = pusher_before
	_move_crate(rules.crate, REWIND_TIME, Tween.TRANS_BACK)
	_glide(pusher, pusher_cell, REWIND_TIME)
	for node in [crate_mark, pusher]:
		node.modulate = HUB_PURPLE.lightened(0.3)
		create_tween().tween_property(node, "modulate", Color.WHITE, REWIND_TIME * 1.5)
	_sound("undo")
	_mark_plate(rules)
	_tell_tally()
	_tell(lead + "Undo: the last shove rewinds", HUB_PURPLE.lightened(0.35))
	if hud:
		hud.rewind_flash()
		if not rules.may_board_two():
			hud.hide_banner()

func _bump(step: Vector2i, rules) -> void:
	var target: Vector2i = rules.crate + step
	var home := cell_center(rules.crate)
	if crate_motion:
		crate_motion.kill()
	crate_motion = create_tween()
	crate_motion.tween_property(crate_mark, "position", home + Vector2(step) * 8.0, 0.05)
	crate_motion.tween_property(crate_mark, "position", home, 0.12).set_trans(Tween.TRANS_BOUNCE)
	pusher.play("hit")
	pusher.modulate = REJECT_RED
	var calm := create_tween()
	calm.tween_property(pusher, "modulate", Color.WHITE, 0.35)
	calm.tween_callback(pusher.play.bind("default"))
	_flash(target)
	_shake(3.0)
	_sound("reject")
	if target in rules.blockers:
		_tell("Blocked: a wall block sits %s of the crate" % _heading(step), REJECT_RED)
	else:
		_tell("Blocked: the edge of the board is %s" % _heading(step), REJECT_RED)

func _celebrate(rules) -> void:
	_sound("solved")
	_shake(5.0)
	var pop := create_tween()
	pop.tween_interval(SLIDE_TIME)
	pop.tween_property(crate_mark, "scale", Vector2(3.6, 3.6), 0.1)
	pop.tween_property(crate_mark, "scale", Vector2(3, 3), 0.25).set_trans(Tween.TRANS_ELASTIC)
	_confetti(cell_center(rules.plate))
	_coins(cell_center(rules.plate))
	_tell("The crate is on the plate", Color("#FFD966"))
	if hud:
		hud.show_banner(solved_line, solved_sub)

func _move_crate(cell: Vector2i, time: float, trans: Tween.TransitionType) -> void:
	if crate_motion:
		crate_motion.kill()
	crate_motion = create_tween()
	crate_motion.tween_property(crate_mark, "position", cell_center(cell), time).set_trans(trans).set_ease(Tween.EASE_OUT)

func _glide(node: Node2D, cell: Vector2i, time: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(node, "position", cell_center(cell), time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tw

# A short squash when the crate lands.
func _squash() -> void:
	var tw := create_tween()
	tw.tween_interval(SLIDE_TIME)
	tw.tween_property(crate_mark, "scale", Vector2(3.4, 2.6), 0.05)
	tw.tween_property(crate_mark, "scale", Vector2(3, 3), 0.12).set_trans(Tween.TRANS_BACK)

# Afterimages left behind while the crate rewinds.
func _ghosts() -> void:
	for i in 3:
		get_tree().create_timer(i * 0.07, false).timeout.connect(_ghost_once)

func _ghost_once() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = crate_mark.texture
	ghost.offset = crate_mark.offset
	ghost.scale = crate_mark.scale
	ghost.position = crate_mark.position
	ghost.modulate = Color(HUB_PURPLE, 0.6)
	ghost.z_index = 1
	add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.35)
	tw.tween_callback(ghost.queue_free)

func _flash(cell: Vector2i) -> void:
	var mark := Polygon2D.new()
	var corner := cell_center(cell) - Vector2(24, 24)
	mark.polygon = PackedVector2Array([corner, corner + Vector2(48, 0), corner + Vector2(48, 48), corner + Vector2(0, 48)])
	mark.color = Color(REJECT_RED, 0.55)
	mark.z_index = 4
	add_child(mark)
	var tw := mark.create_tween()
	tw.tween_property(mark, "color:a", 0.0, 0.4)
	tw.tween_callback(mark.queue_free)

func _shake(power: float) -> void:
	if lens == null:
		return
	var tw := create_tween()
	for i in 5:
		tw.tween_property(lens, "offset", Vector2(randf_range(-power, power), randf_range(-power, power)), 0.03)
	tw.tween_property(lens, "offset", Vector2.ZERO, 0.05)

func _puff(at: Vector2) -> void:
	var dust := _burst(at, 10, 0.4)
	dust.spread = 180.0
	dust.initial_velocity_min = 20.0
	dust.initial_velocity_max = 50.0
	dust.damping_min = 40.0
	dust.damping_max = 60.0
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 4.0
	dust.color = Color(0.8, 0.75, 0.7, 0.7)
	dust.z_index = 1
	dust.emitting = true

func _confetti(at: Vector2) -> void:
	var bits := _burst(at, 48, 1.4)
	bits.direction = Vector2.UP
	bits.spread = 60.0
	bits.gravity = Vector2(0, 260)
	bits.initial_velocity_min = 120.0
	bits.initial_velocity_max = 220.0
	bits.scale_amount_min = 2.0
	bits.scale_amount_max = 4.0
	var hues := Gradient.new()
	hues.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	hues.colors = PackedColorArray([HUB_PURPLE, Color("#FFD966"), Color.WHITE, Color("#6FD3FF")])
	bits.color_initial_ramp = hues
	bits.z_index = 6
	bits.emitting = true

func _burst(at: Vector2, amount: int, life: float) -> CPUParticles2D:
	var fx := CPUParticles2D.new()
	fx.position = at
	fx.amount = amount
	fx.lifetime = life
	fx.one_shot = true
	fx.explosiveness = 1.0
	fx.gravity = Vector2.ZERO
	add_child(fx)
	get_tree().create_timer(life + 0.5, false).timeout.connect(fx.queue_free)
	return fx

# Coins hop out of the plate on a solve.
func _coins(at: Vector2) -> void:
	var frames := SpriteFrames.new()
	for i in 4:
		frames.add_frame("default", load(ART + "coin_anim_f%d.png" % i))
	frames.set_animation_speed("default", 10)
	for i in 5:
		var coin := AnimatedSprite2D.new()
		coin.sprite_frames = frames
		coin.scale = Vector2(3, 3)
		coin.position = at
		coin.z_index = 5
		add_child(coin)
		coin.play()
		var land := at + Vector2((i - 2) * 26, -60 - (i % 2) * 18)
		var tw := coin.create_tween()
		tw.tween_property(coin, "position", land, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(coin, "modulate:a", 0.0, 0.5).set_delay(0.4)
		tw.tween_callback(coin.queue_free)

# The plate glows until the crate sits on it, then shows pressed.
func _mark_plate(rules) -> void:
	var pressed: bool = rules.crate == rules.plate
	plate_mark.texture = load(ART + ("button_blue_down.png" if pressed else "button_blue_up.png"))
	if plate_pulse:
		plate_pulse.kill()
	plate_mark.self_modulate = Color.WHITE
	if pressed:
		return
	plate_pulse = create_tween().set_loops()
	plate_pulse.tween_property(plate_mark, "self_modulate", Color(1.5, 1.5, 1.8), 0.6)
	plate_pulse.tween_property(plate_mark, "self_modulate", Color.WHITE, 0.6)

func _sprite(file: String, at: Vector2, parent: Node) -> Sprite2D:
	var tile := Sprite2D.new()
	tile.texture = load(ART + file + ".png")
	tile.scale = Vector2(3, 3)
	tile.position = at
	parent.add_child(tile)
	return tile

func _lay_ground(rules) -> void:
	var ground := Node2D.new()
	ground.name = "Ground"
	ground.z_index = -2
	add_child(ground)
	var grout := Polygon2D.new()
	grout.polygon = PackedVector2Array([Vector2(-56, -56), Vector2(260, -56), Vector2(260, 260), Vector2(-56, 260)])
	grout.color = Color("#120E18")
	ground.add_child(grout)
	for x in SIDE:
		for y in SIDE:
			# Mostly plain stone with a few cracked tiles, the same every run.
			var pick := 1 if (x * 7 + y * 3) % 3 != 0 else 2 + (x + y * 2) % 7
			_sprite("floor_%d" % pick, cell_center(Vector2i(x, y)), ground)
	plate_mark = _sprite("button_blue_up", cell_center(rules.plate), ground)

# A one-cell brick ring around the board, with a cap along the top wall.
func _lay_ring() -> void:
	var ring := Node2D.new()
	ring.name = "Ring"
	ring.z_index = -1
	# Darker than the blockers so the blocks inside the board stand out.
	ring.modulate = Color(0.55, 0.5, 0.62)
	add_child(ring)
	for x in range(-1, SIDE + 1):
		for y in range(-1, SIDE + 1):
			if x == -1 or y == -1 or x == SIDE or y == SIDE:
				_sprite("wall_mid", cell_center(Vector2i(x, y)), ring)
	for x in range(-1, SIDE + 1):
		_sprite("wall_top_mid", cell_center(Vector2i(x, -2)), ring)

func _lay_block(cell: Vector2i) -> void:
	var block := _sprite("wall_mid", cell_center(cell), self)
	var cap := _sprite("wall_top_mid", Vector2(0, -16), block)
	cap.scale = Vector2.ONE

func _lay_sounds() -> void:
	for key in SOUNDS:
		var player := AudioStreamPlayer.new()
		player.stream = load(SOUNDS[key][0])
		player.volume_db = SOUNDS[key][1]
		add_child(player)
		players[key] = player

func _sound(key: String) -> void:
	if players.has(key):
		players[key].play()

func _dress_pusher() -> void:
	var frames := SpriteFrames.new()
	frames.add_animation("run")
	frames.add_animation("hit")
	frames.set_animation_loop("hit", false)
	for i in 4:
		frames.add_frame("default", load(ART + "knight_m_idle_anim_f%d.png" % i))
		frames.add_frame("run", load(ART + "knight_m_run_anim_f%d.png" % i))
	frames.add_frame("hit", load(ART + "knight_m_hit_anim_f0.png"))
	frames.set_animation_speed("default", 6)
	frames.set_animation_speed("run", 16)
	pusher.sprite_frames = frames
	pusher.play("default")

# The knight only decorates: it starts on a free cell next to the crate and
# then follows into the cell the crate just left.
func _free_side(rules) -> Vector2i:
	for dir in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		var near: Vector2i = rules.crate + dir
		var inside := near.x >= 0 and near.y >= 0 and near.x < SIDE and near.y < SIDE
		if inside and not (near in rules.blockers) and near != rules.plate:
			return near
	return rules.crate

func _heading(step: Vector2i) -> String:
	match step:
		Vector2i(1, 0):
			return "east"
		Vector2i(-1, 0):
			return "west"
		Vector2i(0, -1):
			return "north"
	return "south"

func _tell(text: String, tint: Color) -> void:
	if hud:
		hud.notice(text, tint)

func _tell_tally() -> void:
	if hud:
		hud.tally(shoves)
