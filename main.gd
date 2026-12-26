extends Node3D

const PLAYER_SCRIPT = preload("res://Scripts/player.gd")
const MONSTER_SCRIPT = preload("res://Scripts/monster.gd")

var player: CharacterBody3D
var monster: CharacterBody3D
var hud: CanvasLayer
var objective_label: Label
var status_label: Label
var message_label: Label
var battery_label: Label
var inventory := {"key": false, "wheel": false, "battery": false, "fuel": false, "journal": false}
var game_over := false
var story_started := false
var mobile_finger := -1
var look_finger := -1
var move_origin := Vector2.ZERO
var move_current := Vector2.ZERO
var input_locked := false
var hunt_timer: float = 0.0
var message_timer: float = 0.0
var ending_layer: Control

func _ready() -> void:
    randomize()
    _build_environment()
    _build_world()
    _build_player()
    _build_monster()
    _build_hud()
    _set_message("Three friends. One forest. No way back.")
    objective_label.text = "OBJECTIVE: Search the campsite"
    _set_process(true)

func _process(delta: float) -> void:
    if game_over:
        return
    if message_timer > 0.0:
        message_timer -= delta
        if message_timer <= 0.0:
            message_label.text = ""
    if player:
        battery_label.text = "FLASHLIGHT  %d%%" % int(player.battery)
        if mobile_finger != -1:
            var v := (move_current - move_origin) / 62.0
            # Screen Y grows downward; invert it so dragging upward moves forward.
            player.mobile_move = Vector2(clampf(v.x, -1.0, 1.0), clampf(v.y, -1.0, 1.0) * -1.0)
        var d := player.global_position.distance_to(monster.global_position) if monster else 999.0
        if monster and monster.active and d < 19.0:
            status_label.text = "!! THE WATCHER IS NEAR !!"
        elif story_started:
            status_label.text = "KEEP MOVING. DO NOT LOOK BACK."
        else:
            status_label.text = "NIGHT 01  |  BLACKPINE FOREST"
    if not story_started:
        hunt_timer += delta
        if hunt_timer >= 45.0:
            _start_hunt()

func _build_environment() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.006, 0.009, 0.022)
    sky_mat.sky_horizon_color = Color(0.035, 0.045, 0.06)
    sky_mat.ground_bottom_color = Color(0.004, 0.006, 0.008)
    sky_mat.ground_horizon_color = Color(0.018, 0.025, 0.03)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.20, 0.23, 0.29)
    env.ambient_light_energy = 0.38
    env.fog_enabled = true
    env.fog_light_color = Color(0.12, 0.15, 0.18)
    env.fog_density = 0.022
    world.environment = env
    add_child(world)
    var moon := DirectionalLight3D.new()
    moon.rotation_degrees = Vector3(-48, -28, 0)
    moon.light_color = Color(0.48, 0.55, 0.72)
    moon.light_energy = 0.38
    moon.shadow_enabled = true
    add_child(moon)

func _build_world() -> void:
    _make_box("Forest floor", Vector3(0, -0.55, 0), Vector3(110, 1, 110), Color(0.045, 0.06, 0.045), true)
    # Keep the first Android build lightweight; foliage can be instanced in a later optimization pass.
    for i in range(90):
        var x := randf_range(-49.0, 49.0)
        var z := randf_range(-49.0, 49.0)
        if Vector2(x, z).length() > 10.0:
            _make_tree(Vector3(x, 0, z))
    _make_camp()
    _make_friends_evidence()
    _make_abandoned_car()
    _make_cabin()
    _add_pickup("key", "OLD CAR KEY", Vector3(18, 0.65, -9))
    _add_pickup("wheel", "SPARE WHEEL", Vector3(-17, 0.65, 16))
    _add_pickup("battery", "CAR BATTERY", Vector3(31, 0.65, -17))
    _add_pickup("fuel", "FUEL CAN", Vector3(-29, 0.65, -21))
    _add_pickup("journal", "RANGER JOURNAL", Vector3(23.0, 0.65, -9.0))

func _make_box(label: String, pos: Vector3, size: Vector3, color: Color, solid: bool, parent: Node = null) -> Node3D:
    var holder: Node3D
    if solid:
        holder = StaticBody3D.new()
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        collision.shape = shape
        holder.add_child(collision)
    else:
        holder = Node3D.new()
    holder.name = label
    holder.position = pos
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.92
    mesh.material_override = material
    holder.add_child(mesh)
    if parent:
        parent.add_child(holder)
    else:
        add_child(holder)
    return holder

