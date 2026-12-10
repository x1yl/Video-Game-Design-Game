extends Node2D

@export_group("Player Setup")
@export var player_scene: PackedScene
@export var player1_spawn: Marker2D
@export var player2_spawn: Marker2D
@export var players_container: Node2D

@export_group("Resource Setup")
@export var resource_scenes: Array[PackedScene] = []
@export var max_resources: int = 3
@export var resource_spawns_parent: Node2D
@export var active_resources_container: Node2D

@export_group("Interactables")
@export var interactables_parent: Node2D

var round_restarting: bool = false

func _ready() -> void:
	start_round()

func start_round() -> void:
	round_restarting = false
	reset_doors_and_levers()
	spawn_players()
	spawn_random_resources()

func reset_doors_and_levers() -> void:
	for node in interactables_parent.find_children("*", "Lever", true, false):
		node.reset_lever()

func spawn_players() -> void:
	for child in players_container.get_children():
		players_container.remove_child(child)
		child.queue_free()

	var p1 = player_scene.instantiate()
	p1.global_position = player1_spawn.global_position
	p1.name = "Player1"
	p1.player_exploded.connect(_on_player_exploded)
	players_container.add_child(p1)

	var p2 = player_scene.instantiate()
	p2.global_position = player2_spawn.global_position
	p2.name = "Player2"
	p2.player_exploded.connect(_on_player_exploded)
	players_container.add_child(p2)

func _on_player_exploded() -> void:
	if round_restarting:
		return
	round_restarting = true
	await get_tree().create_timer(1.0).timeout
	start_round()

func spawn_random_resources() -> void:
	for child in active_resources_container.get_children():
		child.queue_free()

	if resource_scenes.is_empty():
		return

	var spots: Array[Marker2D] = []
	for child in resource_spawns_parent.get_children():
		if child is Marker2D:
			spots.append(child)

	spots.shuffle()
	var count = min(max_resources, spots.size())

	for i in range(count):
		var scene: PackedScene = resource_scenes.pick_random()
		var item = scene.instantiate()
		item.global_position = spots[i].global_position
		active_resources_container.add_child(item)
