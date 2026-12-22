extends Control

@export var lookahead_x = 56.0
@export var lookahead_y = 28.0

@onready var vp1 = $VBoxContainer/SubViewportContainer/SubViewport
@onready var vp2 = $VBoxContainer/SubViewportContainer2/SubViewport
@onready var cam1 = $VBoxContainer/SubViewportContainer/SubViewport/Camera2D
@onready var cam2 = $VBoxContainer/SubViewportContainer2/SubViewport/Camera2D
@onready var level = $VBoxContainer/SubViewportContainer/SubViewport/Level
@onready var tile_map = $VBoxContainer/SubViewportContainer/SubViewport/Level/TileMaps/Terrain

# camera limits of the normal (not spun) map
var map_left = 0
var map_top = 0
var map_right = 0
var map_bottom = 0
var limits_are_on = true

func _ready():
	# make both viewports show the same world
	vp2.world_2d = vp1.world_2d

	# get map size
	var used = tile_map.get_used_rect()
	var tile_size = tile_map.tile_set.tile_size
	map_left = used.position.x * tile_size.x
	map_top = used.position.y * tile_size.y - 100
	map_right = used.end.x * tile_size.x
	map_bottom = used.end.y * tile_size.y

	# setup camera 1
	cam1.position = level.players[0].global_position
	cam1.reset_smoothing()

	# setup camera 2
	cam2.position = level.players[1].global_position
	cam2.reset_smoothing()

	_set_camera_limits(true)

	# put hud on screen
	var hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	level.hud.reparent(hud_layer)
	level.hud.position = Vector2(20, 20)

	# small hint for the map spin test
	var hint = Label.new()
	hint.text = "T: spin map"
	hint.position = Vector2(20, 60)
	hud_layer.add_child(hint)

func _process(_delta):
	# while the map is spun around, the old map edges don't line up anymore
	if level.spin_time_left > 0.0 and limits_are_on == true:
		limits_are_on = false
		_set_camera_limits(false)
	elif level.spin_time_left <= 0.0 and limits_are_on == false:
		limits_are_on = true
		_set_camera_limits(true)

	# move camera 1 a little bit in front of player 1
	var player1 = level.players[0]
	var look1 = Vector2(player1.facing * lookahead_x, 0.0)
	if player1.velocity.y < -40.0:
		look1.y = -lookahead_y
	elif player1.velocity.y > 80.0:
		look1.y = lookahead_y * 0.5
	cam1.position = player1.global_position + look1

	# move camera 2 a little bit in front of player 2
	var player2 = level.players[1]
	var look2 = Vector2(player2.facing * lookahead_x, 0.0)
	if player2.velocity.y < -40.0:
		look2.y = -lookahead_y
	elif player2.velocity.y > 80.0:
		look2.y = lookahead_y * 0.5
	cam2.position = player2.global_position + look2

func _set_camera_limits(on):
	for cam in [cam1, cam2]:
		if on == true:
			cam.limit_left = map_left
			cam.limit_top = map_top
			cam.limit_right = map_right
			cam.limit_bottom = map_bottom
		else:
			cam.limit_left = -1000000
			cam.limit_top = -1000000
			cam.limit_right = 1000000
			cam.limit_bottom = 1000000

func _unhandled_key_input(event):
	vp1.push_input(event)