func _make_tree(pos: Vector3) -> void:
    var trunk := _make_box("Pine trunk", pos + Vector3(0, 2.1, 0), Vector3(0.48, 4.2, 0.48), Color(0.105, 0.065, 0.04), true)
    var crown := MeshInstance3D.new()
    var cone := CylinderMesh.new()
    cone.top_radius = 0.05
    cone.bottom_radius = randf_range(1.1, 1.7)
    cone.height = randf_range(3.5, 5.0)
    crown.mesh = cone
    crown.position.y = 4.5
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.018, randf_range(0.055, 0.09), 0.04)
    material.roughness = 1.0
    crown.material_override = material
    trunk.add_child(crown)

func _make_camp() -> void:
    _make_box("Green tent", Vector3(-3, 0.8, -2), Vector3(2.8, 1.6, 2.7), Color(0.12, 0.17, 0.13), false)
    _make_box("Red tent", Vector3(3, 0.8, -2), Vector3(2.8, 1.6, 2.7), Color(0.16, 0.075, 0.065), false)
    _make_box("Camp table", Vector3(0, 0.65, 2), Vector3(2.4, 0.18, 1.1), Color(0.16, 0.095, 0.055), true)
    var fire := OmniLight3D.new()
    fire.position = Vector3(0, 0.9, 0)
    fire.light_color = Color(1.0, 0.22, 0.055)
    fire.light_energy = 2.0
    fire.omni_range = 10.0
    add_child(fire)
    _make_box("Campfire embers", Vector3(0, 0.16, 0), Vector3(0.8, 0.28, 0.8), Color(0.55, 0.09, 0.015), false)
    for i in range(7):
        var log := _make_box("Firewood", Vector3(randf_range(-0.6, 0.6), 0.12, randf_range(-0.6, 0.6)), Vector3(0.85, 0.12, 0.14), Color(0.12, 0.065, 0.035), false)
        log.rotation.y = randf_range(0.0, 3.14)

func _make_friends_evidence() -> void:
    _make_box("Dropped backpack", Vector3(-10, 0.35, -13), Vector3(0.8, 0.7, 0.45), Color(0.12, 0.08, 0.06), false)
    _make_box("Dropped flashlight", Vector3(11, 0.2, -17), Vector3(0.55, 0.12, 0.12), Color(0.28, 0.25, 0.18), false)
    _make_box("Friend one evidence", Vector3(-12, 0.12, -15), Vector3(1.0, 0.18, 0.6), Color(0.18, 0.025, 0.02), false)
    _make_box("Friend two evidence", Vector3(13, 0.12, -19), Vector3(1.0, 0.18, 0.6), Color(0.18, 0.025, 0.02), false)

func _make_abandoned_car() -> void:
    var car := Node3D.new()
    car.name = "Abandoned escape car"
    car.position = Vector3(25, 0, 20)
    add_child(car)
    _make_box("Car chassis", Vector3(0, 0.85, 0), Vector3(4.8, 1.15, 2.2), Color(0.075, 0.09, 0.10), true, car)
    _make_box("Car roof", Vector3(-0.1, 1.75, 0), Vector3(2.5, 0.85, 2.0), Color(0.055, 0.07, 0.08), false, car)
    for x in [-1.55, 1.55]:
        for z in [-1.18, 1.18]:
            var wheel := _make_box("Missing wheel hub", Vector3(x, 0.42, z), Vector3(0.28, 0.7, 0.7), Color(0.018, 0.018, 0.02), false, car)
            wheel.rotation.z = PI / 2.0
    _make_box("Broken windshield", Vector3(0.95, 1.55, 0), Vector3(0.08, 0.65, 1.75), Color(0.035, 0.07, 0.08), false, car)
    _make_box("Rear window", Vector3(-1.1, 1.55, 0), Vector3(0.08, 0.6, 1.65), Color(0.025, 0.045, 0.05), false, car)

func _make_cabin() -> void:
    _make_box("Ranger cabin", Vector3(18, 1.5, -13), Vector3(7, 3, 6), Color(0.10, 0.075, 0.05), true)
    _make_box("Cabin door", Vector3(18, 1.0, -9.92), Vector3(1.3, 2.0, 0.12), Color(0.035, 0.025, 0.02), false)

