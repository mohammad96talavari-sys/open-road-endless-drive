extends Node3D

const SEGMENT_LENGTH := 90.0
const SEGMENT_COUNT := 8
const ROAD_WIDTH := 14.0
const LANES := 2

var car: CharacterBody3D
var car_visual: Node3D
var camera_third: Camera3D
var camera_cockpit: Camera3D
var active_camera: Camera3D
var road_segments: Array[Node3D] = []
var distance_m := 0.0
var best_distance := 0.0
var speed := 0.0
var throttle := 0.0
var brake := 0.0
var steer := 0.0
var selected_car := 0
var car_names := ["Mercedes C200-inspired", "Land Cruiser-inspired", "Panamera-inspired"]
var car_colors := [Color(0.12,0.16,0.22), Color(0.18,0.24,0.12), Color(0.55,0.08,0.06)]
var hud: Label
var speed_label: Label
var distance_label: Label
var touch_left := false
var touch_right := false
var touch_gas := false
var touch_brake := false

func _ready():
    _build_world()
    _build_car()
    _build_cameras()
    _build_hud()
    _reset_road()

func _build_world():
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    e.sky.sky_material = ProceduralSkyMaterial.new()
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.72,0.78,0.86)
    e.ambient_light_energy = 0.65
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = e
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-38, -25, 0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)
    var world_floor := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(1200,1200)
    world_floor.mesh = plane
    world_floor.position.y = -0.15
    var grass := StandardMaterial3D.new()
    grass.albedo_color = Color(0.25,0.39,0.19)
    grass.roughness = 1.0
    world_floor.material_override = grass
    add_child(world_floor)
    for i in range(90):
        var tree := _make_tree()
        tree.position = Vector3(randf_range(-100,100),0,randf_range(-380,80))
        if abs(tree.position.x) < 12:
            tree.position.x += sign(tree.position.x) * 18 + 18
        add_child(tree)

func _make_tree() -> Node3D:
    var root := Node3D.new()
    var trunk := MeshInstance3D.new()
    var tm := CylinderMesh.new()
    tm.top_radius = 0.18
    tm.bottom_radius = 0.28
    tm.height = 2.4
    trunk.mesh = tm
    trunk.position.y = 1.2
    var bark := StandardMaterial3D.new()
    bark.albedo_color = Color(0.25,0.16,0.09)
    trunk.material_override = bark
    root.add_child(trunk)
    var crown := MeshInstance3D.new()
    var cm := SphereMesh.new()
    cm.radius = 1.5
    cm.height = 3.2
    crown.mesh = cm
    crown.position.y = 3.2
    var leaves := StandardMaterial3D.new()
    leaves.albedo_color = Color(0.12,0.28,0.10)
    crown.material_override = leaves
    root.add_child(crown)
    return root

func _build_car():
    car = CharacterBody3D.new()
    car.position = Vector3(0,0.65,0)
    add_child(car)
    car_visual = Node3D.new()
    car.add_child(car_visual)
    _create_car_body()
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.9,1.1,4.2)
    collision.shape = shape
    collision.position.y = 0.2
    car.add_child(collision)

func _create_car_body():
    for child in car_visual.get_children():
        child.queue_free()
    var body := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(1.9,0.65,4.2)
    body.mesh = bm
    body.position.y = 0.0
    var paint := StandardMaterial3D.new()
    paint.albedo_color = car_colors[selected_car]
    paint.metallic = 0.55
    paint.roughness = 0.28
    body.material_override = paint
    car_visual.add_child(body)
    var cabin := MeshInstance3D.new()
    var cab := BoxMesh.new()
    cab.size = Vector3(1.55,0.68,2.0)
    cabin.mesh = cab
    cabin.position = Vector3(0,0.58,-0.25)
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.08,0.14,0.18)
    glass.metallic = 0.25
    glass.roughness = 0.15
    cabin.material_override = glass
    car_visual.add_child(cabin)
    for x in [-0.98,0.98]:
        for z in [-1.35,1.35]:
            var wheel := MeshInstance3D.new()
            var wm := CylinderMesh.new()
            wm.top_radius = 0.39
            wm.bottom_radius = 0.39
            wm.height = 0.24
            wheel.mesh = wm
            wheel.rotation_degrees.z = 90
            wheel.position = Vector3(x,-0.25,z)
            var rubber := StandardMaterial3D.new()
            rubber.albedo_color = Color(0.025,0.025,0.03)
            wheel.material_override = rubber
            car_visual.add_child(wheel)

func _build_cameras():
    camera_third = Camera3D.new()
    camera_third.position = Vector3(0,4.2,8.5)
    camera_third.rotation_degrees = Vector3(-13,0,0)
    car.add_child(camera_third)
    camera_cockpit = Camera3D.new()
    camera_cockpit.position = Vector3(0,1.15,-0.25)
    camera_cockpit.rotation_degrees = Vector3(-3,0,0)
    car.add_child(camera_cockpit)
    active_camera = camera_third
    active_camera.current = true

