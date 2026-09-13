extends SceneTree
class Counter:
	extends Node
	var count := 0
	var actor: CharacterBody2D
	var start: Vector2
	signal done(distance: float)
	func _physics_process(_delta: float) -> void:
		count += 1
		if count == 60:
			preload("res://tests/ground_walk.gd").press(KEY_D,false)
			set_physics_process(false)
			done.emit(actor.position.distance_to(start))
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var actor = preload("res://src/player/player.tscn").instantiate()
	root.add_child(actor); actor.position = Vector2(3000,3000)
	await physics_frame; await process_frame
	var counter := Counter.new()
	counter.actor = actor; counter.start = actor.position
	root.add_child(counter)
	preload("res://tests/ground_walk.gd").press(KEY_D,true)
	var distance: float = await counter.done
	print("F125-M04 PHYSICS60_DISTANCE=",distance)
	var ok := absf(distance-260) <= 5.2
	print("PASS F125-M04" if ok else "FAIL F125-M04")
	actor.queue_free(); counter.queue_free(); await process_frame
	quit(0 if ok else 1)
