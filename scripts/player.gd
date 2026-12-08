extends CharacterBody2D

const SPEED = 300.0
const JUMP_VELOCITY = -400.0
const MAX_METER = 100.0
#use export some where else
@export var meter_bar: TextureProgressBar

var prefix: String = "p1_"
var meter: float = 0.0

func _ready() -> void:
	if name == "Player2":
		prefix = "p2_"
		
	if meter_bar:
		meter_bar.max_value = MAX_METER
		meter_bar.value = meter

func _physics_process(delta: float) -> void:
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

func add_meter(amount: float) -> void:
	meter = clampf(meter + amount, 0.0, MAX_METER)
	if meter_bar:
		meter_bar.value = meter
