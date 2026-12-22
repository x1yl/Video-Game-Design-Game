extends Node2D

@export_group("Player Setup")
@export var player_scene: PackedScene
@export var runner_spawn: Marker2D
@export var tagger_spawn: Marker2D
@export var players_container: Node2D

@export_group("Round Setup")
@export var round_duration = 60.0
@export var countdown_time = 2.0
@export var result_delay = 2.2
@export var starting_tagger_index = 0
@export var wins_to_win_match = 3

@export_group("Resource Setup")
@export var resource_scenes: Array[PackedScene] = []
@export var max_resources = 5
@export var resource_respawn_delay = 4.0
@export var resource_spawns_parent: Node2D
@export var active_resources_container: Node2D

@export_group("Interactables")
@export var interactables_parent: Node2D

@export_group("Arena")
@export var escape_point: EscapePoint

@export_group("Map Spin")
@export var spin_duration = 6.0
@export var spin_speed = 120.0

# game states
var state = "countdown"
var round_number = 0
var time_left = 0.0
var countdown_left = 0.0
var tagger_index = 0
var pending_tagger_index = 0
var players = []
var hud
var ability_ids = []
var scores = [0, 0]
var resource_respawn_left = 0.0

# map spin stuff
var spin_time_left = 0.0
var spin_angle = 0.0
var spin_pivot = Vector2.ZERO
var spin_nodes = []

func _ready():
	# find the middle of the map so it spins around its own center
	var terrain = $TileMaps/Terrain
	var used = terrain.get_used_rect()
	var tile_size = terrain.tile_set.tile_size
	var center_x = (used.position.x + used.size.x / 2.0) * tile_size.x
	var center_y = (used.position.y + used.size.y / 2.0) * tile_size.y
	spin_pivot = Vector2(center_x, center_y)

	# everything that spins with the map, players ride along with it
	spin_nodes = [$TileMaps, $Interactables, $SpawnPoints, $Entities, $Border, $Players]

	hud = GameHUD.new()
	_spawn_players()
	add_child(hud)
	hud.show_escape(escape_point.get_node("Label"))

	escape_point.runner_escaped.connect(_on_runner_escaped)
	tagger_index = starting_tagger_index
	_begin_round()

func _process(delta):
	if state == "countdown":
		countdown_left = countdown_left - delta
		if countdown_left <= 0.0:
			_start_round_active()

	elif state == "active":
		time_left = time_left - delta
		hud.show_timer(time_left)

		# spawn gems
		resource_respawn_left = resource_respawn_left - delta
		if resource_respawn_left <= 0.0:
			resource_respawn_left = resource_respawn_delay
			if active_resources_container.get_child_count() < max_resources:
				_spawn_one_resource()

		# if timer runs out runner wins
		if time_left <= 0.0:
			_end_round("runner", "TIME UP!\nThe tagger loses.", "The runner survived. You're still the tagger. Pick a new ability or upgrade.")

func _update_map_spin(delta):
	# spin the map while the spin timer is running
	if spin_time_left > 0.0:
		spin_time_left = spin_time_left - delta
		if spin_time_left > 0.0:
			spin_angle = spin_angle + deg_to_rad(spin_speed) * delta
			_apply_map_rotation()
		else:
			# spin is over, put the map back where it was
			_reset_map_rotation()
			_put_players_back_on_map()

func _physics_process(delta):
	_update_map_spin(delta)

	if state != "active":
		return

	var tagger = players[tagger_index]
	var runner = players[1 - tagger_index]

	# check if tagger touched runner
	var distance = tagger.global_position.distance_to(runner.global_position)
	if distance <= tagger.get_tag_range():
		runner.play_caught_effect()
		_end_round("tagger", "TAGGED!\n" + _player_label(1 - tagger_index) + " is the tagger now.", "You were tagged. You become the tagger next round. Pick a starter ability.")

func _spawn_players():
	# remove old players
	for child in players_container.get_children():
		child.queue_free()
	players.clear()

	# make player 1 and player 2
	var i = 0
	while i < 2:
		var player = player_scene.instantiate()
		player.name = "Player" + str(i + 1)
		player.hud = hud
		players_container.add_child(player)
		players.append(player)
		i = i + 1

	players[0].other_player = players[1]
	players[1].other_player = players[0]

func _begin_round():
	round_number = round_number + 1
	state = "countdown"
	countdown_left = countdown_time
	time_left = round_duration
	resource_respawn_left = resource_respawn_delay

	reset_doors_and_levers()
	spawn_random_resources()
	escape_point.set_active(false)
	ability_ids.clear()

	_reset_map_rotation()
	_assign_roles()

func _assign_roles():
	var runner_index = 1 - tagger_index
	players[tagger_index].reset_for_round(TagPlayer.Role.TAGGER, tagger_spawn.global_position)
	players[runner_index].reset_for_round(TagPlayer.Role.RUNNER, runner_spawn.global_position)

func _start_round_active():
	state = "active"
	for player in players:
		player.set_controls_enabled(true)
	escape_point.set_active(true)

func _end_round(winner, banner_text, pick_subtitle):
	state = "round_over"
	escape_point.set_active(false)

	for player in players:
		player.set_controls_enabled(false)

	var winner_index = tagger_index
	if winner == "tagger":
		pending_tagger_index = 1 - tagger_index
	else:
		winner_index = 1 - tagger_index
		pending_tagger_index = tagger_index

	hud.show_banner(banner_text)
	scores[winner_index] = scores[winner_index] + 1

	await get_tree().create_timer(result_delay).timeout

	# check if someone won the whole match
	if scores[winner_index] >= wins_to_win_match:
		_show_match_over(winner_index)
		return

	_show_ability_pick(pick_subtitle)

