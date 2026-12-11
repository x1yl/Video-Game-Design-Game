extends Node2D

enum RoundState { COUNTDOWN, ACTIVE, ROUND_OVER, ABILITY_PICK, MATCH_OVER }
enum RoundWinner { TAGGER, RUNNER }

@export_group("Player Setup")
@export var player_scene: PackedScene
@export var runner_spawn: Marker2D
@export var tagger_spawn: Marker2D
@export var players_container: Node2D

@export_group("Round Setup")
@export_range(10.0, 300.0, 5.0) var round_duration: float = 60.0
@export_range(1.0, 5.0, 0.5) var countdown_time: float = 2.0
@export_range(0.5, 5.0, 0.5) var result_delay: float = 2.2
@export_range(0, 1, 1) var starting_tagger_index: int = 0
@export_range(1, 9, 1) var wins_to_win_match: int = 3

@export_group("Resource Setup")
@export var resource_scenes: Array[PackedScene] = []
@export var max_resources: int = 5
@export_range(1.0, 30.0, 0.5) var resource_respawn_delay: float = 4.0
@export var resource_spawns_parent: Node2D
@export var active_resources_container: Node2D

@export_group("Interactables")
@export var interactables_parent: Node2D

@export_group("Arena")
@export var escape_point: EscapePoint

var state: RoundState = RoundState.COUNTDOWN
var round_number: int = 0
var time_left: float = 0.0
var countdown_left: float = 0.0
var tagger_index: int = 0
var pending_tagger_index: int = 0
var players: Array[TagPlayer] = []
var hud: GameHUD
var _ability_ids: Array[String] = []
var scores: Array[int] = [0, 0]
var resource_respawn_left: float = 0.0

func _ready() -> void:
	hud = GameHUD.new()
	_spawn_players()
	add_child(hud)
	hud.show_escape(escape_point.get_node("Label"))

	escape_point.runner_escaped.connect(_on_runner_escaped)
	tagger_index = starting_tagger_index
	_begin_round()

func _process(delta: float) -> void:
	match state:
		RoundState.COUNTDOWN:
			countdown_left -= delta
			if countdown_left <= 0.0:
				_start_round_active()
		RoundState.ACTIVE:
			time_left -= delta
			hud.show_timer(time_left)
			resource_respawn_left -= delta
			if resource_respawn_left <= 0.0:
				resource_respawn_left = resource_respawn_delay
				if active_resources_container.get_child_count() < max_resources:
					_spawn_one_resource()
			if time_left <= 0.0:
				_end_round(
					RoundWinner.RUNNER,
					"TIME UP!\nThe tagger loses.",
					"The runner survived. You're still the tagger. Pick a new ability or upgrade."
				)

func _physics_process(_delta: float) -> void:
	if state != RoundState.ACTIVE:
		return

	var tagger := players[tagger_index]
	var runner := players[1 - tagger_index]

	if tagger.global_position.distance_to(runner.global_position) <= tagger.get_tag_range():
		runner.play_caught_effect()
		_end_round(
			RoundWinner.TAGGER,
			"TAGGED!\n" + _player_label(1 - tagger_index) + " is the tagger now.",
			"You were tagged. You become the tagger next round. Pick a starter ability."
		)

func _spawn_players() -> void:
	for child in players_container.get_children():
		child.queue_free()
	players.clear()

	for i in range(2):
		var player: TagPlayer = player_scene.instantiate()
		player.name = "Player" + str(i + 1)
		player.hud = hud
		players_container.add_child(player)
		players.append(player)

	players[0].other_player = players[1]
	players[1].other_player = players[0]

func _begin_round() -> void:
	round_number += 1
	state = RoundState.COUNTDOWN
	countdown_left = countdown_time
	time_left = round_duration
	resource_respawn_left = resource_respawn_delay

	reset_doors_and_levers()
	spawn_random_resources()
	escape_point.set_active(false)
	_ability_ids.clear()

	_assign_roles()

func _assign_roles() -> void:
	var runner_index := 1 - tagger_index
	players[tagger_index].reset_for_round(TagPlayer.Role.TAGGER, tagger_spawn.global_position)
	players[runner_index].reset_for_round(TagPlayer.Role.RUNNER, runner_spawn.global_position)

func _start_round_active() -> void:
	state = RoundState.ACTIVE
	for player in players:
		player.set_controls_enabled(true)
	escape_point.set_active(true)

