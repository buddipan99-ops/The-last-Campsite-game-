extends CharacterBody3D
class_name ForestWatcher

@export var patrol_speed: float = 1.65
@export var hunt_speed: float = 3.8
var target: Node3D
var game_root: Node
var active: bool = false
var attack_distance: float = 1.55
var patrol_points: Array[Vector3] = []
var patrol_index: int = 0
var state_timer: float = 0.0

func _ready() -> void:
    patrol_points = [Vector3(13, 0, -22), Vector3(-20, 0, -28), Vector3(28, 0, 24), Vector3(-30, 0, 18)]
    add_to_group("monster")

func become_aggressive() -> void:
    active = true

func _physics_process(delta: float) -> void:
    if target == null or game_root == null or game_root.game_over:
        return
    var destination: Vector3
    var speed := patrol_speed
    var distance := global_position.distance_to(target.global_position)
    if active and distance < 34.0:
        destination = target.global_position
        speed = hunt_speed
    else:
        destination = patrol_points[patrol_index]
        if global_position.distance_to(destination) < 2.0:
            patrol_index = (patrol_index + 1) % patrol_points.size()
    var flat := destination - global_position
    flat.y = 0.0
    if flat.length() > 0.1:
        var direction := flat.normalized()
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
        look_at(Vector3(destination.x, global_position.y, destination.z), Vector3.UP)
    else:
        velocity.x = move_toward(velocity.x, 0.0, speed)
        velocity.z = move_toward(velocity.z, 0.0, speed)
    if not is_on_floor():
        velocity.y -= 18.0 * delta
    else:
        velocity.y = -0.2
    move_and_slide()
    if active and distance <= attack_distance:
        game_root.player_caught()
