@tool
extends Node2D
signal feedback_finished(serial: int)
@export_enum("worker","deadline_cabinet","paper_dummy") var visual_id := "worker":
	set(value):
		visual_id = value
		if is_node_ready() and visual_scene.is_empty(): $Visual.kind = value; $Visual.queue_redraw()
@export_file("*.tscn") var visual_scene := "":
	set(value):
		visual_scene = value
		if is_node_ready(): refresh_visual()
@export var facing_left := false:
	set(value):
		facing_left = value
		if is_node_ready(): $Visual.scale.x = -1 if value else 1
var serial := 0
var remaining := 0.0
func _ready() -> void:
	refresh_visual()
	$Visual.scale.x = -1 if facing_left else 1
func refresh_visual() -> void:
	var visual = get_node_or_null("Visual")
	if visual == null: return
	var previous = visual.get_node_or_null("Custom")
	if previous != null: visual.remove_child(previous); previous.queue_free()
	visual.kind = visual_id
	visual.rendered = true
	if not visual_scene.is_empty() and preload("res://src/battle/presentation/arena_contract.gd").validate_visual(visual_scene).is_empty():
		var custom = load(visual_scene).instantiate()
		custom.name = "Custom"; visual.add_child(custom)
		visual.rendered = false
	visual.scale.x = -1 if facing_left else 1
	visual.queue_redraw()
func play_feedback(_semantic: String) -> int:
	serial += 1
	remaining = 0.55
	return serial
func cancel() -> void:
	serial += 1
	remaining = 0.0
func _process(delta: float) -> void:
	if remaining <= 0.0: return
	remaining -= delta
	if remaining <= 0.0: feedback_finished.emit(serial)
func _exit_tree() -> void:
	cancel()
