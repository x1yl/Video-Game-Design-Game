class_name Door
extends StaticBody2D

@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var visual: CanvasItem = $Sprite2D

func _ready() -> void:
	pass

func set_open(open: bool) -> void:
	# Disable collision and fade out when open
	collision.set_deferred("disabled", open)
	visual.modulate.a = 0.25 if open else 1.0
