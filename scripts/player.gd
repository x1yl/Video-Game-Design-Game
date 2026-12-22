class_name TagPlayer
extends CharacterBody2D

enum Role { RUNNER, TAGGER }

# basic movement stuff
const SPEED = 300.0
const JUMP_VELOCITY = -400.0
const CEILING_SPEED_MULTIPLIER = 0.45
const CEILING_STICK_FORCE = -60.0
const CEILING_SNAP_FORCE = -350.0
const CEILING_GRACE_TIME = 0.15
const CLING_WINDOW_TIME = 0.15

# tag / ult stuff
const BASE_TAG_RANGE = 26.0
const ULT_SPEED_MULTIPLIER = 1.6
const ULT_DURATION = 3.0
const MAX_METER = 100.0
const CLOSING_IN_RANGE = 220.0

var prefix = "p1_"
var role = Role.RUNNER
var meter = 0.0
var controls_enabled = false
var facing = 1.0
var is_caught = false
var ult_active = false
var is_ceiling_stuck = false
var other_player = null
var tagger_abilities = {}
var hud

# ceiling cling
var ceiling_grace = 0.0
var cling_timer = 0.0
var snap_frames = 0

@onready var sprite = $Sprite2D
@onready var meter_bar = $MeterBar
@onready var tag_label = $TagLabel
@onready var ult_label = $UltLabel
@onready var collision_shape = $CollisionShape2D

func _ready():
	# player 2 uses different keys
	if name == "Player2":
		prefix = "p2_"
		facing = -1.0

	meter_bar.max_value = MAX_METER
	meter_bar.value = meter
	if is_runner():
		meter_bar.visible = true
	else:
		meter_bar.visible = false
	update_bar_color()
	_refresh_labels()

func _physics_process(delta):
	if is_caught == true:
		return

	# the map can spin, so do the physics in map space and rotate back at the end
	var map_angle = global_rotation
	velocity = velocity.rotated(-map_angle)
	up_direction = Vector2.UP.rotated(map_angle)

	# ceiling cling timers
	if is_on_ceiling():
		ceiling_grace = CEILING_GRACE_TIME
	else:
		ceiling_grace = ceiling_grace - delta

	cling_timer = cling_timer - delta

	if controls_enabled == true:
		# press cling button
		if Input.is_action_just_pressed(prefix + "cling"):
			if is_ceiling_stuck == true:
				_detach_ceiling()
			else:
				cling_timer = CLING_WINDOW_TIME

		# if player pressed cling and is near ceiling then stick
		if cling_timer > 0.0 and ceiling_grace > 0.0:
			is_ceiling_stuck = true
			sprite.flip_v = true
			cling_timer = 0.0
			ceiling_grace = 0.0
			snap_frames = 3

		# jump
		if Input.is_action_just_pressed(prefix + "jump"):
			if is_ceiling_stuck == true:
				_detach_ceiling()
			elif is_on_floor():
				velocity.y = JUMP_VELOCITY

		# use ult
		if Input.is_action_just_pressed(prefix + "ult"):
			_try_activate_ult()

	# gravity / ceiling stick
	if is_ceiling_stuck == true:
		if snap_frames > 0:
			velocity.y = CEILING_SNAP_FORCE
		else:
			velocity.y = CEILING_STICK_FORCE
	elif not is_on_floor():
		velocity = velocity + get_gravity() * delta

	# left and right movement
	if controls_enabled == true:
		var direction = Input.get_axis(prefix + "left", prefix + "right")
		var speed = SPEED * get_speed_multiplier()
		if direction != 0.0:
			facing = direction
			velocity.x = direction * speed
		else:
			velocity.x = move_toward(velocity.x, 0.0, speed)
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * delta)

	# rotate back to the real world before moving
	velocity = velocity.rotated(map_angle)
	move_and_slide()

	# stop sticking if not touching ceiling
	if snap_frames > 0:
		snap_frames = snap_frames - 1
	elif is_ceiling_stuck == true and not is_on_ceiling():
		_detach_ceiling()

