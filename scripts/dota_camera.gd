extends Node3D
## Камера в стиле Dota 2: изометрический вид, edge panning, WASD, middle mouse drag, follow hero.
## Управление: WASD, края экрана, колёсико мыши (зум), средняя кнопка (перетаскивание), F1 (следовать за героем).
##
## Подключение: назначь hero_path на ноду с героем (CharacterBody3D), или оставь пустым для свободной камеры.

@export var pan_speed: float = 25.0
@export var pan_speed_edge: float = 30.0
@export var edge_trigger_size: int = 50
@export var zoom_speed: float = 4.0
@export var min_zoom_height: float = 5.0
@export var max_zoom_height: float = 50.0
@export var rotation_speed: float = 60.0
@export var camera_angle_degrees: float = 55.0  ## угол наклона камеры (изометрия)
@export var follow_smoothness: float = 8.0

@export var hero_path: NodePath
@export var enabled: bool = true

var _camera: Camera3D
var _camera_pivot: Node3D
var _is_camera_grip: bool = false
var _last_mouse_pos: Vector2

# Инициализация input actions если их нет в Project Settings
func _setup_input_actions() -> void:
	var actions := {
		"move_forward": [KEY_W],
		"move_backward": [KEY_S],
		"move_left": [KEY_A],
		"move_right": [KEY_D],
		"rotate_left": [KEY_Q],
		"rotate_right": [KEY_E],
		"camera_follow_hero": [KEY_F1],
	}
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for key in actions[action]:
				var ev := InputEventKey.new()
				ev.keycode = key
				ev.pressed = true
				InputMap.action_add_event(action, ev)

func _ready() -> void:
	_setup_input_actions()
	_camera_pivot = get_node_or_null("CameraPivot")
	_camera = get_node_or_null("CameraPivot/Camera3D") if _camera_pivot else null
	if not _camera:
		_build_camera_rig()
	else:
		var mid_zoom := (min_zoom_height + max_zoom_height) * 0.5
		var p := _camera.position
		p.z = mid_zoom
		_camera.position = p
	_last_mouse_pos = _get_mouse_position()

func _build_camera_rig() -> void:
	# Fallback: создаём pivot и камеру программно (если сцена не используется)
	_camera_pivot = Node3D.new()
	_camera_pivot.name = "CameraPivot"
	add_child(_camera_pivot)
	_camera_pivot.rotate_x(deg_to_rad(-camera_angle_degrees))

	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera_pivot.add_child(_camera)
	var mid_zoom := (min_zoom_height + max_zoom_height) * 0.5
	_camera.position = Vector3(0, 0, mid_zoom)
	_camera.look_at(_camera_pivot.global_position + Vector3(0, -5, 0), Vector3.UP)

func _get_mouse_position() -> Vector2:
	return get_viewport().get_mouse_position()

func _get_viewport_size() -> Vector2:
	return get_viewport().get_visible_rect().size

func _get_pan_input() -> Vector3:
	var input_vector := Vector3.ZERO
	var viewport_size := _get_viewport_size()
	var mouse_pos := _get_mouse_position()

	# WASD
	if Input.is_action_pressed("move_forward"):
		input_vector.z -= 1
	if Input.is_action_pressed("move_backward"):
		input_vector.z += 1
	if Input.is_action_pressed("move_left"):
		input_vector.x -= 1
	if Input.is_action_pressed("move_right"):
		input_vector.x += 1

	# Edge panning (как в Dota)
	if mouse_pos.y < edge_trigger_size:
		input_vector.z -= 1
	if mouse_pos.y > viewport_size.y - edge_trigger_size:
		input_vector.z += 1
	if mouse_pos.x < edge_trigger_size:
		input_vector.x -= 1
	if mouse_pos.x > viewport_size.x - edge_trigger_size:
		input_vector.x += 1

	# Нормализация чтобы диагональное движение не было быстрее
	if input_vector.length() > 1:
		input_vector = input_vector.normalized()

	return input_vector

func _process(delta: float) -> void:
	if not enabled:
		return

	var mouse_pos := _get_mouse_position()

	# Camera grip (средняя кнопка мыши + перетаскивание)
	if _is_camera_grip:
		var delta_mouse := mouse_pos - _last_mouse_pos
		var move := -transform.basis.x * delta_mouse.x * 0.5 - transform.basis.z * delta_mouse.y * 0.5
		move.y = 0
		global_position += move

	# Обычное управление (WASD + edge pan)
	if not _is_camera_grip:
		var pan_input := _get_pan_input()
		if pan_input.length_squared() > 0:
			var speed := pan_speed
			# Ускорение при edge pan когда мышка ближе к краю
			var viewport_size := _get_viewport_size()
			var edge_factor := 1.0
			if pan_input.z < 0 and mouse_pos.y < edge_trigger_size:
				edge_factor = 1.0 + (1.0 - mouse_pos.y / edge_trigger_size)
			elif pan_input.z > 0 and mouse_pos.y > viewport_size.y - edge_trigger_size:
				edge_factor = 1.0 + (mouse_pos.y - (viewport_size.y - edge_trigger_size)) / edge_trigger_size
			if pan_input.x != 0:
				if pan_input.x < 0 and mouse_pos.x < edge_trigger_size:
					edge_factor = max(edge_factor, 1.0 + (1.0 - mouse_pos.x / edge_trigger_size))
				elif pan_input.x > 0 and mouse_pos.x > viewport_size.x - edge_trigger_size:
					edge_factor = max(edge_factor, 1.0 + (mouse_pos.x - (viewport_size.x - edge_trigger_size)) / edge_trigger_size)
			speed = pan_speed * edge_factor
			var move := (transform.basis * Vector3(pan_input.x, 0, pan_input.z)).normalized() * speed * delta
			move.y = 0
			global_position += move

		# Q/E — вращение камеры
		var rot_dir := 0
		if Input.is_action_pressed("rotate_left"):
			rot_dir += 1
		if Input.is_action_pressed("rotate_right"):
			rot_dir -= 1
		if rot_dir != 0:
			rotate_y(deg_to_rad(rotation_speed * rot_dir * delta))

	# Follow hero (F1 — удержание как в Dota)
	if Input.is_action_pressed("camera_follow_hero") and hero_path:
		var hero = get_node_or_null(hero_path)
		if hero and is_instance_valid(hero):
			var target_pos: Vector3 = hero.global_position
			target_pos.y = global_position.y
			global_position = global_position.lerp(target_pos, follow_smoothness * delta)

	_last_mouse_pos = mouse_pos

func _input(event: InputEvent) -> void:
	if not enabled:
		return

	# Camera grip — средняя кнопка мыши
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			_is_camera_grip = event.pressed

	# Zoom колёсиком
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1)

func _zoom(direction: float) -> void:
	if not _camera:
		return
	var cam_pos := _camera.position
	cam_pos.z += direction * zoom_speed
	cam_pos.z = clampf(cam_pos.z, min_zoom_height, max_zoom_height)
	_camera.position = cam_pos

## Установить позицию камеры (например, при загрузке локации)
func set_camera_position(pos: Vector3) -> void:
	global_position = pos

## Получить текущую высоту зума
func get_zoom_height() -> float:
	return _camera.position.z if _camera else 0.0

## Установить высоту зума
func set_zoom_height(height: float) -> void:
	if _camera:
		var p := _camera.position
		p.z = clampf(height, min_zoom_height, max_zoom_height)
		_camera.position = p
