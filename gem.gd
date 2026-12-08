class_name Gem
extends Area2D
@export var meter_amount: float = 15.0

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player1" or body.name == "Player2":
		if body.has_method("add_meter"):
			body.add_meter(meter_amount)
		queue_free()
