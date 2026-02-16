extends Camera3D

@export var target_node: NodePath  # Путь к герою
@export var camera_speed: float = 25.0  # Скорость движения камеры
@export var edge_margin: int = 30  # Отступ от края для скролла
@export var default_height: float = 20.0  # Высота камеры
@export var zoom_speed: float = 2.0  # Скорость зума
@export var min_height: float = 10.0  # Минимальная высота
@export var max_height: float = 40.0  # Максимальная высота

var target_position: Vector3
var is_following: bool = true

func _ready():
	# Устанавливаем начальную позицию
	if target_node:
		var target = get_node(target_node)
		if target:
			target_position = Vector3(
				target.global_position.x,
				default_height,
				target.global_position.z + 10.0
			)
			global_position = target_position
			rotation_degrees = Vector3(-60, 0, 0)  # Вид сверху-сбоку
	
	make_current()  # Делаем эту камеру активной

func _process(delta):
	if is_following and target_node:
		# Следим за героем, но сохраняем свою высоту
		var target = get_node(target_node)
		if target:
			var current_height = target_position.y
			target_position = Vector3(
				target.global_position.x,
				current_height,
				target.global_position.z + 10.0
			)
	
	# Обработка движения камеры по краям экрана
	_handle_edge_scroll(delta)
	
	# Плавное перемещение камеры
	global_position = global_position.lerp(target_position, 10.0 * delta)

func _handle_edge_scroll(delta):
	var mouse_pos = get_viewport().get_mouse_position()
	var screen_size = get_viewport().size
	
	# Выходим из режима следования при движении камеры
	if mouse_pos.x < edge_margin or mouse_pos.x > screen_size.x - edge_margin or \
	   mouse_pos.y < edge_margin or mouse_pos.y > screen_size.y - edge_margin:
		is_following = false
	
	# Движение вправо
	if mouse_pos.x > screen_size.x - edge_margin:
		target_position.x += camera_speed * delta
	
	# Движение влево
	if mouse_pos.x < edge_margin:
		target_position.x -= camera_speed * delta
	
	# Движение вниз (вперед по Z)
	if mouse_pos.y > screen_size.y - edge_margin:
		target_position.z += camera_speed * delta
	
	# Движение вверх (назад по Z)
	if mouse_pos.y < edge_margin:
		target_position.z -= camera_speed * delta
	
	# Ограничиваем движение по оси Z (чтобы не подниматься в небо)
	target_position.z = max(target_position.z, -100.0)

func _input(event):
	# Фокус на герое по F1
	if event is InputEventKey:
		if event.keycode == KEY_F1 and event.pressed:
			_focus_on_target()
	
	# Зум колесиком мыши
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_in()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_out()
		elif event.button_index == MOUSE_BUTTON_MIDDLE and event.pressed:
			# Средняя кнопка мыши - мгновенный переход к герою
			_focus_on_target(true)
	
func _zoom_in():
	# Увеличиваем (приближаем) - уменьшаем высоту
	var new_height = target_position.y - zoom_speed
	target_position.y = max(new_height, min_height)
	is_following = false

func _zoom_out():
	# Уменьшаем (отдаляем) - увеличиваем высоту
	var new_height = target_position.y + zoom_speed
	target_position.y = min(new_height, max_height)
	is_following = false

func _focus_on_target(instant: bool = false):
	"""Фокусировка на герое"""
	if target_node:
		var target = get_node(target_node)
		if target:
			is_following = true
			
			if instant:
				# Мгновенный переход
				target_position = Vector3(
					target.global_position.x,
					target_position.y,  # Сохраняем текущую высоту
					target.global_position.z + 10.0
				)
				global_position = target_position
				print("📷 Мгновенный переход к герою")
			else:
				print("📷 Фокус на герое")
		else:
			print("⚠️ Цель не найдена")
	else:
		print("⚠️ Цель не установлена")

# ===== ПУБЛИЧНЫЕ МЕТОДЫ =====

func set_target(new_target: Node3D):
	"""Установить новую цель для камеры"""
	if new_target:
		target_node = new_target.get_path()
		_focus_on_target()

func stop_following():
	"""Остановить слежение за целью"""
	is_following = false

func start_following():
	"""Начать слежение за целью"""
	if target_node:
		is_following = true

func get_camera_state() -> Dictionary:
	"""Получить текущее состояние камеры"""
	return {
		"position": global_position,
		"target_position": target_position,
		"is_following": is_following,
		"height": target_position.y
	}
