class_name Door
extends StaticBody2D

@export var door_color: Color = Color.RED

@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var visual: CanvasItem = $Sprite2D # Or ColorRect

func _ready() -> void:
	modulate = door_color

func set_open(open: bool) -> void:
	# Disable collision and fade out when open
	collision.set_deferred("disabled", open)
	visual.modulate.a = 0.25 if open else 1.0
