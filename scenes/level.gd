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

func _ready() -> void:
	start_round()

func start_round() -> void:
	reset_doors_and_levers()
	spawn_players()
	spawn_random_resources()

func reset_doors_and_levers() -> void:
	# Finds every Lever inside Interactables (even inside Zone subfolders) and resets it
	for node in interactables_parent.find_children("*", "Lever", true, false):
		node.reset_lever()

func spawn_players() -> void:
	for child in players_container.get_children():
		players_container.remove_child(child)
		child.queue_free()

	var p1 = player_scene.instantiate()
	p1.global_position = player1_spawn.global_position
	p1.name = "Player1"
	players_container.add_child(p1)

	var p2 = player_scene.instantiate()
	p2.global_position = player2_spawn.global_position
	p2.name = "Player2"
	players_container.add_child(p2)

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
		
		
		
		
		#TagArena (Node2D)  <-- Attach game_manager.gd here
 #├── TileMaps (Node2D)
 #│    ├── Background (TileMapLayer)
 #│    └── Terrain (TileMapLayer)
 #├── Interactables (Node2D)
 #│    ├── Zone_West (Node2D)
 #│    │    ├── Lever_Red (Lever)
 #│    │    ├── Door_Red1 (Door)
 #│    │    └── Door_Red2 (Door)
 #│    └── Zone_East (Node2D)
 #│         ├── Lever_Blue (Lever)
 #│         └── Door_Blue1 (Door)
 #├── SpawnPoints (Node2D)
 #│    ├── Player1Spawn (Marker2D)
 #│    ├── Player2Spawn (Marker2D)
 #│    └── ResourceSpawns (Node2D)
 #│         ├── Spot_1 (Marker2D)
 #│         ├── Spot_2 (Marker2D)
 #│         ├── Spot_3 (Marker2D)
 #│         └── Spot_4 (Marker2D)
 #└── DynamicEntities (Node2D)
	  #├── Players (Node2D)
	  #└── ActiveResources (Node2D)