func _add_pickup(item: String, label_text: String, pos: Vector3) -> void:
    var area := Area3D.new()
    area.name = item
    area.position = pos
    area.add_to_group("interactables")
    area.set_meta("item", item)
    area.set_meta("label", label_text)
    var collision := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 1.35
    collision.shape = sphere
    area.add_child(collision)
    var mesh := MeshInstance3D.new()
    var orb := SphereMesh.new()
    orb.radius = 0.22
    orb.height = 0.44
    mesh.mesh = orb
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.95, 0.55, 0.12)
    mat.emission_enabled = true
    mat.emission = Color(0.35, 0.12, 0.015)
    mesh.material_override = mat
    area.add_child(mesh)
    add_child(area)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.set_script(PLAYER_SCRIPT)
    player.position = Vector3(0, 1.0, 8)
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.36
    capsule.height = 1.8
    collision.shape = capsule
    player.add_child(collision)
    var head := Node3D.new()
    head.name = "Head"
    head.position.y = 0.62
    player.add_child(head)
    var camera := Camera3D.new()
    camera.name = "Camera3D"
    camera.current = true
    camera.fov = 78.0
    head.add_child(camera)
    var light := SpotLight3D.new()
    light.name = "Flashlight"
    light.position = Vector3(0, -0.05, -0.2)
    light.light_color = Color(0.82, 0.88, 1.0)
    light.light_energy = 3.4
    light.spot_range = 25.0
    light.spot_angle = 34.0
    # Realtime spotlight shadows are expensive on many Android GPUs.
    light.shadow_enabled = false
    camera.add_child(light)
    add_child(player)

func _build_monster() -> void:
    monster = CharacterBody3D.new()
    monster.name = "TheWatcher"
    monster.set_script(MONSTER_SCRIPT)
    monster.position = Vector3(8, 1.7, -27)
    monster.target = player
    monster.game_root = self
    var collision := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.43
    capsule.height = 3.5
    collision.shape = capsule
    monster.add_child(collision)
    var body := MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.42
    mesh.height = 3.55
    body.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.008, 0.006, 0.012)
    mat.roughness = 1.0
    body.material_override = mat
    monster.add_child(body)
    for side in [-1, 1]:
        var eye := OmniLight3D.new()
        eye.position = Vector3(float(side) * 0.16, 1.05, -0.36)
        eye.light_color = Color(1.0, 0.008, 0.015)
        eye.light_energy = 1.8
        eye.omni_range = 2.2
        monster.add_child(eye)
    add_child(monster)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := ColorRect.new()
    panel.color = Color(0, 0, 0, 0.56)
    panel.position = Vector2(14, 14)
    panel.size = Vector2(470, 116)
    hud.add_child(panel)
    status_label = _make_label(panel, "NIGHT 01 | BLACKPINE FOREST", Vector2(14, 10), 18)
    objective_label = _make_label(panel, "OBJECTIVE: Search the campsite", Vector2(14, 43), 16)
    battery_label = _make_label(panel, "FLASHLIGHT 100%", Vector2(14, 77), 15)
    message_label = _make_label(hud, "", Vector2(0, 0), 21)
    message_label.anchor_left = 0.18
    message_label.anchor_right = 0.82
    message_label.anchor_top = 0.78
    message_label.anchor_bottom = 0.91
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _add_button("INTERACT", Vector2(0.82, 0.78), Vector2(0.98, 0.90), try_interact)
    _add_button("LIGHT", Vector2(0.82, 0.62), Vector2(0.98, 0.73), player.toggle_flashlight)
    _add_button("RUN", Vector2(0.68, 0.82), Vector2(0.80, 0.93), _run_pressed, _run_released)
    var tip := _make_label(hud, "WASD / LEFT STICK: MOVE     RIGHT SIDE: LOOK     E: INTERACT", Vector2.ZERO, 13)
    tip.anchor_left = 0.12
    tip.anchor_right = 0.88
    tip.anchor_top = 0.95
    tip.anchor_bottom = 0.995
    tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _make_label(parent: Control, text_value: String, pos: Vector2, font_size: int) -> Label:
    var label := Label.new()
    label.text = text_value
    label.position = pos
    label.add_theme_font_size_override("font_size", font_size)
    parent.add_child(label)
    return label

func _add_button(text_value: String, top_left: Vector2, bottom_right: Vector2, action: Callable, release_action: Callable = Callable()) -> void:
    var button := Button.new()
    button.text = text_value
    button.anchor_left = top_left.x
    button.anchor_top = top_left.y
    button.anchor_right = bottom_right.x
    button.anchor_bottom = bottom_right.y
    button.add_theme_font_size_override("font_size", 16)
    if release_action.is_valid():
        button.button_down.connect(action)
        button.button_up.connect(release_action)
    else:
        button.pressed.connect(action)
    hud.add_child(button)

func _run_pressed() -> void:
    Input.action_press("run")

func _run_released() -> void:
    Input.action_release("run")

