extends Control

## Silksong-style follow cameras: smooth lagged tracking with a deadzone,
## lookahead toward where the player is facing/moving, softer vertical
## follow, and a hard clamp so the view never leaves the level.
## Each split-screen half runs its own instance for its player.

@export var level_bounds := Rect2(0, 0, 3072, 640)
@export var view_height := 420.0
@export var deadzone_fraction := Vector2(0.36, 0.28)
@export var lookahead_x := 56.0
@export var lookahead_y := 28.0
@export var follow_speed_x := 5.0
@export var follow_speed_y := 3.5
@export var lookahead_speed := 4.0

@onready var vp1: SubViewport = $VBoxContainer/SubViewportContainer/SubViewport
@onready var vp2: SubViewport = $VBoxContainer/SubViewportContainer2/SubViewport
@onready var cam1: Camera2D = $VBoxContainer/SubViewportContainer/SubViewport/Camera2D
@onready var cam2: Camera2D = $VBoxContainer/SubViewportContainer2/SubViewport/Camera2D
@onready var level: Node2D = $VBoxContainer/SubViewportContainer/SubViewport/Level

var _cameras: Array[Camera2D] = []
var _viewports: Array[SubViewport] = []
var _focus: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _look: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _has_focus: Array[bool] = [false, false]

func _ready() -> void:
	vp2.world_2d = vp1.world_2d

	cam1.enabled = true
	cam2.enabled = true

	_cameras = [cam1, cam2]
	_viewports = [vp1, vp2]

	# Re-frame whenever the window changes size.
	vp1.size_changed.connect(_frame_cameras)
	vp2.size_changed.connect(_frame_cameras)
	_frame_cameras()
	_snap_all()

	var hud_layer := CanvasLayer.new()
	add_child(hud_layer)
	level.hud.reparent(hud_layer)
	level.hud.position = Vector2(20, 20)

func _process(delta: float) -> void:
	if level.players.size() < 2:
		return
	for i in range(2):
		_update_camera(i, delta)

func _update_camera(index: int, delta: float) -> void:
	var camera := _cameras[index]
	var viewport := _viewports[index]
	if viewport.size.x <= 0 or viewport.size.y <= 0:
		return

	var player: TagPlayer = level.players[index]
	var visible := Vector2(viewport.size) / camera.zoom.x

	# Lookahead: shift the anchor toward where the player faces, and
	# peek upward while rising so platforms overhead get revealed.
	var look_target := Vector2(player.facing * lookahead_x, 0.0)
	if player.velocity.y < -40.0:
		look_target.y = -lookahead_y
	elif player.velocity.y > 80.0:
		look_target.y = lookahead_y * 0.5
	_look[index] = _look[index].lerp(
		look_target, 1.0 - exp(-lookahead_speed * delta)
	)
	var anchor := player.global_position + _look[index]

	if not _has_focus[index] or anchor.distance_to(_focus[index]) > visible.x * 1.5:
		# First frame, or the player teleported (new round): snap.
		_focus[index] = anchor
		_has_focus[index] = true
	else:
		# Deadzone: the camera only starts moving once the anchor
		# leaves the center box, and then only enough to bring it
		# back to the edge of that box.
		var dead := Vector2(
			visible.x * 0.5 * deadzone_fraction.x,
			visible.y * 0.5 * deadzone_fraction.y
		)
		var desired := _focus[index]
		var offset := anchor - _focus[index]
		if absf(offset.x) > dead.x:
			desired.x = anchor.x - signf(offset.x) * dead.x
		if absf(offset.y) > dead.y:
			desired.y = anchor.y - signf(offset.y) * dead.y

		# Exponential smoothing; Y trails X, like Silksong.
		var wx := 1.0 - exp(-follow_speed_x * delta)
		var wy := 1.0 - exp(-follow_speed_y * delta)
		_focus[index].x = lerpf(_focus[index].x, desired.x, wx)
		_focus[index].y = lerpf(_focus[index].y, desired.y, wy)

	_focus[index] = _clamp_focus(_focus[index], visible)
	camera.position = _focus[index]

func _clamp_focus(focus: Vector2, visible: Vector2) -> Vector2:
	var half := visible * 0.5
	var lo := level_bounds.position + half
	var hi := level_bounds.position + level_bounds.size - half
	var center := level_bounds.get_center()
	return Vector2(
		center.x if lo.x > hi.x else clampf(focus.x, lo.x, hi.x),
		center.y if lo.y > hi.y else clampf(focus.y, lo.y, hi.y)
	)

func _snap_all() -> void:
	for i in range(2):
		var player: TagPlayer = level.players[i]
		_focus[i] = player.global_position
		var zoom_level := _cameras[i].zoom.x
		if zoom_level > 0.0:
			var visible := Vector2(_viewports[i].size) / zoom_level
			_focus[i] = _clamp_focus(_focus[i], visible)
		_has_focus[i] = true
		_cameras[i].position = _focus[i]

func _frame_cameras() -> void:
	for i in range(_cameras.size()):
		var viewport := _viewports[i]
		if viewport.size.y > 0:
			var zoom_level := maxf(float(viewport.size.y) / view_height, 0.1)
			_cameras[i].zoom = Vector2(zoom_level, zoom_level)

func _unhandled_key_input(event: InputEvent) -> void:
	vp1.push_input(event)
