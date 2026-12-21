extends Control

@export var lookahead_x := 56.0
@export var lookahead_y := 28.0

@onready var vp1: SubViewport = $VBoxContainer/SubViewportContainer/SubViewport
@onready var vp2: SubViewport = $VBoxContainer/SubViewportContainer2/SubViewport
@onready var cam1: Camera2D = $VBoxContainer/SubViewportContainer/SubViewport/Camera2D
@onready var cam2: Camera2D = $VBoxContainer/SubViewportContainer2/SubViewport/Camera2D
@onready var level: Node2D = $VBoxContainer/SubViewportContainer/SubViewport/Level
@onready var tile_map: TileMapLayer = $VBoxContainer/SubViewportContainer/SubViewport/Level/TileMaps/Terrain

var _cameras: Array[Camera2D]

func _ready() -> void:
	vp2.world_2d = vp1.world_2d
	_cameras = [cam1, cam2]

	var used := tile_map.get_used_rect()
	var tile_size := tile_map.tile_set.tile_size
	var bounds := Rect2i(used.position * tile_size, used.size * tile_size)

	for i in 2:
		_cameras[i].limit_left = bounds.position.x
		_cameras[i].limit_top = bounds.position.y - 100
		_cameras[i].limit_right = bounds.end.x
		_cameras[i].limit_bottom = bounds.end.y
		_cameras[i].position = level.players[i].global_position
		_cameras[i].reset_smoothing()

	var hud_layer := CanvasLayer.new()
	add_child(hud_layer)
	level.hud.reparent(hud_layer)
	level.hud.position = Vector2(20, 20)

func _process(_delta: float) -> void:
	for i in 2:
		var player: TagPlayer = level.players[i]
		var look := Vector2(player.facing * lookahead_x, 0.0)
		if player.velocity.y < -40.0:
			look.y = -lookahead_y
		elif player.velocity.y > 80.0:
			look.y = lookahead_y * 0.5

		_cameras[i].position = player.global_position + look

func _unhandled_key_input(event: InputEvent) -> void:
	vp1.push_input(event)
