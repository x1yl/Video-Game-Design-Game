extends StaticBody2D
class_name Door

@export var door_color: Color = Color.WHITE

func _ready() -> void:
	$Sprite2D.modulate = door_color

func set_open(is_open: bool) -> void:
	print("Door (", door_color, ") open state: ", is_open)
	$Sprite2D.visible = !is_open
	$CollisionShape2D.set_deferred("disabled", is_open)