func _input(event: InputEvent) -> void:
    if game_over:
        return
    var screen_width := get_viewport().get_visible_rect().size.x
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < screen_width * 0.52 and mobile_finger == -1:
                mobile_finger = event.index
                move_origin = event.position
                move_current = event.position
            elif look_finger == -1:
                look_finger = event.index
        else:
            if event.index == mobile_finger:
                mobile_finger = -1
                if player:
                    player.mobile_move = Vector2.ZERO
            if event.index == look_finger:
                look_finger = -1
    elif event is InputEventScreenDrag:
        if event.index == mobile_finger:
            move_current = event.position
        elif event.index == look_finger and player:
            player._apply_look(event.relative * player.touch_sensitivity)
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
    if game_over or get_tree().paused:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_E:
            try_interact()
            get_viewport().set_input_as_handled()
        elif event.keycode == KEY_F and player:
            player.toggle_flashlight()
            get_viewport().set_input_as_handled()

func try_interact() -> void:
    if game_over or player == null:
        return
    var camera: Camera3D = player.get_node("Head/Camera3D")
    var from := camera.global_position
    var to := from + (-camera.global_transform.basis.z * 3.8)
    var query := PhysicsRayQueryParameters3D.create(from, to)
    query.exclude = [player.get_rid(), monster.get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    var candidate: Node = hit.get("collider") if not hit.is_empty() else null
    # A tree, wall or other solid object may be hit before the pickup. Always
    # check nearby interactables as a fallback instead of requiring an empty ray.
    if candidate == null or not candidate.is_in_group("interactables"):
        var nearest := 999.0
        var nearby_candidate: Node = null
        for node in get_tree().get_nodes_in_group("interactables"):
            var distance: float = player.global_position.distance_to(node.global_position)
            if distance < 2.8 and distance < nearest:
                nearest = distance
                nearby_candidate = node
        if nearby_candidate != null:
            candidate = nearby_candidate
    if candidate and candidate.is_in_group("interactables"):
        var item: String = str(candidate.get_meta("item"))
        if not inventory[item]:
            inventory[item] = true
            _set_message("FOUND: " + str(candidate.get_meta("label")))
            candidate.queue_free()
            _update_objective()
        return
    if player.global_position.distance_to(Vector3(25, 0, 20)) < 6.0:
        _try_escape()
    elif player.global_position.distance_to(Vector3(18, 0, -13)) < 5.0:
        if not inventory["journal"]:
            _set_message("The ranger cabin is locked. Search outside for the journal.")
        else:
            _set_message("The journal says: 'It copies the voices of the lost.'")
    else:
        _set_message("Nothing useful here. Keep searching.")

func _update_objective() -> void:
    var count := int(inventory["key"]) + int(inventory["wheel"]) + int(inventory["battery"]) + int(inventory["fuel"])
    if count < 4:
        objective_label.text = "CAR PARTS: %d/4  |  Find key, wheel, battery, fuel" % count
    else:
        objective_label.text = "RETURN TO THE ABANDONED CAR"
        _set_message("You have all the parts. Get to the car!")

func _start_hunt() -> void:
    story_started = true
    monster.become_aggressive()
    objective_label.text = "ESCAPE: Find key, wheel, battery and fuel (0/4)"
    _set_message("A scream cuts through the trees. Your friends are gone. RUN.")

func _set_message(value: String) -> void:
    message_label.text = value
    message_timer = 5.5

func player_caught() -> void:
    if game_over:
        return
    game_over = true
    player.can_move = false
    _show_ending("CAUGHT", "The Watcher found you. The forest keeps another secret.")

func _try_escape() -> void:
    var parts_ready := inventory["key"] and inventory["wheel"] and inventory["battery"] and inventory["fuel"]
    if not parts_ready:
        _set_message("The car needs a KEY, WHEEL, BATTERY and FUEL.")
        return
    game_over = true
    player.can_move = false
    if inventory["journal"]:
        _show_ending("THE TRUTH", "The journal revealed the forest's secret. You escaped with the truth.")
    else:
        _show_ending("ESCAPED...?", "You escaped. Then two red eyes opened in the rear-view mirror.")

func _show_ending(title: String, description: String) -> void:
    var shade := ColorRect.new()
    shade.color = Color(0, 0, 0, 0.92)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.add_child(shade)
    var label := Label.new()
    label.text = title + "\n\n" + description + "\n\nTHE LAST CAMPSITE"
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", 30)
    shade.add_child(label)
    var restart := Button.new()
    restart.text = "PLAY AGAIN"
    restart.anchor_left = 0.40
    restart.anchor_right = 0.60
    restart.anchor_top = 0.72
    restart.anchor_bottom = 0.81
    restart.pressed.connect(func(): get_tree().reload_current_scene())
    shade.add_child(restart)
