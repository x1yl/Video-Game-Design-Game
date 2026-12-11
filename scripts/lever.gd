class_name Lever
extends Area2D

signal toggled(is_open: bool)

@export var lever_color: Color = Color.RED
@export var connected_doors: Array[Door] = []

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var is_open: bool = false
var players_in_range: Array[TagPlayer] = []

func _ready() -> void:
	anim.modulate = lever_color
	reset_lever()
	for door in connected_doors:
		door.modulate = lever_color
		toggled.connect(door.set_open)

func _process(_delta: float) -> void:
	for player in players_in_range:
		if Input.is_action_just_pressed(player.prefix + "interact"):
			interact()
			break

func interact() -> void:
	is_open = !is_open
	_update_visuals()
	toggled.emit(is_open)

func reset_lever() -> void:
	is_open = false
	anim.animation = "open"
	anim.frame = 0
	anim.stop()
	toggled.emit(false)

func _update_visuals() -> void:
	if is_open:
		anim.play("open")
	else:
		anim.play("closed")

func _on_body_entered(body: Node2D) -> void:
	players_in_range.append(body as TagPlayer)

func _on_body_exited(body: Node2D) -> void:
	players_in_range.erase(body as TagPlayer)
