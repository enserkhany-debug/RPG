extends CharacterBody3D

const SPEED = 5.0
const JUMP = 4.5
const SENS = 0.003

@onready var arm: SpringArm3D = $SpringArm3D

func _ready():
	arm.add_excluded_object(get_rid())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		arm.rotation.y -= event.relative.x * SENS
		arm.rotation.x = clamp(arm.rotation.x - event.relative.y * SENS, -1.2, 0.4)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(delta):
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_physical_key_pressed(KEY_SPACE):
		velocity.y = JUMP

	var input := Vector2(
		int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))
	).normalized()
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, arm.rotation.y)

	velocity.x = dir.x * SPEED
	velocity.z = dir.z * SPEED
	move_and_slide()
