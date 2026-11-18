extends Area2D
class_name Lever

signal toggled(is_open: bool, lever_color: Color)

@export var lever_color: Color = Color.WHITE:
	set(value):
		lever_color = value
		if is_node_ready():
			pass

var can_interact: bool = false
var is_activated: bool = false

func _ready() -> void:
	pass

func _unhandled_input(event: InputEvent) -> void:
	if can_interact and event.is_action_pressed("interact"):
		interact()

func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		print("entering")
		can_interact = true

func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		print("exit")
		can_interact = false

func interact() -> void:
	if !is_activated:
		$AnimatedSprite2D.play()
	else:
		$AnimatedSprite2D.play_backwards()
	is_activated = !is_activated
	toggled.emit(is_activated)
