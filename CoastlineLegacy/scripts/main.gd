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
	rng.seed = 731942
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
	# Layout copied from the main Coastline Godot 4 map builder:
	# 520m square island, west ocean/beach, five east-west boulevards,
	# five north-south cross streets, matching city-block coordinates.
	var grass = Color(0.19, 0.36, 0.23)
	var sand = Color(0.79, 0.70, 0.49)
	var asphalt = Color(0.105, 0.12, 0.13)
	var concrete = Color(0.48, 0.51, 0.49)
	var white = Color(0.91, 0.90, 0.80)
	var yellow = Color(0.95, 0.73, 0.22)
	var ocean = Color(0.035, 0.36, 0.51)
	_add_box(self, Vector3(0, -1.2, 0), Vector3(520, 2, 520), grass, true)
	_add_box(self, Vector3(-295, -1.4, 0), Vector3(110, 1, 620), ocean, false)
	_add_box(self, Vector3(-242, -0.48, 0), Vector3(42, 0.35, 530), sand, false)
	for z in [-180.0, -90.0, 0.0, 90.0, 180.0]:
		_add_box(self, Vector3(30, -0.12, z), Vector3(420, 0.22, 18), asphalt, false)
		for x in range(-170, 231, 20):
			_add_box(self, Vector3(x, 0.015, z), Vector3(9, 0.035, 0.22), yellow, false)
	for x in [-150.0, -60.0, 30.0, 120.0, 210.0]:
		_add_box(self, Vector3(x, -0.10, 0), Vector3(18, 0.22, 410), asphalt, false)
		for z in range(-190, 211, 20):
			_add_box(self, Vector3(x, 0.02, z), Vector3(0.22, 0.035, 9), white, false)
	# Match the main game's city block grid, density, footprint exclusions,
	# height ranges, and building palette.
	var palette = [Color(0.88, 0.56, 0.52), Color(0.77, 0.65, 0.78), Color(0.90, 0.78, 0.59), Color(0.49, 0.68, 0.73), Color(0.84, 0.62, 0.49)]
	for gx in range(-2, 4):
		for gz in range(-2, 3):
			var cx = float(gx) * 90.0 + 30.0
			var cz = float(gz) * 90.0 + 45.0
			if abs(cx) > 225 or abs(cz) > 215:
				continue
			var count = rng.randi_range(4, 6)
			for i in range(count):
				var bx = cx + rng.randf_range(-31, 31)
				var bz = cz + rng.randf_range(-30, 30)
				var w = rng.randf_range(12, 24)
				var d = rng.randf_range(12, 24)
				var h = rng.randf_range(14, 64)
				if abs(bx - 190.0) < 27.0 and abs(bz - 215.0) < 27.0:
					continue
				var overlaps_road = false
				for road_z in [-180.0, -90.0, 0.0, 90.0, 180.0]:
					if abs(bz - road_z) < 9.0 + d * 0.5 + 4.0:
						overlaps_road = true
						break
				if not overlaps_road:
					for road_x in [-150.0, -60.0, 30.0, 120.0, 210.0]:
						if abs(bx - road_x) < 9.0 + w * 0.5 + 4.0:
							overlaps_road = true
							break
				if overlaps_road:
					continue
				_add_box(self, Vector3(bx, h * 0.5, bz), Vector3(w, h, d), palette[rng.randi_range(0, palette.size() - 1)], true)
				_add_box(self, Vector3(bx, h + 0.25, bz), Vector3(w + 0.8, 0.5, d + 0.8), Color(0.22, 0.25, 0.26), false)
				var window_mat = Color(0.12, 0.22, 0.27)
				for floor in range(1, int(h / 5.0)):
					_add_box(self, Vector3(bx, float(floor) * 5.0, bz - d * 0.505), Vector3(w * 0.72, 1.2, 0.12), window_mat, false)
					_add_box(self, Vector3(bx + w * 0.505, float(floor) * 5.0, bz), Vector3(0.12, 1.2, d * 0.62), window_mat, false)
	# Palm placements use the same count and island bounds as the main map.
	for i in range(46):
		var px = rng.randf_range(-210, 230)
		var pz = rng.randf_range(-225, 225)
		if abs(px) < 14 or abs(pz) < 10:
			continue
		_create_palm(Vector3(px, 0, pz))
	# Sidewalks and west-side promenade follow the original road offsets.
	var sidewalk = Color(0.62, 0.57, 0.57)
	for road_z in [-180.0, -90.0, 0.0, 90.0, 180.0]:
		for side in [-1.0, 1.0]:
			_add_box(self, Vector3(30, 0.06, road_z + side * 12.5), Vector3(420, 0.18, 5.5), sidewalk, false)
	for road_x in [-150.0, -60.0, 30.0, 120.0, 210.0]:
		for side in [-1.0, 1.0]:
			_add_box(self, Vector3(road_x + side * 12.5, 0.06, 0), Vector3(5.5, 0.18, 410), sidewalk, false)
	_add_box(self, Vector3(-206, -0.1, 0), Vector3(3.5, 0.25, 500), concrete, false)

func _create_palm(pos):
	var trunk = MeshInstance.new()
	var trunk_mesh = CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.28
	trunk_mesh.height = 5.0
	trunk.mesh = trunk_mesh
	trunk.translation = pos + Vector3(0, 2.5, 0)
	trunk.material_override = _material(Color(0.38, 0.25, 0.13))
	add_child(trunk)
	for i in range(6):
		var leaf = MeshInstance.new()
		var leaf_mesh = CubeMesh.new()
		leaf_mesh.size = Vector3(0.35, 0.12, 3.2)
		leaf.mesh = leaf_mesh
		leaf.translation = pos + Vector3(0, 4.9, 0)
		leaf.rotation.y = float(i) * PI / 3.0
		leaf.rotation.x = -0.22
		leaf.material_override = _material(Color(0.12, 0.36, 0.19))
		add_child(leaf)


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
