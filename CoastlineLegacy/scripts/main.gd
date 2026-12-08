extends Spatial

const PLAYER_SPEED = 8.0
const CAR_SPEED = 30.0

var player = null
var camera = null
var car = null
var driving = false
var car_speed = 0.0
var player_velocity = Vector3()
var yaw = 0.0
var pitch = -0.18
var hud = null
var rng = RandomNumberGenerator.new()
var touch_canvas = null
var touch_look_index = -1
var traffic_cars = []
var pedestrians = []
var mission_chip = null
var mission_goal = null
var mission_stage = 0
var mission_label = null
var pause_layer = null
var paused = false
var sprint_speed = 12.0

func _ready():
	rng.randomize()
	_setup_inputs()
	_build_world()
	_create_player()
	_create_car()
	_create_traffic()
	_create_pedestrians()
	_create_mission()
	_create_hud()
	_create_pause_menu()
	if not OS.has_touchscreen_ui():
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _setup_inputs():
	_add_key("move_forward", KEY_W)
	_add_key("move_back", KEY_S)
	_add_key("move_left", KEY_A)
	_add_key("move_right", KEY_D)
	_add_key("jump", KEY_SPACE)
	_add_key("sprint", KEY_SHIFT)
	_add_key("interact", KEY_E)
	_add_key("pause", KEY_ESCAPE)

func _add_key(action, keycode):
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event = InputEventKey.new()
	event.scancode = keycode
	InputMap.action_add_event(action, event)

func _build_world():
	var environment = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.48, 0.72, 0.91)
	env.ambient_light_color = Color(0.7, 0.76, 0.85)
	env.ambient_light_energy = 0.8
	environment.environment = env
	add_child(environment)
	var sun = DirectionalLight.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.1
	add_child(sun)
	_add_box(self, Vector3(0, -1, 0), Vector3(520, 2, 520), Color(0.18, 0.38, 0.24), true)
	for z in [-180, -90, 0, 90, 180]:
		_add_box(self, Vector3(30, 0.02, z), Vector3(420, 0.12, 18), Color(0.10, 0.12, 0.14), false)
		for x in range(-170, 231, 20):
			_add_box(self, Vector3(x, 0.10, z), Vector3(8, 0.025, 0.22), Color(0.95, 0.78, 0.28), false)
	for x in [-150, -60, 30, 120, 210]:
		_add_box(self, Vector3(x, 0.02, 0), Vector3(18, 0.12, 410), Color(0.10, 0.12, 0.14), false)
	var palette = [Color(0.78, 0.55, 0.48), Color(0.63, 0.67, 0.78), Color(0.83, 0.72, 0.55), Color(0.42, 0.63, 0.69)]
	for gx in range(-2, 4):
		for gz in range(-2, 3):
			var cx = gx * 90.0 + 30.0
			var cz = gz * 90.0 + 45.0
			for i in range(4):
				var w = rng.randf_range(13.0, 23.0)
				var d = rng.randf_range(13.0, 23.0)
				var h = rng.randf_range(16.0, 52.0)
				var bx = cx + rng.randf_range(-28.0, 28.0)
				var bz = cz + rng.randf_range(-28.0, 28.0)
				if abs(bz) < 25 or abs(bx - 30.0) < 25:
					continue
				var color = palette[rng.randi_range(0, palette.size() - 1)]
				_add_box(self, Vector3(bx, h * 0.5, bz), Vector3(w, h, d), color, true)
	_add_box(self, Vector3(-295, -1.3, 0), Vector3(110, 1, 620), Color(0.03, 0.32, 0.48), false)
	_add_box(self, Vector3(-242, -0.45, 0), Vector3(42, 0.25, 530), Color(0.78, 0.69, 0.49), false)


func _create_traffic():
	for i in range(8):
		var traffic_car = Spatial.new()
		traffic_car.name = "TrafficCar_" + str(i + 1)
		traffic_car.translation = Vector3(-145 + i * 42, 0.48, -190 if i % 2 == 0 else 190)
		add_child(traffic_car)
		var body = MeshInstance.new()
		var body_mesh = CubeMesh.new()
		body_mesh.size = Vector3(1.8, 0.7, 3.6)
		body.mesh = body_mesh
		body.material_override = _material([Color(0.12,0.55,0.72), Color(0.78,0.25,0.18), Color(0.82,0.72,0.35), Color(0.25,0.28,0.34)][i % 4])
		traffic_car.add_child(body)
		var glass = MeshInstance.new()
		var glass_mesh = CubeMesh.new()
		glass_mesh.size = Vector3(1.45, 0.48, 1.6)
		glass.mesh = glass_mesh
		glass.translation = Vector3(0, 0.52, -0.15)
		glass.material_override = _material(Color(0.08,0.17,0.23))
		traffic_car.add_child(glass)
		traffic_cars.append({"node":traffic_car, "speed":(8.0 + float(i % 4) * 2.0) * (1.0 if i % 2 == 0 else -1.0)})