func _build_hud():
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(18,18)
    panel.custom_minimum_size = Vector2(260,100)
    layer.add_child(panel)
    var v := VBoxContainer.new()
    panel.add_child(v)
    hud = Label.new()
    hud.text = "OPEN ROAD  •  ENDLESS DRIVE"
    v.add_child(hud)
    speed_label = Label.new()
    speed_label.add_theme_font_size_override("font_size",24)
    v.add_child(speed_label)
    distance_label = Label.new()
    v.add_child(distance_label)
    var cam := Button.new()
    cam.text = "CAMERA: CHANGE"
    cam.pressed.connect(_toggle_camera)
    v.add_child(cam)
    var car_btn := Button.new()
    car_btn.text = "CHANGE CAR"
    car_btn.pressed.connect(_next_car)
    v.add_child(car_btn)
    var controls := HBoxContainer.new()
    controls.anchor_left = 0.0
    controls.anchor_top = 1.0
    controls.anchor_right = 1.0
    controls.anchor_bottom = 1.0
    controls.offset_top = -100
    controls.offset_bottom = -18
    controls.offset_left = 18
    controls.offset_right = -18
    layer.add_child(controls)
    _add_hold_button(controls,"◀ STEER", "left")
    _add_hold_button(controls,"RIGHT ▶", "right")
    _add_hold_button(controls,"BRAKE", "brake")
    _add_hold_button(controls,"ACCELERATE", "gas")

func _add_hold_button(parent: HBoxContainer, title: String, action: String):
    var b := Button.new()
    b.text = title
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.custom_minimum_size.y = 72
    b.button_down.connect(func(): _set_control(action,true))
    b.button_up.connect(func(): _set_control(action,false))
    parent.add_child(b)

func _set_control(action: String, value: bool):
    match action:
        "left": touch_left = value
        "right": touch_right = value
        "gas": touch_gas = value
        "brake": touch_brake = value

func _toggle_camera():
    active_camera.current = false
    active_camera = camera_cockpit if active_camera == camera_third else camera_third
    active_camera.current = true

func _next_car():
    selected_car = (selected_car + 1) % car_names.size()
    _create_car_body()
    hud.text = "OPEN ROAD  •  " + car_names[selected_car]

func _reset_road():
    for n in range(SEGMENT_COUNT):
        var segment := _make_road_segment()
        segment.position.z = -float(n) * SEGMENT_LENGTH
        add_child(segment)
        road_segments.append(segment)

func _make_road_segment() -> Node3D:
    var root := Node3D.new()
    var road := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(ROAD_WIDTH,0.12,SEGMENT_LENGTH)
    road.mesh = mesh
    road.position.y = 0.0
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.13,0.14,0.15)
    mat.roughness = 0.95
    road.material_override = mat
    root.add_child(road)
    for x in [-ROAD_WIDTH/2-0.35, ROAD_WIDTH/2+0.35]:
        var edge := MeshInstance3D.new()
        var em := BoxMesh.new()
        em.size = Vector3(0.25,0.08,SEGMENT_LENGTH)
        edge.mesh = em
        edge.position = Vector3(x,0.08,0)
        var white := StandardMaterial3D.new()
        white.albedo_color = Color(0.85,0.82,0.68)
        edge.material_override = white
        root.add_child(edge)
    for z in range(-40,45,20):
        var line := MeshInstance3D.new()
        var lm := BoxMesh.new()
        lm.size = Vector3(0.12,0.035,7)
        line.mesh = lm
        line.position = Vector3(0,0.09,z)
        var lm_mat := StandardMaterial3D.new()
        lm_mat.albedo_color = Color(0.9,0.88,0.72)
        line.material_override = lm_mat
        root.add_child(line)
    return root

func _physics_process(delta):
    var input_steer := Input.get_axis("ui_left","ui_right")
    if touch_left: input_steer -= 1.0
    if touch_right: input_steer += 1.0
    steer = clamp(input_steer,-1.0,1.0)
    var accelerating := Input.is_action_pressed("ui_accept") or touch_gas
    var braking := Input.is_action_pressed("ui_down") or touch_brake
    if accelerating:
        speed = move_toward(speed, 58.0, 15.0 * delta)
    elif braking:
        speed = move_toward(speed, 0.0, 32.0 * delta)
    else:
        speed = move_toward(speed, 22.0, 2.0 * delta)
    car.position.x = clamp(car.position.x + steer * (3.0 + speed*0.035) * delta, -5.2, 5.2)
    car.position.z -= speed * delta
    car.rotation.z = lerp(car.rotation.z, -steer*0.12, delta*4.0)
    distance_m += speed * delta
    for seg in road_segments:
        seg.position.z += speed * delta
        if seg.position.z > SEGMENT_LENGTH:
            seg.position.z -= SEGMENT_LENGTH * SEGMENT_COUNT
    speed_label.text = "%03d km/h" % int(speed * 3.6)
    distance_label.text = "DISTANCE  %0.2f km" % (distance_m/1000.0)
    if car.position.z < -SEGMENT_LENGTH:
        car.position.z = 0
