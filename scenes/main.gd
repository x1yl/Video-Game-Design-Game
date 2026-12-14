extends Control

@onready var vp1: SubViewport = $VBoxContainer/SubViewportContainer/SubViewport
@onready var vp2: SubViewport = $VBoxContainer/SubViewportContainer2/SubViewport
@onready var cam1: Camera2D = $VBoxContainer/SubViewportContainer/SubViewport/Camera2D
@onready var cam2: Camera2D = $VBoxContainer/SubViewportContainer2/SubViewport/Camera2D
@onready var level: Node2D = $VBoxContainer/SubViewportContainer/SubViewport/Level

func _ready() -> void:
	vp2.world_2d = vp1.world_2d

	# Connect spawned players to their respective cameras
	var p1: TagPlayer = level.players[0]
	var p2: TagPlayer = level.players[1]
	p1.get_node("RemoteTransform2D").remote_path = p1.get_node("RemoteTransform2D").get_path_to(cam1)
	p2.get_node("RemoteTransform2D").remote_path = p2.get_node("RemoteTransform2D").get_path_to(cam2)

	cam1.enabled = true
	cam2.enabled = true

	var hud_layer := CanvasLayer.new()
	add_child(hud_layer)
	level.hud.reparent(hud_layer)
	level.hud.position = Vector2(20, 20)

func _unhandled_key_input(event: InputEvent) -> void:
	vp1.push_input(event)