func _update_traffic(delta):
	for item in traffic_cars:
		var vehicle = item["node"]
		vehicle.translation.z += item["speed"] * delta
		if vehicle.translation.z > 215:
			vehicle.translation.z = -215
		elif vehicle.translation.z < -215:
			vehicle.translation.z = 215
		vehicle.rotation.y = 0.0 if item["speed"] > 0 else PI

func _create_pedestrians():
	for i in range(10):
		var person = Spatial.new()
		person.name = "Pedestrian_" + str(i + 1)
		person.translation = Vector3(-205 + i * 42, 0, 28 if i % 2 == 0 else -28)
		add_child(person)
		var torso = MeshInstance.new()
		var capsule = CapsuleMesh.new()
		capsule.radius = 0.32
		capsule.mid_height = 0.65
		torso.mesh = capsule
		torso.translation.y = 0.85
		torso.material_override = _material([Color(0.8,0.42,0.24), Color(0.2,0.5,0.7), Color(0.7,0.7,0.72)][i % 3])
		person.add_child(torso)
		var head = MeshInstance.new()
		var sphere = SphereMesh.new()
		sphere.radius = 0.23
		sphere.height = 0.46
		head.mesh = sphere
		head.translation.y = 1.48
		head.material_override = _material(Color(0.72,0.52,0.38))
		person.add_child(head)
		pedestrians.append({"node":person, "direction":1.0 if i % 2 == 0 else -1.0, "origin_x":person.translation.x})

func _update_pedestrians(delta):
	for item in pedestrians:
		var person = item["node"]
		person.translation.x += item["direction"] * 1.2 * delta
		if abs(person.translation.x - item["origin_x"]) > 8.0:
			item["direction"] *= -1.0
		person.rotation.y = PI * 0.5 if item["direction"] > 0 else -PI * 0.5

func _create_mission():
	mission_chip = Spatial.new()
	mission_chip.name = "MissionDataChip"
	mission_chip.translation = Vector3(160, 0.8, 145)
	add_child(mission_chip)
	var chip = MeshInstance.new()
	var chip_mesh = CubeMesh.new()
	chip_mesh.size = Vector3(0.8, 0.18, 0.8)
	chip.mesh = chip_mesh
	chip.material_override = _material(Color(0.25, 1.0, 0.82))
	mission_chip.add_child(chip)
	mission_goal = Spatial.new()
	mission_goal.name = "GetawayMarker"
	mission_goal.translation = Vector3(130, 0.1, 105)
	add_child(mission_goal)
	var marker = MeshInstance.new()
	var marker_mesh = CylinderMesh.new()
	marker_mesh.top_radius = 2.0
	marker_mesh.bottom_radius = 2.0
	marker_mesh.height = 0.12
	marker.mesh = marker_mesh
	marker.material_override = _material(Color(0.25, 0.95, 0.55))
	mission_goal.add_child(marker)

func _update_mission():
	var target = car if driving else player
	if mission_stage == 0 and target.global_transform.origin.distance_to(mission_chip.global_transform.origin) < 3.0:
		mission_stage = 1
		mission_chip.visible = false
		mission_label.text = "THE BIG SCORE  |  Data chip secured. Reach the green getaway marker."
	elif mission_stage == 1 and target.global_transform.origin.distance_to(mission_goal.global_transform.origin) < 5.0:
		mission_stage = 2
		mission_goal.visible = false
		mission_label.text = "MISSION COMPLETE  |  Coastline Bank data recovered!"
	elif mission_stage == 0:
		mission_label.text = "THE BIG SCORE  |  Find the glowing data chip near Coastline Bank."

