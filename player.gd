extends CharacterBody3D
class_name HorrorPlayer

@export var walk_speed: float = 4.2
@export var run_speed: float = 6.8
@export var mouse_sensitivity: float = 0.0022
@export var touch_sensitivity: float = 0.003
var mobile_move: Vector2 = Vector2.ZERO
var battery: float = 100.0
var flashlight_on: bool = true
var can_move: bool = true
var head: Node3D
var camera: Camera3D
var flashlight: SpotLight3D
var pitch: float = 0.0

func _ready() -> void:
    head = get_node("Head")
    camera = get_node("Head/Camera3D")
    flashlight = get_node("Head/Camera3D/Flashlight")
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if not can_move:
        return
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _apply_look(event.relative * mouse_sensitivity)
    elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _apply_look(delta: Vector2) -> void:
    rotate_y(-delta.x)
    pitch = clampf(pitch - delta.y, deg_to_rad(-78), deg_to_rad(78))
    head.rotation.x = pitch

func toggle_flashlight() -> void:
    if battery <= 0.0:
        flashlight_on = false
    else:
        flashlight_on = not flashlight_on
    flashlight.visible = flashlight_on

func _physics_process(delta: float) -> void:
    if not can_move:
        velocity = Vector3.ZERO
        return
    var keyboard := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var input_dir := keyboard
    if mobile_move.length() > 0.08:
        input_dir = mobile_move
    var local_dir := Vector3(input_dir.x, 0.0, input_dir.y)
    var direction := (transform.basis * local_dir).normalized()
    var sprinting := Input.is_action_pressed("run")
    var speed := run_speed if sprinting else walk_speed
    if direction.length() > 0.05:
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
    else:
        velocity.x = move_toward(velocity.x, 0.0, walk_speed * 5.0)
        velocity.z = move_toward(velocity.z, 0.0, walk_speed * 5.0)
    if not is_on_floor():
        velocity.y -= 18.0 * delta
    else:
        velocity.y = -0.2
    move_and_slide()
    if flashlight_on:
        battery = maxf(0.0, battery - delta * 0.42)
        if battery <= 0.0:
            flashlight_on = false
            flashlight.visible = false
