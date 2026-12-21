class_name TagPlayer
extends CharacterBody2D

enum Role { RUNNER, TAGGER }

const SPEED := 300.0
const CEILING_SPEED_MULTIPLIER := 0.45
const CEILING_STICK_FORCE := -60.0
const CEILING_SNAP_FORCE := -350.0
const CEILING_GRACE_TIME := 0.15
const CLING_WINDOW_TIME := 0.15
const JUMP_VELOCITY := -400.0
const BASE_TAG_RANGE := 26.0
const ULT_SPEED_MULTIPLIER := 1.6
const ULT_DURATION := 3.0
const MAX_METER := 100.0
const CLOSING_IN_RANGE := 220.0

var prefix: String = "p1_"
var role: Role = Role.RUNNER
var meter: float = 0.0
var controls_enabled: bool = false
var facing: float = 1.0
var is_caught: bool = false
var ult_active: bool = false
var is_ceiling_stuck: bool = false
var other_player = null
var tagger_abilities: Dictionary = {}
var hud: GameHUD

var _ceiling_grace: float = 0.0
var _cling_timer: float = 0.0
var _snap_frames: int = 0

@onready var sprite: Sprite2D = $Sprite2D
@onready var meter_bar: TextureProgressBar = $MeterBar
@onready var tag_label: Label = $TagLabel
@onready var ult_label: Label = $UltLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	if name == "Player2":
		prefix = "p2_"
		facing = -1.0

	meter_bar.max_value = MAX_METER
	meter_bar.value = meter
	meter_bar.visible = is_runner()
	update_bar_color()
	_refresh_labels()

func _physics_process(delta: float) -> void:
	if is_caught:
		return

	if is_on_ceiling():
		_ceiling_grace = CEILING_GRACE_TIME
	else:
		_ceiling_grace -= delta

	_cling_timer -= delta

	if controls_enabled:
		if Input.is_action_just_pressed(prefix + "cling"):
			if is_ceiling_stuck:
				_detach_ceiling()
			else:
				_cling_timer = CLING_WINDOW_TIME

		if _cling_timer > 0.0 and _ceiling_grace > 0.0:
			is_ceiling_stuck = true
			sprite.flip_v = true
			_cling_timer = 0.0
			_ceiling_grace = 0.0
			_snap_frames = 3

		if Input.is_action_just_pressed(prefix + "jump"):
			if is_ceiling_stuck:
				_detach_ceiling()
			elif is_on_floor():
				velocity.y = JUMP_VELOCITY

		if Input.is_action_just_pressed(prefix + "ult"):
			_try_activate_ult()

	if is_ceiling_stuck:
		if _snap_frames > 0:
			velocity.y = CEILING_SNAP_FORCE
		else:
			velocity.y = CEILING_STICK_FORCE
	elif not is_on_floor():
		velocity += get_gravity() * delta

	if controls_enabled:
		var direction := Input.get_axis(prefix + "left", prefix + "right")
		var speed := SPEED * get_speed_multiplier()
		if direction != 0.0:
			facing = direction
			velocity.x = direction * speed
		else:
			velocity.x = move_toward(velocity.x, 0.0, speed)
	else:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * delta)

	move_and_slide()

	if _snap_frames > 0:
		_snap_frames -= 1
	elif is_ceiling_stuck and not is_on_ceiling():
		_detach_ceiling()

func _detach_ceiling() -> void:
	is_ceiling_stuck = false
	sprite.flip_v = false
	velocity.y = 0.0
	_ceiling_grace = 0.0
	_cling_timer = 0.0
	_snap_frames = 0

func is_runner() -> bool:
	return role == Role.RUNNER

func set_role(new_role: Role) -> void:
	role = new_role
	meter_bar.visible = is_runner()
	_refresh_labels()

func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if not enabled:
		velocity.x = 0.0

func can_collect_gems() -> bool:
	return role == Role.RUNNER and controls_enabled and not is_caught

func reset_for_round(new_role: Role, spawn_position: Vector2) -> void:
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

func _refresh_labels() -> void:
	hud.show_tag(tag_label, not is_runner())
	hud.show_ult(ult_label, is_runner(), ult_active, meter, MAX_METER, prefix)

func clear_abilities() -> void:
	tagger_abilities.clear()

func get_speed_multiplier() -> float:
	var multiplier := 1.0

	if is_ceiling_stuck:
		multiplier *= CEILING_SPEED_MULTIPLIER

	if role == Role.TAGGER:
		multiplier += 0.10 * get_ability_level("swift")
		if other_player.is_runner():
			if global_position.distance_to(other_player.global_position) <= CLOSING_IN_RANGE:
				multiplier += 0.12 * get_ability_level("closing_in")

	if ult_active:
		multiplier *= ULT_SPEED_MULTIPLIER

	return multiplier

func get_tag_range() -> float:
	return BASE_TAG_RANGE + 12.0 * get_ability_level("reach")

func get_ability_level(id: String) -> int:
	return int(tagger_abilities.get(id, 0))

func grant_ability(id: String) -> void:
	tagger_abilities[id] = get_ability_level(id) + 1

func add_meter(amount: float) -> void:
	meter += amount
	meter_bar.value = meter
	update_bar_color()
	_refresh_labels()

func update_bar_color() -> void:
	var ratio := meter / MAX_METER
	meter_bar.tint_progress = Color.RED.lerp(Color.GREEN, ratio)

func _try_activate_ult() -> void:
	if role != Role.RUNNER or ult_active or meter < MAX_METER:
		return

	ult_active = true
	meter = 0.0
	meter_bar.value = 0.0
	update_bar_color()
	_refresh_labels()

	await get_tree().create_timer(ULT_DURATION).timeout
	ult_active = false
	_refresh_labels()

func play_caught_effect() -> void:
	is_caught = true
	controls_enabled = false
	velocity = Vector2.ZERO
	_detach_ceiling()

	ult_active = false

	var particles := CPUParticles2D.new()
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
