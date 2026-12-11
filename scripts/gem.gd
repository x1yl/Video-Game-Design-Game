class_name Gem
extends Area2D

@export var meter_amount: float = 20.0

func _on_body_entered(body: Node2D) -> void:
	var player := body as TagPlayer
	if player.can_collect_gems():
		player.add_meter(meter_amount)
		queue_free()
