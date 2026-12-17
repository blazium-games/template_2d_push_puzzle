extends Node2D

const Rules = preload("res://scripts/rules.gd")
var rules = Rules.new()

# Art draws the board and plays every reaction. Hud shows the notices.
@onready var art: Node2D = $Art
var leaving := false

func _ready() -> void:
	$SheetLens.make_current()
	art.show_board(rules)

func _unhandled_input(event: InputEvent) -> void:
	if leaving:
		return
	var step := Vector2i.ZERO
	if event.is_action_pressed("stride_west"):
		step = Vector2i(-1, 0)
	elif event.is_action_pressed("stride_east"):
		step = Vector2i(1, 0)
	elif event.is_action_pressed("stride_north"):
		step = Vector2i(0, -1)
	elif event.is_action_pressed("stride_south"):
		step = Vector2i(0, 1)
	if event.is_action_pressed("leap"):
		art.react_undo(rules.undo_shove(), rules)
	if step != Vector2i.ZERO:
		art.react_shove(rules.try_shove(step), step, rules)
	if rules.may_board_two() and not leaving:
		# Hold the solved board so the celebration is seen, then darken and move on.
		leaving = true
		get_tree().create_timer(0.9, false).timeout.connect($Hud.cover_up.bind(0.3))
		get_tree().create_timer(1.25, false).timeout.connect(_go.bind("res://scenes/board_two.tscn"))

func _go(next_path: String) -> void:
	get_tree().change_scene_to_file(next_path)
