class_name EscapePoint
extends Area2D

signal runner_escaped

var active = false

func set_active(value):
	active = value
	if active == true:
		modulate = Color.WHITE
	else:
		modulate = Color(1.0, 1.0, 1.0, 0.55)

func _on_body_entered(body):
	if active == false:
		return

	var player = body
	if player.is_runner():
		active = false
		runner_escaped.emit()
