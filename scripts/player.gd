extends CharacterBody2D

signal player_exploded

const SPEED = 300.0
const JUMP_VELOCITY = -400.0

var prefix: String = "p1_"
var meter: float = 0.0
var is_exploded: bool = false

@onready var meter_bar: TextureProgressBar = $MeterBar
@onready var MAX_METER: float = meter_bar.max_value 

func _ready() -> void:
	if name == "Player2":
		prefix = "p2_"
		
	meter_bar.max_value = MAX_METER
	meter_bar.value = meter
	update_bar_color()

func _physics_process(delta: float) -> void:
	if is_exploded:
		return

	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed(prefix + "jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var direction := Input.get_axis(prefix + "left", prefix + "right")
	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()

	# Check if we touched the other player
	for i in get_slide_collision_count():
		var collider := get_slide_collision(i).get_collider()
		if collider and (collider.name == "Player1" or collider.name == "Player2"):
			explode()
			collider.explode()
			break

func explode() -> void:
	if is_exploded:
		return
	is_exploded = true

	var particles := CPUParticles2D.new()
	particles.global_position = global_position
	particles.emitting = true
	particles.one_shot = true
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
	particles.finished.connect(particles.queue_free)

	visible = false
	$CollisionShape2D.set_deferred("disabled", true)
	player_exploded.emit()

func add_meter(amount: float) -> void:
	meter = clampf(meter + amount, 0.0, MAX_METER)
	
	var tween := create_tween()
	tween.tween_property(meter_bar, "value", meter, 0.2).set_trans(Tween.TRANS_SINE)
	
	update_bar_color()

func update_bar_color() -> void:
	var ratio := meter / MAX_METER
	meter_bar.tint_progress = Color.RED.lerp(Color.GREEN, ratio)
