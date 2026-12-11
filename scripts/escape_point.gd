class_name EscapePoint
extends Area2D

signal runner_escaped

var active: bool = false

func set_active(value: bool) -> void:
	active = value
	modulate = Color.WHITE if active else Color(1.0, 1.0, 1.0, 0.55)

func _on_body_entered(body: Node2D) -> void:
	if not active:
		return
	var player := body as TagPlayer
	if player.is_runner():
		active = false
		runner_escaped.emit()
