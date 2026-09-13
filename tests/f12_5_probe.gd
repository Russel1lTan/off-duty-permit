extends SceneTree
var passed := 0
var failed := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool,label: String) -> void:
	if ok: passed += 1
	else: failed += 1
	print("PASS " if ok else "FAIL ",label)
func run() -> void:
	await preload("res://tests/f12_5_tests.gd").new().run(self,check)
	print("SUMMARY passed=",passed," failed=",failed)
	quit(1 if failed or not passed else 0)
