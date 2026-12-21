class_name Lever
extends Area2D

signal toggled(is_open)

@export var lever_color = Color.RED
@export var connected_doors: Array[Door] = []

@onready var anim = $AnimatedSprite2D

var is_open = false
var players_in_range = []

func _ready():
	anim.modulate = lever_color
	reset_lever()

	# connect this lever to doors
	for door in connected_doors:
		door.modulate = lever_color
		toggled.connect(door.set_open)

func _process(_delta):
	for player in players_in_range:
		if Input.is_action_just_pressed(player.prefix + "interact"):
			interact()
			break

func interact():
	if is_open == false:
		is_open = true
	else:
		is_open = false

	_update_visuals()
	toggled.emit(is_open)

func reset_lever():
	is_open = false
	anim.animation = "open"
	anim.frame = 0
	anim.stop()
	toggled.emit(false)

func _update_visuals():
	if is_open == true:
		anim.play("open")
	else:
		anim.play("closed")

func _on_body_entered(body):
	players_in_range.append(body)

func _on_body_exited(body):
	players_in_range.erase(body)