func _create_pause_menu():
	pause_layer = CanvasLayer.new()
	pause_layer.layer = 20
	add_child(pause_layer)
	var shade = ColorRect.new()
	shade.name = "PauseShade"
	shade.color = Color(0.025, 0.04, 0.09, 0.92)
	shade.anchor_left = 0.5
	shade.anchor_top = 0.5
	shade.anchor_right = 0.5
	shade.anchor_bottom = 0.5
	shade.margin_left = -210
	shade.margin_top = -165
	shade.margin_right = 210
	shade.margin_bottom = 165
	pause_layer.add_child(shade)
	var title = Label.new()
	title.text = "COASTLINE  |  PAUSED"
	title.align = Label.ALIGN_CENTER
	title.rect_position = Vector2(20, 24)
	title.rect_size = Vector2(380, 40)
	title.add_color_override("font_color", Color(0.5, 0.95, 0.9))
	shade.add_child(title)
	var resume = Button.new()
	resume.text = "RESUME GAME"
	resume.rect_position = Vector2(100, 92)
	resume.rect_size = Vector2(220, 44)
	resume.connect("pressed", self, "_resume_game")
	shade.add_child(resume)
	var fullscreen = Button.new()
	fullscreen.text = "TOGGLE FULLSCREEN"
	fullscreen.rect_position = Vector2(100, 148)
	fullscreen.rect_size = Vector2(220, 44)
	fullscreen.connect("pressed", self, "_toggle_fullscreen")
	shade.add_child(fullscreen)
	var quit = Button.new()
	quit.text = "QUIT TO DESKTOP"
	quit.rect_position = Vector2(100, 204)
	quit.rect_size = Vector2(220, 44)
	quit.connect("pressed", self, "_quit_game")
	shade.add_child(quit)
	shade.visible = false

func _toggle_fullscreen():
	OS.window_fullscreen = not OS.window_fullscreen

func _resume_game():
	paused = false
	pause_layer.get_child(0).visible = false
	if not OS.has_touchscreen_ui():
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _quit_game():
	get_tree().quit()

func _toggle_pause():
	paused = not paused
	pause_layer.get_child(0).visible = paused
	if not OS.has_touchscreen_ui():
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED)

func _material(color):
	var mat = SpatialMaterial.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	return mat

func _add_box(parent, pos, size, color, solid):
	var holder = Spatial.new()
	holder.translation = pos
	parent.add_child(holder)
	var mesh_instance = MeshInstance.new()
	var mesh = CubeMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material(color)
	holder.add_child(mesh_instance)
	if solid:
		var body = StaticBody.new()
		var shape = CollisionShape.new()
		var box = BoxShape.new()
		box.extents = size * 0.5
		shape.shape = box
		body.add_child(shape)
		holder.add_child(body)

func _create_player():
	player = KinematicBody.new()
	player.name = "Player"
	player.translation = Vector3(0, 1.2, 12)
	add_child(player)
	var shape = CollisionShape.new()
	var capsule = CapsuleShape.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	shape.shape = capsule
	player.add_child(shape)
	var body_mesh = MeshInstance.new()
	var visual = CapsuleMesh.new()
	visual.radius = 0.42
	visual.mid_height = 0.9
	body_mesh.mesh = visual
	body_mesh.translation.y = 0.9
	body_mesh.material_override = _material(Color(0.12, 0.42, 0.88))
	player.add_child(body_mesh)
	camera = Camera.new()
	camera.translation = Vector3(0, 2.0, 6.5)
	camera.current = true
	add_child(camera)

func _create_car():
	car = KinematicBody.new()
	car.name = "CoastlineSportsCar"
	car.translation = Vector3(5, 0.55, 12)
	add_child(car)
	var shape = CollisionShape.new()
	var box = BoxShape.new()
	box.extents = Vector3(1.1, 0.65, 2.2)
	shape.shape = box
	car.add_child(shape)
	var chassis = MeshInstance.new()
	var mesh = CubeMesh.new()
	mesh.size = Vector3(2.2, 0.75, 4.4)
	chassis.mesh = mesh
	chassis.material_override = _material(Color(0.82, 0.12, 0.10))
	car.add_child(chassis)
	var cabin = MeshInstance.new()
	var cabin_mesh = CubeMesh.new()
	cabin_mesh.size = Vector3(1.65, 0.65, 2.0)
	cabin.mesh = cabin_mesh
	cabin.translation = Vector3(0, 0.62, -0.15)
	cabin.material_override = _material(Color(0.10, 0.19, 0.25))
	car.add_child(cabin)

func _create_hud():
	touch_canvas = CanvasLayer.new()
	touch_canvas.name = "MobileControls"
	add_child(touch_canvas)
	hud = Label.new()
	hud.rect_position = Vector2(18, 18)
	hud.add_color_override("font_color", Color(1, 1, 1))
	hud.text = "COASTLINE LEGACY  |  WASD move  |  E enter/exit car"
	touch_canvas.add_child(hud)
	mission_label = Label.new()
	mission_label.rect_position = Vector2(18, 48)
	mission_label.add_color_override("font_color", Color(0.55, 1.0, 0.9))
	mission_label.text = "THE BIG SCORE  |  Find the data chip near Coastline Bank."
	touch_canvas.add_child(mission_label)
	if OS.has_touchscreen_ui():
		_create_touch_controls()

