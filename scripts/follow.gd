extends Node2D

const Rules = preload("res://scripts/rules.gd")
var rules = Rules.new()

# Board two uses the same rules with a new crate start. The plate and the
# blockers stay where rules.gd puts them, so solving it shows the banner.
@onready var art: Node2D = $Art

func _ready() -> void:
	$SheetLens.make_current()
	rules.crate = rules.second_layout()
	art.show_board(rules)

func _unhandled_input(event: InputEvent) -> void:
	var step := Vector2i.ZERO
	if event.is_action_pressed("stride_east"):
		step = Vector2i(1, 0)
	elif event.is_action_pressed("stride_west"):
		step = Vector2i(-1, 0)
	elif event.is_action_pressed("stride_north"):
		step = Vector2i(0, -1)
	elif event.is_action_pressed("stride_south"):
		step = Vector2i(0, 1)
	elif event.is_action_pressed("leap"):
		if rules.try_pull() == "rejected":
			art.react_undo(rules.undo_shove(), rules, "Pull rejected. ")
	if step != Vector2i.ZERO:
		art.react_shove(rules.try_shove(step), step, rules)
