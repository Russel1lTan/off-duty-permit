extends CharacterBody2D
var input_locked: bool = false
const SPEED: float = 260.0
const LEFT: float = 70.0
const RIGHT: float = 1210.0
@onready var visual: Node2D = $Visual

func _physics_process(_delta: float) -> void:
	var direction: float = 0.0 if input_locked else Input.get_axis("move_left", "move_right")
	velocity = Vector2(direction * SPEED, 0)
	move_and_slide()
	position.x = clampf(position.x, LEFT, RIGHT)
	position.y = 514.0
	visual.walking = not is_zero_approx(direction)
	if not is_zero_approx(direction):
		visual.scale.x = signf(direction)

func lock_input(locked: bool) -> void:
	input_locked = locked
	if locked:
		velocity = Vector2.ZERO
		visual.walking = false
