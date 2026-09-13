extends SceneTree
var failed := 0
var passed := 0
func check(ok: bool, label: String):
	print("PASS " if ok else "FAIL ",label)
	if ok: passed += 1
	else: failed += 1
func _initialize(): call_deferred("run")
func run():
	await preload("res://tests/f12_tests.gd").new().run(self,check)
	print("SUMMARY passed=",passed," failed=",failed)
	quit(1 if failed else 0)