func _end_round(winner: RoundWinner, banner_text: String, pick_subtitle: String) -> void:
	state = RoundState.ROUND_OVER
	escape_point.set_active(false)
	for player in players:
		player.set_controls_enabled(false)

	var winner_index := tagger_index
	if winner == RoundWinner.TAGGER:
		pending_tagger_index = 1 - tagger_index
	else:
		winner_index = 1 - tagger_index
		pending_tagger_index = tagger_index

	hud.show_banner(banner_text)
	scores[winner_index] += 1

	await get_tree().create_timer(result_delay).timeout

	if scores[winner_index] >= wins_to_win_match:
		_show_match_over(winner_index)
		return
	_show_ability_pick(pick_subtitle)

func _show_ability_pick(subtitle: String) -> void:
	state = RoundState.ABILITY_PICK
	var next_tagger := players[pending_tagger_index]
	var options := _ability_options_for(next_tagger)

	if options.is_empty():
		hud.show_loadout_maxed(_player_label(pending_tagger_index))
		await get_tree().create_timer(1.5).timeout
		tagger_index = pending_tagger_index
		_begin_round()
		return

	_ability_ids.clear()
	for option in options:
		_ability_ids.append(str(option["id"]))
	hud.show_ability_pick(_player_label(pending_tagger_index), subtitle, options)

func _show_match_over(winner_index: int) -> void:
	state = RoundState.MATCH_OVER
	escape_point.set_active(false)
	for player in players:
		player.set_controls_enabled(false)
	hud.show_match_over(_player_label(winner_index), scores, round_number)

func _restart() -> void:
	scores = [0, 0]
	round_number = 0
	tagger_index = starting_tagger_index
	pending_tagger_index = tagger_index
	state = RoundState.ROUND_OVER
	for player in players:
		player.clear_abilities()
	_begin_round()

func _ability_options_for(player: TagPlayer) -> Array:
	var options: Array = []
	for ability in TaggerAbilities.LIST:
		var id: String = ability["id"]
		var current := player.get_ability_level(id)
		var max_level := int(ability["max_level"])
		if current >= max_level:
			continue

		var next_level := current + 1
		options.append({
			"id": id,
			"name": ability["name"],
			"level_label": "NEW" if current == 0 else "Lv " + str(current) + " → " + str(next_level),
			"description": TaggerAbilities.describe(id, next_level),
		})

	return options

func _choose_ability(ability_id: String) -> void:
	state = RoundState.ROUND_OVER
	var next_tagger := players[pending_tagger_index]
	next_tagger.grant_ability(ability_id)
	_ability_ids.clear()

	tagger_index = pending_tagger_index
	await get_tree().create_timer(1.2).timeout
	_begin_round()

func _on_runner_escaped() -> void:
	_end_round(
		RoundWinner.RUNNER,
		"ESCAPED!\nThe runner got out. The tagger loses.",
		"The runner escaped. The tagger loses. Pick a new ability or upgrade."
	)

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return

	if state == RoundState.MATCH_OVER:
		if key.keycode == KEY_R or key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
			_restart()
		return

	if state != RoundState.ABILITY_PICK:
		return

	match key.keycode:
		KEY_1, KEY_KP_1:
			_choose_ability(_ability_ids[0])
		KEY_2, KEY_KP_2:
			_choose_ability(_ability_ids[1])
		KEY_3, KEY_KP_3:
			_choose_ability(_ability_ids[2])

func _player_label(index: int) -> String:
	return "P" + str(index + 1)

func reset_doors_and_levers() -> void:
	for node in interactables_parent.find_children("*", "Lever", true, false):
		node.reset_lever()

func spawn_random_resources() -> void:
	for child in active_resources_container.get_children():
		active_resources_container.remove_child(child)
		child.queue_free()

	var spots := _resource_spots()
	spots.shuffle()

	for i in range(max_resources):
		_spawn_resource_at(spots[i])

func _spawn_one_resource() -> void:
	var free_spots := _free_resource_spots()
	_spawn_resource_at(free_spots.pick_random())

func _spawn_resource_at(marker: Marker2D) -> void:
	var scene: PackedScene = resource_scenes.pick_random()
	var item = scene.instantiate()
	item.global_position = marker.global_position
	active_resources_container.add_child(item)

func _resource_spots() -> Array[Marker2D]:
	var spots: Array[Marker2D] = []
	for child in resource_spawns_parent.get_children():
		spots.append(child as Marker2D)
	return spots

func _free_resource_spots() -> Array[Marker2D]:
	var free_spots: Array[Marker2D] = []
	for marker in _resource_spots():
		var occupied := false
		for resource in active_resources_container.get_children():
			var item := resource as Node2D
			if item.global_position.distance_to(marker.global_position) < 12.0:
				occupied = true
				break
		if not occupied:
			free_spots.append(marker)
	return free_spots
