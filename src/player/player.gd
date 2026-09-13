extends CharacterBody2D
var input_locked := false
const SPEED := 260.0
var facing := Vector2.RIGHT
@onready var visual: Node2D = $Visual
func _ready() -> void:
	var bindings := {"move_left":[KEY_A,KEY_LEFT],"move_right":[KEY_D,KEY_RIGHT],"move_up":[KEY_W,KEY_UP],"move_down":[KEY_S,KEY_DOWN]}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		# Repair the original prototype's numeric arrow constants without editing user config.
		for old in InputMap.action_get_events(action):
			if old is InputEventKey and old.physical_keycode in [4194319,4194320,4194321,4194322,4194323] and old.physical_keycode not in bindings[action]:
				InputMap.action_erase_event(action,old)
		for code in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			if not InputMap.action_has_event(action,event):
				InputMap.action_add_event(action,event)
func get_foot_position() -> Vector2:
	return global_position
func _physics_process(_delta: float) -> void:
	var axis := Input.get_vector("move_left","move_right","move_up","move_down")
	velocity = Vector2.ZERO if input_locked else axis * SPEED
	var before := global_position
	move_and_slide()
	var moved := global_position - before
	visual.walking = moved.length_squared() > 0.01
	if not input_locked and axis != Vector2.ZERO:
		facing = axis
		visual.back_facing = axis.y < 0 and is_zero_approx(axis.x)
		visual.front_facing = axis.y > 0 and is_zero_approx(axis.x)
		if not is_zero_approx(axis.x):
			visual.scale.x = signf(axis.x)
func lock_input(locked: bool) -> void:
	input_locked = locked
	if locked:
		velocity = Vector2.ZERO
		visual.walking = false
func place_foot(point: Vector2, direction: Vector2 = Vector2.DOWN) -> void:
	global_position = point
	velocity = Vector2.ZERO
	facing = direction
	visual.walking = false
	visual.back_facing = direction.y < 0 and is_zero_approx(direction.x)
	visual.front_facing = direction.y > 0 and is_zero_approx(direction.x)
	if not is_zero_approx(direction.x):
		visual.scale.x = signf(direction.x)