func _detach_ceiling():
	is_ceiling_stuck = false
	sprite.flip_v = false
	velocity.y = 0.0
	ceiling_grace = 0.0
	cling_timer = 0.0
	snap_frames = 0

func is_runner():
	if role == Role.RUNNER:
		return true
	else:
		return false

func set_role(new_role):
	role = new_role
	if is_runner():
		meter_bar.visible = true
	else:
		meter_bar.visible = false
	_refresh_labels()

func set_controls_enabled(enabled):
	controls_enabled = enabled
	if enabled == false:
		velocity.x = 0.0

func can_collect_gems():
	if role == Role.RUNNER and controls_enabled == true and is_caught == false:
		return true
	return false

func reset_for_round(new_role, spawn_position):
	global_position = spawn_position
	velocity = Vector2.ZERO
	is_caught = false
	controls_enabled = false
	_detach_ceiling()
	visible = true
	collision_shape.set_deferred("disabled", false)

	ult_active = false
	meter = 0.0

	set_role(new_role)
	meter_bar.value = meter
	update_bar_color()

func _refresh_labels():
	hud.show_tag(tag_label, not is_runner())
	hud.show_ult(ult_label, is_runner(), ult_active, meter, MAX_METER, prefix)

func clear_abilities():
	tagger_abilities.clear()

func get_speed_multiplier():
	var multiplier = 1.0

	if is_ceiling_stuck == true:
		multiplier = multiplier * CEILING_SPEED_MULTIPLIER

	# tagger upgrades
	if role == Role.TAGGER:
		var swift_level = get_ability_level("swift")
		multiplier = multiplier + (0.10 * swift_level)

		if other_player != null:
			if other_player.is_runner():
				var distance = global_position.distance_to(other_player.global_position)
				if distance <= CLOSING_IN_RANGE:
					var closing_level = get_ability_level("closing_in")
					multiplier = multiplier + (0.12 * closing_level)

	# runner ult speed
	if ult_active == true:
		multiplier = multiplier * ULT_SPEED_MULTIPLIER

	return multiplier

func get_tag_range():
	var reach_level = get_ability_level("reach")
	return BASE_TAG_RANGE + (12.0 * reach_level)

func get_ability_level(id):
	if tagger_abilities.has(id):
		return int(tagger_abilities[id])
	return 0

func grant_ability(id):
	var current = get_ability_level(id)
	tagger_abilities[id] = current + 1

func add_meter(amount):
	meter = meter + amount
	meter_bar.value = meter
	update_bar_color()
	_refresh_labels()

func update_bar_color():
	var ratio = meter / MAX_METER
	meter_bar.tint_progress = Color.RED.lerp(Color.GREEN, ratio)

func _try_activate_ult():
	# only runner can use ult
	if role != Role.RUNNER:
		return
	if ult_active == true:
		return
	if meter < MAX_METER:
		return

	ult_active = true
	meter = 0.0
	meter_bar.value = 0.0
	update_bar_color()
	_refresh_labels()

	# wait 3 seconds then turn ult off
	await get_tree().create_timer(ULT_DURATION).timeout
	ult_active = false
	_refresh_labels()

func play_caught_effect():
	is_caught = true
	controls_enabled = false
	velocity = Vector2.ZERO
	_detach_ceiling()

	ult_active = false

	# make some particles when tagged
	var particles = CPUParticles2D.new()
	particles.one_shot = true
	particles.emitting = true
	particles.explosiveness = 1.0
	particles.amount = 30
	particles.lifetime = 0.5
	particles.spread = 180.0
	particles.initial_velocity_min = 80.0
	particles.initial_velocity_max = 200.0
	particles.scale_amount_min = 4.0
	particles.scale_amount_max = 8.0
	particles.color = Color.ORANGE_RED
	get_parent().add_child(particles)
	particles.global_position = global_position
	particles.finished.connect(particles.queue_free)

	visible = false
	collision_shape.set_deferred("disabled", true)
