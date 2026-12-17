extends CanvasLayer

# Board HUD: title, goal, controls, one notice line for every rule outcome,
# a shove tally, the solve banner, the pause veil, and a quiet music loop.
# board_art.gd calls notice, tally, show_banner, hide_banner and rewind_flash.

const FONT := preload("res://assets/font_m5x7/m5x7.ttf")
const BASE := Color("#231C37")
const HUB_PURPLE := Color("#AD41DE")
const LILAC := Color("#CDBFE8")
const MUSIC := "res://assets/pixelboy_ninja_adventure/quiet_loop.ogg"
const PAUSE_TONE := "res://assets/obsydianx_interface_sfx/pause_tone.ogg"

@export var board_name := "Board 1 of 2"
@export var goal_line := "Shove the crate onto the plate."

var notice_text: Label
var tally_text: Label
var banner_box: Panel
var banner_title: Label
var banner_sub: Label
var veil: ColorRect
var cover: ColorRect
var tint_flash: ColorRect
var pause_player: AudioStreamPlayer
var was_halted := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_left_panel()
	_right_panel()
	_banner_panel()
	_veil_panel()
	tint_flash = _sheet(Color(HUB_PURPLE, 0.0))
	cover = _sheet(Color(0.03, 0.02, 0.06, 1.0))
	create_tween().tween_property(cover, "color:a", 0.0, 0.35)
	pause_player = AudioStreamPlayer.new()
	pause_player.stream = load(PAUSE_TONE)
	pause_player.volume_db = -14.0
	add_child(pause_player)
	_ensure_music()

func _process(_delta: float) -> void:
	var halted: bool = get_tree().paused
	if halted != was_halted:
		was_halted = halted
		veil.visible = halted
		pause_player.play()

func notice(text: String, tint: Color) -> void:
	notice_text.text = text
	notice_text.add_theme_color_override("font_color", tint)
	notice_text.pivot_offset = Vector2(0, 16)
	notice_text.scale = Vector2(1.08, 1.08)
	create_tween().tween_property(notice_text, "scale", Vector2.ONE, 0.15)

func tally(shoves: int) -> void:
	tally_text.text = str(shoves)

func show_banner(title: String, sub: String) -> void:
	banner_title.text = title
	banner_sub.text = sub
	banner_box.visible = true
	banner_box.scale = Vector2(0.5, 0.5)
	banner_box.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(banner_box, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner_box, "modulate:a", 1.0, 0.2)

func hide_banner() -> void:
	banner_box.visible = false

func rewind_flash() -> void:
	tint_flash.color.a = 0.22
	create_tween().tween_property(tint_flash, "color:a", 0.0, 0.35)

# Darken the screen before a scene change.
func cover_up(time: float) -> void:
	create_tween().tween_property(cover, "color:a", 1.0, time)

func _left_panel() -> void:
	_panel(Vector2(24, 24), Vector2(292, 672))
	_text("PUSH PUZZLE", 48, Color.WHITE, Vector2(48, 36))
	_text(board_name, 32, HUB_PURPLE.lightened(0.35), Vector2(48, 88))
	_text(goal_line, 32, Color.WHITE, Vector2(48, 136), 250)
	_text("WASD   shove\nSpace  undo\nEsc    pause", 32, LILAC, Vector2(48, 236))

func _right_panel() -> void:
	_panel(Vector2(964, 24), Vector2(292, 672))
	_text("SHOVES", 32, LILAC, Vector2(988, 36))
	tally_text = _text("0", 64, Color.WHITE, Vector2(988, 64))
	_text("LAST MOVE", 32, LILAC, Vector2(988, 156))
	notice_text = _text("Waiting for a shove", 32, Color.WHITE, Vector2(988, 190), 248)
	_text("Made with Blazium", 32, HUB_PURPLE.lightened(0.35), Vector2(988, 640))

func _banner_panel() -> void:
	banner_box = _panel(Vector2(400, 470), Vector2(480, 130))
	banner_box.pivot_offset = Vector2(240, 65)
	banner_box.visible = false
	banner_title = _text("", 64, Color("#FFD966"), Vector2(0, 8), 480, banner_box)
	banner_sub = _text("", 32, Color.WHITE, Vector2(0, 76), 480, banner_box)
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _veil_panel() -> void:
	veil = _sheet(Color(BASE, 0.8))
	veil.visible = false
	var big := _text("Paused", 96, Color.WHITE, Vector2(0, 270), 1280, veil)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := _text("Esc to resume", 32, LILAC, Vector2(0, 380), 1280, veil)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _sheet(tint: Color) -> ColorRect:
	var sheet := ColorRect.new()
	sheet.color = tint
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sheet)
	return sheet

func _panel(at: Vector2, size: Vector2) -> Panel:
	var box := Panel.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(BASE, 0.94)
	look.border_color = HUB_PURPLE
	look.border_width_left = 6
	look.set_corner_radius_all(6)
	box.add_theme_stylebox_override("panel", look)
	box.position = at
	box.size = size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	return box

func _text(words: String, px: int, tint: Color, at: Vector2, wrap_at := 0, parent: Node = self) -> Label:
	var line := Label.new()
	line.text = words
	line.position = at
	line.add_theme_font_override("font", FONT)
	line.add_theme_font_size_override("font_size", px)
	line.add_theme_color_override("font_color", tint)
	line.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	line.add_theme_constant_override("shadow_offset_x", 2)
	line.add_theme_constant_override("shadow_offset_y", 2)
	if wrap_at > 0:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.size = Vector2(wrap_at, 0)
	parent.add_child(line)
	return line

# One music player lives on the root so the loop carries across both boards.
func _ensure_music() -> void:
	if get_tree().root.has_node("QuietLoop"):
		return
	var music := AudioStreamPlayer.new()
	music.name = "QuietLoop"
	var stream: AudioStream = load(MUSIC)
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	music.stream = stream
	music.volume_db = -22.0
	music.autoplay = true
	music.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(music)
