class_name Door
extends StaticBody2D

@onready var collision = $CollisionShape2D
@onready var visual = $Sprite2D

func set_open(open):
	# turn collision off when door is open
	if open == true:
		collision.set_deferred("disabled", true)
		visual.modulate.a = 0.25
	else:
		collision.set_deferred("disabled", false)
		visual.modulate.a = 1.0
