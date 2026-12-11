class_name Door
extends StaticBody2D

@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var visual: CanvasItem = $Sprite2D

func set_open(open: bool) -> void:
	collision.set_deferred("disabled", open)
	visual.modulate.a = 0.25 if open else 1.0
