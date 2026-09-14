@tool
extends "res://src/world/rooms/ground_prop.gd"
const Catalog = preload("res://src/content/authoring_catalog.gd")
@export_file("*.json") var definition_path := "res://content/npcs.json":
 set(v):
  definition_path = v
  refresh_definition.call_deferred()
@export var npc_id := "barkeep":
 set(v):
  npc_id = v
  refresh_definition.call_deferred()
@export var placement_id := ""
@export_enum("Right","Left") var initial_facing := 0:
 set(v):
  initial_facing = v
  refresh_definition.call_deferred()
@export_node_path("Marker2D") var access_anchor: NodePath
var definition := {}
var visual: Node2D
func _validate_property(property: Dictionary) -> void:
 if property.name == "npc_id":
  property.hint = PROPERTY_HINT_ENUM
  property.hint_string = ",".join(Catalog.read(definition_path).keys())
func _ready() -> void:
 super._ready()
 refresh_definition()
func refresh_definition() -> void:
 if not is_inside_tree(): return
 definition = Catalog.read(definition_path).get(npc_id,{}).duplicate(true)
 display_name = definition.get("display_name",npc_id)
 if interaction_id.is_empty(): interaction_id = placement_id
 if is_instance_valid(visual):
  remove_child(visual);visual.queue_free()
 visual = null
 if definition.get("legacy_visual",false) and kind in ["bar","clerk","gatekeeper"]:
  queue_redraw();return
 var path: String = definition.get("visual_scene","")
 if not path.is_empty() and ResourceLoader.exists(path,"PackedScene"):
  visual = load(path).instantiate()
  visual.name = "VisualRoot"
  add_child(visual) # Deliberately no owner: pure transient preview, never persisted twice.
  visual.scale.x = -1 if initial_facing else 1
  if visual.has_method("configure"): visual.configure(definition.get("parts",{}))
 queue_redraw()
func bind_state(state: GameStateModel) -> void:
 super.bind_state(state)
 definition = Catalog.read(definition_path).get(npc_id,{}).duplicate(true)
 visible = Catalog.condition(definition.get("visibility_condition","always"),state)
 enabled = visible
 if not (kind == "gatekeeper" and state.gate_method == "closed_sign"): display_name = definition.get("display_name",npc_id)
func get_access_points() -> Array[Vector2]:
 var anchor = get_node_or_null(access_anchor) if not access_anchor.is_empty() else null
 if anchor is Marker2D: return [anchor.global_position]
 return super.get_access_points()
func open_interaction(world: Node2D) -> void:
 if not visible or not enabled: return
 var d: Dictionary = Catalog.read(definition_path).get(npc_id,{}).duplicate(true)
 var dialogue_id: String = d.get("dialogue_id","")
 if dialogue_id.is_empty():
  world.show_panel(display_name,d.get("inspection_text","他向你点头。暂时没有要交代的事。"),[world.option("返回探索","close")]);return
 for rule in d.get("entry_rules",[]):
  if Catalog.condition(rule.get("condition","always"),world.model):
   if rule.has("legacy"):
    world.quest.interact(rule.legacy);return
   var nodes = Catalog.read("res://content/dialogues/"+dialogue_id+".json")
   if not nodes.has(rule.get("node","")): return
   world.dialogues[dialogue_id] = nodes
   nodes[rule.node].speaker = d.get("display_name",nodes[rule.node].speaker)
   world.show_dialogue(rule.node,dialogue_id)
   return
func _draw() -> void:
 if definition.get("legacy_visual",false) and kind in ["bar","clerk","gatekeeper"]: super._draw()
 elif highlighted:
  for point in get_access_points(): draw_arc(to_local(point),18,0,TAU,32,Color("292929"),2,true)
 if Engine.is_editor_hint():
  draw_circle(Vector2.ZERO,4,Color("219a87"))
  if solid_enabled: draw_rect(Rect2(ground_rect().position-position,ground_rect().size),Color(0.9,0.3,0.15,0.7),false,2)
  for point in get_access_points():
   draw_line(Vector2.ZERO,to_local(point),Color(0.2,0.5,0.9,0.6),1)
   draw_arc(to_local(point),radius,0,TAU,32,Color(0.2,0.5,0.9,0.4),1)