func _show_ability_pick(subtitle):
	state = "ability_pick"
	var next_tagger = players[pending_tagger_index]
	var options = _ability_options_for(next_tagger)

	if options.is_empty():
		hud.show_loadout_maxed(_player_label(pending_tagger_index))
		await get_tree().create_timer(1.5).timeout
		tagger_index = pending_tagger_index
		_begin_round()
		return

	ability_ids.clear()
	for option in options:
		ability_ids.append(str(option["id"]))

	hud.show_ability_pick(_player_label(pending_tagger_index), subtitle, options)

func _show_match_over(winner_index):
	state = "match_over"
	escape_point.set_active(false)
	for player in players:
		player.set_controls_enabled(false)
	hud.show_match_over(_player_label(winner_index), scores, round_number)

func _restart():
	scores = [0, 0]
	round_number = 0
	tagger_index = starting_tagger_index
	pending_tagger_index = tagger_index
	state = "round_over"

	for player in players:
		player.clear_abilities()

	_begin_round()

func _ability_options_for(player):
	var options = []
	for ability in TaggerAbilities.LIST:
		var id = ability["id"]
		var current = player.get_ability_level(id)
		var max_level = int(ability["max_level"])

		if current >= max_level:
			pass
		else:
			var next_level = current + 1
			var level_label = "NEW"
			if current != 0:
				level_label = "Lv " + str(current) + " → " + str(next_level)

			options.append({
				"id": id,
				"name": ability["name"],
				"level_label": level_label,
				"description": TaggerAbilities.describe(id, next_level),
			})

	return options

func _choose_ability(ability_id):
	state = "round_over"
	var next_tagger = players[pending_tagger_index]
	next_tagger.grant_ability(ability_id)
	ability_ids.clear()

	tagger_index = pending_tagger_index
	await get_tree().create_timer(1.2).timeout
	_begin_round()

func _on_runner_escaped():
	_end_round("runner", "ESCAPED!\nThe runner got out. The tagger loses.", "The runner escaped. The tagger loses. Pick a new ability or upgrade.")

func _unhandled_key_input(event):
	if event is InputEventKey:
		var key = event
		if key.pressed == false or key.echo == true:
			return

		# test key: T spins the map
		if key.keycode == KEY_T:
			spin_map()

		if state == "match_over":
			if key.keycode == KEY_R or key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
				_restart()
			return

		if state != "ability_pick":
			return

		# pick ability with number keys
		if key.keycode == KEY_1 or key.keycode == KEY_KP_1:
			if ability_ids.size() > 0:
				_choose_ability(ability_ids[0])
		elif key.keycode == KEY_2 or key.keycode == KEY_KP_2:
			if ability_ids.size() > 1:
				_choose_ability(ability_ids[1])
		elif key.keycode == KEY_3 or key.keycode == KEY_KP_3:
			if ability_ids.size() > 2:
				_choose_ability(ability_ids[2])

func _player_label(index):
	return "P" + str(index + 1)

func spin_map():
	# only start if it is not already spinning
	if spin_time_left <= 0.0:
		spin_time_left = spin_duration

func _apply_map_rotation():
	# rotate the map around its center, not the top left corner
	for node in spin_nodes:
		node.rotation = spin_angle
		node.position = spin_pivot - spin_pivot.rotated(spin_angle)

func _reset_map_rotation():
	spin_time_left = 0.0
	spin_angle = 0.0
	for node in spin_nodes:
		node.rotation = 0.0
		node.position = Vector2.ZERO

func _put_players_back_on_map():
	# the spinning map can drop a player under the floor, so fix that
	var i = 0
	while i < players.size():
		var player = players[i]
		if player.global_position.y > 600.0:
			var spawn = runner_spawn
			if i == tagger_index:
				spawn = tagger_spawn
			player.global_position = spawn.global_position
			player.velocity = Vector2.ZERO
		i = i + 1

func reset_doors_and_levers():
	var levers = interactables_parent.find_children("*", "Lever", true, false)
	for node in levers:
		node.reset_lever()

func spawn_random_resources():
	# clear old gems first
	for child in active_resources_container.get_children():
		active_resources_container.remove_child(child)
		child.queue_free()

	var spots = _resource_spots()
	spots.shuffle()

	var i = 0
	while i < max_resources and i < spots.size():
		_spawn_resource_at(spots[i])
		i = i + 1

func _spawn_one_resource():
	var free_spots = _free_resource_spots()
	if free_spots.size() > 0:
		var marker = free_spots.pick_random()
		_spawn_resource_at(marker)

func _spawn_resource_at(marker):
	var scene = resource_scenes.pick_random()
	var item = scene.instantiate()
	item.global_position = marker.global_position
	active_resources_container.add_child(item)

func _resource_spots():
	var spots = []
	for child in resource_spawns_parent.get_children():
		spots.append(child)
	return spots

func _free_resource_spots():
	var free_spots = []
	for marker in _resource_spots():
		var occupied = false
		for resource in active_resources_container.get_children():
			var item = resource
			if item.global_position.distance_to(marker.global_position) < 12.0:
				occupied = true
				break
		if occupied == false:
			free_spots.append(marker)
	return free_spots
