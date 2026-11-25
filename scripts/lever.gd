@tool
class_name Lever
extends Area2D

signal toggled(is_open: bool)

@export var lever_color: Color = Color.RED
@export var connected_doors: Array[Door] = []:
	set(value):
		connected_doors = value
		queue_redraw()

var is_open: bool = false

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	reset_lever()
	for door in connected_doors:
		if door != null:
			toggled.connect(door.set_open)

func interact() -> void:
	is_open = !is_open
	toggled.emit(is_open)

func reset_lever() -> void:
	is_open = false
	toggled.emit(false)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		queue_redraw()

func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	for door in connected_doors:
		if door != null:
			draw_line(Vector2.ZERO, to_local(door.global_position), lever_color, 2.0)