func _create_touch_controls():
	var screen = get_viewport().get_visible_rect().size
	var button_size = Vector2(72, 72)
	var gap = 8
	_make_touch_button("▲", Vector2(20 + button_size.x + gap, screen.y - 170), button_size, "move_forward")
	_make_touch_button("▼", Vector2(20 + button_size.x + gap, screen.y - 20 - button_size.y), button_size, "move_back")
	_make_touch_button("◀", Vector2(20, screen.y - 94), button_size, "move_left")
	_make_touch_button("▶", Vector2(20 + (button_size.x + gap) * 2, screen.y - 94), button_size, "move_right")
	_make_touch_button("SPRINT", Vector2(20, screen.y - 190), Vector2(82, 58), "sprint")
	_make_touch_button("JUMP", Vector2(screen.x - 174, screen.y - 100), Vector2(82, 82), "jump")
	_make_touch_button("ENTER", Vector2(screen.x - 92, screen.y - 190), Vector2(82, 64), "interact")
	_make_touch_button("PAUSE", Vector2(screen.x - 92, 20), Vector2(82, 54), "pause")
	var hint = Label.new()
	hint.text = "Drag right side to look"
	hint.rect_position = Vector2(screen.x - 210, 18)
	hint.add_color_override("font_color", Color(1, 1, 1, 0.85))
	touch_canvas.add_child(hint)

func _make_touch_button(caption, position, button_size, action):
	var button = Button.new()
	button.text = caption
	button.rect_position = position
	button.rect_size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.modulate = Color(1, 1, 1, 0.82)
	button.connect("button_down", self, "_touch_action_down", [action])
	button.connect("button_up", self, "_touch_action_up", [action])
	touch_canvas.add_child(button)

func _touch_action_down(action):
	Input.action_press(action)

func _touch_action_up(action):
	Input.action_release(action)

func _input(event):
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.003
		pitch = clamp(pitch - event.relative.y * 0.003, -0.8, 0.35)
	elif event is InputEventScreenDrag:
		if event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
			yaw -= event.relative.x * 0.006
			pitch = clamp(pitch - event.relative.y * 0.006, -0.8, 0.35)
func _process(_delta):
	if Input.is_action_just_pressed("pause"):
		_toggle_pause()
	if Input.is_action_just_pressed("interact"):
		if driving:
			_exit_car()
		else:
			_try_enter_car()

func _physics_process(delta):
	if paused:
		return
	_update_traffic(delta)
	_update_pedestrians(delta)
	_update_mission()
	if driving:
		_drive_car(delta)
	else:
		_move_player(delta)
	_update_camera(delta)

func _move_player(delta):
	var input_dir = Vector2()
	input_dir.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	input_dir.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	input_dir = input_dir.normalized()
	var direction = Vector3(input_dir.x, 0, input_dir.y).rotated(Vector3.UP, yaw)
	var speed = sprint_speed if Input.is_action_pressed("sprint") else PLAYER_SPEED
	player_velocity.x = direction.x * speed
	player_velocity.z = direction.z * speed
	player_velocity.y -= 22.0 * delta
	if player.is_on_floor() and Input.is_action_just_pressed("jump"):
		player_velocity.y = 7.0
	player_velocity = player.move_and_slide(player_velocity, Vector3.UP)
	player.rotation.y = yaw

func _drive_car(delta):
	var throttle = Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	var steer = Input.get_action_strength("move_left") - Input.get_action_strength("move_right")
	car_speed = lerp(car_speed, throttle * CAR_SPEED, clamp(delta * 2.8, 0.0, 1.0))
	if abs(car_speed) > 0.2:
		car.rotation.y += steer * delta * 1.5 * sign(car_speed)
	var forward = -car.transform.basis.z
	car.move_and_collide(forward * car_speed * delta)
	if hud:
		hud.text = "COASTLINE LEGACY  |  DRIVING  |  E exit  |  ESC mouse  |  Speed: " + str(int(abs(car_speed)))

func _try_enter_car():
	if player.global_transform.origin.distance_to(car.global_transform.origin) > 5.0:
		return
	driving = true
	player.visible = false
	player.translation = car.translation
	car_speed = 0.0

func _exit_car():
	driving = false
	player.visible = true
	player.translation = car.translation + car.transform.basis.x * 2.5 + Vector3(0, 0.3, 0)
	car_speed = 0.0
	if hud:
		hud.text = "COASTLINE LEGACY  |  WASD move  |  E enter/exit car  |  ESC mouse"

func _update_camera(delta):
	var target = car.global_transform.origin if driving else player.global_transform.origin
	var camera_offset = Vector3(0, 2.0, 6.5).rotated(Vector3.RIGHT, pitch).rotated(Vector3.UP, yaw)
	var desired = target + camera_offset
	camera.global_transform.origin = camera.global_transform.origin.linear_interpolate(desired, clamp(delta * 7.0, 0.0, 1.0))
	camera.look_at(target + Vector3(0, 1.3, 0), Vector3.UP)
