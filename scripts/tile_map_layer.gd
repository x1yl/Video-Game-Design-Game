extends TileMapLayer

@export var lever_scene: PackedScene
@export var door_scene: PackedScene

func _ready() -> void:
	# Spawn a red lever at (2, 8) connected to 2 red doors at (8, 5) and (9, 5)
	spawn_lever_and_doors(Vector2i(2, 8), [Vector2i(8, 5), Vector2i(9, 5)], Color.RED)
	
	# Spawn a blue lever at (4, 8) connected to 1 blue door at (10, 3)
	spawn_lever_and_doors(Vector2i(4, 8), [Vector2i(10, 3)], Color.DODGER_BLUE)

func spawn_lever_and_doors(lever_cell: Vector2i, door_cells: Array[Vector2i], color: Color) -> void:
	var lever: Lever = lever_scene.instantiate()
	lever.lever_color = color
	lever.position = map_to_local(lever_cell)
	add_child(lever, true)

	for cell in door_cells:
		var door: Door = door_scene.instantiate()
		door.door_color = color
		door.position = map_to_local(cell)
		add_child(door, true)
		lever.toggled.connect(door.set_open)
