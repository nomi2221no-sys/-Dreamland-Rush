extends Node3D

const LANES := 5
const LANE_GAP := 2.2
const PLAYER_Z := 5.0
const SEGMENT_LENGTH := 24.0
const SEGMENT_COUNT := 5

var lane := 2
var target_x := 0.0
var speed := 17.0
var distance := 0.0
var stars := 0
var playing := false
var game_over := false
var jump_time := 0.0
var slide_time := 0.0
var spawn_timer := 0.0
var world_shift := 0.0
var obstacle_nodes: Array[Node3D] = []
var star_nodes: Array[Node3D] = []
var cat_nodes: Array[Node3D] = []
var touch_start := Vector2.ZERO

var player: Node3D
var camera_3d: Camera3D
var hud: CanvasLayer
var distance_label: Label
var stars_label: Label
var message_label: Label
var play_button: Button
var pause_button: Button
var restart_button: Button
var menu_panel: PanelContainer
var is_paused := false

func _ready() -> void:
	_build_world()
	_build_player()
	_build_camera()
	_build_ui()
	_show_menu()

func _process(delta: float) -> void:
	if not playing or is_paused:
		return
	distance += speed * delta * 0.5
	speed = min(29.0, 17.0 + distance * 0.0008)
	distance_label.text = "DISTANCE  %dm" % int(distance)
	stars_label.text = "✦  %d" % stars

	player.position.x = lerp(player.position.x, target_x, min(1.0, delta * 12.0))
	if jump_time > 0.0:
		jump_time -= delta
		player.position.y = 0.25 + sin((1.0 - jump_time / 0.72) * PI) * 2.1
	else:
		player.position.y = 0.25
	if slide_time > 0.0:
		slide_time -= delta
		player.scale.y = 0.48
	else:
		player.scale.y = 1.0

	_move_objects(delta)
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_pattern()
		spawn_timer = max(0.62, 1.35 - distance * 0.00015)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_start = event.position
		else:
			var swipe := event.position - touch_start
			if swipe.length() > 35.0 and playing and not is_paused:
				if abs(swipe.x) > abs(swipe.y):
					_change_lane(-1 if swipe.x < 0 else 1)
				elif swipe.y < 0:
					_jump()
				else:
					_slide()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_LEFT or event.keycode == KEY_A:
			_change_lane(-1)
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			_change_lane(1)
		elif event.keycode == KEY_UP or event.keycode == KEY_SPACE:
			_jump()
		elif event.keycode == KEY_DOWN or event.keycode == KEY_S:
			_slide()

func _change_lane(direction: int) -> void:
	lane = clampi(lane + direction, 0, LANES - 1)
	target_x = (lane - 2) * LANE_GAP

func _jump() -> void:
	if jump_time <= 0.0 and slide_time <= 0.0:
		jump_time = 0.72

func _slide() -> void:
	if slide_time <= 0.0 and jump_time <= 0.0:
		slide_time = 0.7

