extends SceneTree
var armed: bool = false
var frames_waited: int = 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ",label)
	if not ok:
		quit(1)
func run() -> void:
	await preload("res://tests/quest_tests.gd").new().run_exit(self,check)
func dispatch_exit() -> void:
	armed = true
	print("EXIT_BUTTON_ARMED")
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = pressed
		Input.parse_input_event(event)
func _process(_delta: float) -> bool:
	if armed:
		frames_waited += 1
		if frames_waited > 120:
			print("FAIL exit button did not terminate process")
			quit(1)
	return false