func _mat(color: Color, roughness := 0.85, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

func _mesh(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, scale_v := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	mi.scale = scale_v
	parent.add_child(mi)
	return mi

func _box(parent: Node3D, size: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, b, _mat(color), pos)

func _sphere(parent: Node3D, radius: float, color: Color, pos: Vector3, scale_v := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	return _mesh(parent, s, _mat(color), pos, scale_v)

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var we := Environment.new()
	we.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.42, 0.72)
	sky_mat.sky_horizon_color = Color(0.85, 0.72, 0.91)
	sky_mat.ground_bottom_color = Color(0.22, 0.35, 0.31)
	sky_mat.ground_horizon_color = Color(0.75, 0.7, 0.75)
	sky.sky_material = sky_mat
	we.sky = sky
	we.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.ambient_light_color = Color(0.78, 0.82, 1.0)
	we.ambient_light_energy = 0.8
	we.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = we
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

	# Five unmistakable parallel lanes, with flower borders.
	for i in range(LANES):
		var x := (i - 2) * LANE_GAP
		_box(self, Vector3(2.05, 0.22, 150.0), Color(0.72, 0.62, 0.82), Vector3(x, -0.15, -52.0))
		_box(self, Vector3(1.94, 0.08, 150.0), Color(0.88, 0.79, 0.91), Vector3(x, 0.0, -52.0))
	# Side flower gardens.
	for side in [-1, 1]:
		for j in range(46):
			var z := -105.0 + float(j) * 3.2
			_make_flower(Vector3(side * (7.0 + randf() * 5.0), 0.0, z), 0.55 + randf() * 0.6)
	# Distant hills and floating islands.
	for i in range(12):
		var x := randf_range(-24, 24)
		var z := randf_range(-115, -35)
		_sphere(self, randf_range(5, 10), Color(0.36, 0.55, 0.58), Vector3(x, -1.5, z), Vector3(1.8, 0.55, 1.0))
	for i in range(8):
		var island := Node3D.new()
		add_child(island)
		var x := randf_range(-17, 17)
		var z := randf_range(-100, -20)
		_sphere(island, 1.0, Color(0.42, 0.62, 0.48), Vector3(x, 9 + randf() * 5, z), Vector3(3.0, 0.55, 2.0))
		for k in range(5):
			_make_flower(Vector3(x + randf_range(-3, 3), 9.6 + randf() * 0.5, z + randf_range(-2, 2)), 0.6)
	# Rainbow arc.
	var rainbow := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.13
	torus.outer_radius = 0.18
	rainbow.mesh = torus
	rainbow.material_override = _mat(Color(1.0, 0.55, 0.72), 0.35, 0.1)
	rainbow.position = Vector3(0, 14, -55)
	rainbow.scale = Vector3(14, 8, 1)
	add_child(rainbow)
	# Cats in the sky.
	for i in range(7):
		_make_cat(Vector3(randf_range(-15, 15), randf_range(5, 12), randf_range(-75, -12)))

func _make_flower(pos: Vector3, size_v: float) -> void:
	var flower := Node3D.new()
	flower.position = pos
	add_child(flower)
	var stem := CylinderMesh.new()
	stem.top_radius = 0.035
	stem.bottom_radius = 0.05
	stem.height = 0.75 * size_v
	_mesh(flower, stem, _mat(Color(0.22, 0.48, 0.25)), Vector3(0, 0.38 * size_v, 0))
	var palette := [Color(1.0, 0.38, 0.65), Color(0.67, 0.42, 1.0), Color(0.38, 0.7, 1.0), Color(1.0, 0.82, 0.25), Color(0.98, 0.93, 0.98)]
	var c: Color = palette[randi() % palette.size()]
	for p in range(5):
		var a := TAU * float(p) / 5.0
		_sphere(flower, 0.19 * size_v, c, Vector3(cos(a) * 0.22 * size_v, 0.78 * size_v, sin(a) * 0.22 * size_v), Vector3(1.0, 0.65, 1.0))
	_sphere(flower, 0.13 * size_v, Color(1.0, 0.88, 0.32), Vector3(0, 0.8 * size_v, 0))

func _make_cat(pos: Vector3) -> void:
	var cat := Node3D.new()
	cat.position = pos
	add_child(cat)
	var colors := [Color(0.96, 0.94, 0.9), Color(0.18, 0.16, 0.2), Color(0.95, 0.48, 0.22), Color(0.55, 0.58, 0.64)]
	var c: Color = colors[randi() % colors.size()]
	_sphere(cat, 0.48, c, Vector3.ZERO, Vector3(1.15, 0.85, 0.85))
	_sphere(cat, 0.34, c, Vector3(0, 0.18, -0.42))
	_sphere(cat, 0.13, c, Vector3(-0.22, 0.48, -0.42), Vector3(0.7, 1.3, 0.7))
	_sphere(cat, 0.13, c, Vector3(0.22, 0.48, -0.42), Vector3(0.7, 1.3, 0.7))
	_sphere(cat, 0.045, Color(0.08, 0.08, 0.1), Vector3(-0.12, 0.2, -0.72))
	_sphere(cat, 0.045, Color(0.08, 0.08, 0.1), Vector3(0.12, 0.2, -0.72))
	_sphere(cat, 0.12, Color(0.96, 0.65, 0.78), Vector3(-0.55, 0.0, 0.05), Vector3(0.9, 0.18, 0.5))
	_sphere(cat, 0.12, Color(0.96, 0.65, 0.78), Vector3(0.55, 0.0, 0.05), Vector3(0.9, 0.18, 0.5))
	cat_nodes.append(cat)

func _build_player() -> void:
	player = Node3D.new()
	player.position = Vector3(0, 0.25, PLAYER_Z)
	add_child(player)
	_sphere(player, 0.48, Color(0.22, 0.55, 0.95), Vector3(0, 0.75, 0), Vector3(0.75, 1.2, 0.6))
	_sphere(player, 0.36, Color(0.95, 0.78, 0.62), Vector3(0, 1.65, -0.02))
	_sphere(player, 0.12, Color(0.18, 0.12, 0.1), Vector3(-0.13, 1.7, -0.32))
	_sphere(player, 0.12, Color(0.18, 0.12, 0.1), Vector3(0.13, 1.7, -0.32))
	_box(player, Vector3(0.24, 0.7, 0.28), Color(0.15, 0.22, 0.55), Vector3(-0.2, 0.25, 0))
	_box(player, Vector3(0.24, 0.7, 0.28), Color(0.15, 0.22, 0.55), Vector3(0.2, 0.25, 0))

func _build_camera() -> void:
	camera_3d = Camera3D.new()
	camera_3d.position = Vector3(0, 7.2, 13.5)
	camera_3d.rotation_degrees = Vector3(-18, 0, 0)
	camera_3d.current = true
	add_child(camera_3d)
	camera_3d.fov = 72

func _build_ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var top := HBoxContainer.new()
	top.position = Vector2(22, 18)
	top.add_theme_constant_override("separation", 22)
	hud.add_child(top)
	distance_label = Label.new()
	distance_label.text = "DISTANCE  0m"
	distance_label.add_theme_font_size_override("font_size", 22)
	top.add_child(distance_label)
	stars_label = Label.new()
	stars_label.text = "✦  0"
	stars_label.add_theme_font_size_override("font_size", 22)
	top.add_child(stars_label)
	pause_button = Button.new()
	pause_button.text = "Ⅱ"
	pause_button.position = Vector2(865, 15)
	pause_button.size = Vector2(70, 52)
	pause_button.pressed.connect(_toggle_pause)
	hud.add_child(pause_button)
	menu_panel = PanelContainer.new()
	menu_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu_panel.position = Vector2(-210, -145)
	menu_panel.size = Vector2(420, 290)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 15)
	menu_panel.add_child(vb)
	var title := Label.new()
	title.text = "DREAMLAND RUSH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	vb.add_child(title)
	message_label = Label.new()
	message_label.text = "A magical world is waiting..."
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(message_label)
	play_button = Button.new()
	play_button.text = "PLAY"
	play_button.custom_minimum_size = Vector2(180, 52)
	play_button.pressed.connect(_start_game)
	vb.add_child(play_button)
	restart_button = Button.new()
	restart_button.text = "RESTART"
	restart_button.custom_minimum_size = Vector2(180, 48)
	restart_button.pressed.connect(_start_game)
	restart_button.visible = false
	vb.add_child(restart_button)
	hud.add_child(menu_panel)

func _show_menu() -> void:
	menu_panel.visible = true
	pause_button.visible = false
	message_label.text = "Five lanes • Flying cats • Magical flowers"
	play_button.visible = true
	restart_button.visible = false

func _start_game() -> void:
	_clear_objects()
	distance = 0
	stars = 0
	speed = 17.0
	lane = 2
	target_x = 0
	player.position = Vector3(0, 0.25, PLAYER_Z)
	player.scale = Vector3.ONE
	jump_time = 0
	slide_time = 0
	spawn_timer = 0.5
	playing = true
	game_over = false
	is_paused = false
	menu_panel.visible = false
	pause_button.visible = true

func _toggle_pause() -> void:
	if not playing:
		return
	is_paused = not is_paused
	if is_paused:
		menu_panel.visible = true
		message_label.text = "PAUSED"
		play_button.visible = true
		play_button.text = "RESUME"
		play_button.pressed.disconnect(_start_game)
		play_button.pressed.connect(_resume_game)
		restart_button.visible = true
	else:
		menu_panel.visible = false

func _resume_game() -> void:
	is_paused = false
	menu_panel.visible = false
	play_button.pressed.disconnect(_resume_game)
	play_button.pressed.connect(_start_game)

func _spawn_pattern() -> void:
	var blocked_lane := randi_range(0, 4)
	var kind := randi_range(0, 2)
	var x := (blocked_lane - 2) * LANE_GAP
	if kind == 0:
		var obstacle := _box(self, Vector3(1.45, 1.2, 0.8), Color(0.42, 0.29, 0.25), Vector3(x, 0.6, -42))
		obstacle_nodes.append(obstacle)
	else:
		var star := Node3D.new()
		star.position = Vector3(x, 1.35, -42)
		add_child(star)
		_sphere(star, 0.38, Color(1.0, 0.85, 0.2), Vector3.ZERO)
		star_nodes.append(star)
	# A bonus star in a neighboring open lane.
	var bonus_lane := (blocked_lane + randi_range(1, 4)) % 5
	var bonus := Node3D.new()
	bonus.position = Vector3((bonus_lane - 2) * LANE_GAP, 1.3, -49)
	add_child(bonus)
	_sphere(bonus, 0.32, Color(1.0, 0.9, 0.35), Vector3.ZERO)
	star_nodes.append(bonus)

func _move_objects(delta: float) -> void:
	for o in obstacle_nodes.duplicate():
		o.position.z += speed * delta
		if abs(o.position.z - PLAYER_Z) < 0.9 and abs(o.position.x - player.position.x) < 1.0:
			if jump_time <= 0.05 and slide_time <= 0.05:
				_end_game()
				return
		if o.position.z > 18:
			obstacle_nodes.erase(o)
			o.queue_free()
	for s in star_nodes.duplicate():
		s.position.z += speed * delta
		s.rotate_y(delta * 2.5)
		if abs(s.position.z - PLAYER_Z) < 1.0 and abs(s.position.x - player.position.x) < 1.0:
			stars += 1
			star_nodes.erase(s)
			s.queue_free()
		elif s.position.z > 18:
			star_nodes.erase(s)
			s.queue_free()
	for i in range(cat_nodes.size()):
		var c := cat_nodes[i]
		c.position.y += sin(Time.get_ticks_msec() * 0.0018 + i) * delta * 0.8
		c.position.x += sin(Time.get_ticks_msec() * 0.0007 + i * 2.0) * delta * 0.5

func _end_game() -> void:
	playing = false
	game_over = true
	pause_button.visible = false
	menu_panel.visible = true
	message_label.text = "Run: %dm     Stars: %d" % [int(distance), stars]
	play_button.visible = false
	restart_button.visible = true

func _clear_objects() -> void:
	for o in obstacle_nodes:
		o.queue_free()
	for s in star_nodes:
		s.queue_free()
	obstacle_nodes.clear()
	star_nodes.clear()
