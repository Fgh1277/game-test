extends CharacterBody3D

class_name Monster

# ===== НАСТРОЙКИ =====
@export var move_speed: float = 3.0
@export var attack_damage: int = 10
@export var attack_cooldown: float = 2.0
@export var max_health: int = 50
@export var detection_range: float = 10.0
@export var attack_range: float = 2.0
@export var chase_range: float = 15.0

# ===== НАСТРОЙКИ ОПЫТА =====
@export var exp_reward: int = 25
@export var gold_reward: int = 10

# ===== ССЫЛКИ =====
@onready var health_component = $HealthComponent
@onready var mesh_instance = $MeshInstance3D
@onready var detection_area = $DetectionArea
@onready var attack_area = $AttackArea

# ===== ПЕРЕМЕННЫЕ =====
var target: Node3D = null
var last_attack_time: float = 0
var is_dead: bool = false

# Состояния монстра
enum State { IDLE, CHASING, ATTACKING }
var current_state: State = State.IDLE

# Сигналы монстра
signal enemy_died()
signal enemy_died_with_rewards(exp_reward: int, gold_reward: int)
signal detected_hero(hero: Node3D)
signal lost_hero()

func _ready():
	add_to_group("enemies")
	
	# Настраиваем HealthComponent
	if health_component:
		health_component.max_health = max_health
		health_component.died.connect(_on_health_component_died)
		health_component.took_damage.connect(_on_took_damage)
	
	# Красный цвет
	if mesh_instance:
		var material = StandardMaterial3D.new()
		material.albedo_color = Color(0.8, 0.2, 0.2)
		mesh_instance.material_override = material
	
	# Настраиваем зоны
	_setup_areas()
	
	print("👾 Монстр создан. Опыт за убийство: " + str(exp_reward))

func _setup_areas():
	# DetectionArea - только для обнаружения
	if detection_area and detection_area is Area3D:
		detection_area.body_entered.connect(_on_detection_area_body_entered)
		detection_area.body_exited.connect(_on_detection_area_body_exited)
		
		# Убедимся, что радиус правильный
		var shape = _get_collision_shape(detection_area)
		if shape:
			var sphere = SphereShape3D.new()
			sphere.radius = detection_range
			shape.shape = sphere
			print("🎯 DetectionArea радиус: ", detection_range)
	
	# AttackArea - отключаем, будем использовать расчет расстояния
	if attack_area:
		attack_area.queue_free()  # Удаляем AttackArea, он нам не нужен
		print("⚔️ AttackArea удален, используем расчет расстояния")

func _get_collision_shape(area: Area3D) -> CollisionShape3D:
	"""Получить CollisionShape3D из Area3D"""
	for child in area.get_children():
		if child is CollisionShape3D:
			return child
	return null

func _physics_process(delta):
	if is_dead:
		velocity = Vector3.ZERO
		return
	
	# Обновляем состояние на основе расстояния
	_update_state()
	
	# Выполняем действия в зависимости от состояния
	match current_state:
		State.IDLE:
			_state_idle(delta)
		State.CHASING:
			_state_chasing(delta)
		State.ATTACKING:
			_state_attacking(delta)
	
	# Применяем движение
	move_and_slide()

func _update_state():
	"""Обновить состояние монстра на основе расстояния"""
	if not target or not _is_target_alive(target):
		current_state = State.IDLE
		target = null
		return
	
	# Рассчитываем расстояние до цели
	var distance_to_target = global_position.distance_to(target.global_position)
	
	# Определяем состояние по расстоянию
	if distance_to_target <= attack_range:
		# Цель в зоне атаки
		current_state = State.ATTACKING
	elif distance_to_target <= detection_range:
		# Цель в зоне обнаружения, но не в зоне атаки
		current_state = State.CHASING
	else:
		# Цель слишком далеко
		current_state = State.IDLE
		target = null
		lost_hero.emit()
		print("👾 Герой слишком далеко, прекращаю преследование")

func _state_idle(delta):
	"""Состояние покоя"""
	velocity = Vector3.ZERO

func _state_chasing(delta):
	"""Состояние преследования"""
	if not target:
		current_state = State.IDLE
		return
	
	# Рассчитываем расстояние
	var distance_to_target = global_position.distance_to(target.global_position)
	
	# Если цель вошла в зону атаки во время преследования
	if distance_to_target <= attack_range:
		current_state = State.ATTACKING
		return
	
	# Двигаемся к цели
	var direction = target.global_position - global_position
	direction.y = 0
	
	if direction.length() > 0.1:
		direction = direction.normalized()
		velocity = direction * move_speed
		
		# Поворачиваемся к цели
		var target_rotation = atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_rotation, 5.0 * delta)
	else:
		velocity = Vector3.ZERO

func _state_attacking(delta):
	"""Состояние атаки"""
	if not target:
		current_state = State.IDLE
		return
	
	# Проверяем, осталась ли цель в зоне атаки
	var distance_to_target = global_position.distance_to(target.global_position)
	
	if distance_to_target > attack_range:
		# Цель вышла из зоны атаки
		current_state = State.CHASING
		print("👾 Герой вышел из зоны атаки, продолжаю преследование")
		return
	
	# Стоим на месте при атаке
	velocity = Vector3.ZERO
	
	# Поворачиваемся к цели
	var direction = target.global_position - global_position
	direction.y = 0
	
	if direction.length() > 0:
		var target_rotation = atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_rotation, 10.0 * delta)
	
	# Атакуем
	_try_attack_target()

func _try_attack_target():
	"""Попытка атаковать цель"""
	if not target or not _is_target_alive(target):
		current_state = State.IDLE
		target = null
		return
	
	var current_time = Time.get_ticks_msec() / 1000.0
	
	# Проверяем кулдаун атаки
	if current_time - last_attack_time >= attack_cooldown:
		# Проверяем расстояние перед атакой
		var distance_to_target = global_position.distance_to(target.global_position)
		if distance_to_target <= attack_range:
			# Наносим урон
			if target.has_method("take_damage"):
				target.take_damage(attack_damage, self)
				print("👾 Монстр атаковал героя! Урон: " + str(attack_damage))
			
			last_attack_time = current_time
			
			# Визуальный эффект атаки
			_play_attack_effect()
		else:
			# Если цель вне зоны атаки, переключаемся на преследование
			current_state = State.CHASING

func _play_attack_effect():
	"""Визуальный эффект атаки"""
	if mesh_instance:
		var tween = create_tween()
		if tween:
			tween.tween_property(mesh_instance.material_override, "albedo_color", Color(1, 1, 1), 0.1)
			tween.tween_property(mesh_instance.material_override, "albedo_color", Color(0.8, 0.2, 0.2), 0.1)

func _is_target_alive(target_node: Node3D) -> bool:
	"""Проверяет жива ли цель"""
	if not target_node:
		return false
	
	# Если у цели есть метод is_alive
	if target_node.has_method("is_alive"):
		return target_node.is_alive()
	
	# Если цель в группе героев
	if target_node.is_in_group("hero"):
		var hero = get_tree().get_first_node_in_group("hero")
		if hero and hero.has_method("is_alive"):
			return hero.is_alive()
	
	return false

func take_damage(amount: int, attacker: Node = null) -> bool:
	"""Получить урон"""
	if is_dead:
		return true
	
	print("👾 Монстр получает урон:", amount)
	
	if health_component:
		var died = health_component.take_damage(amount, attacker)
		if died:
			# Излучаем оба сигнала о смерти
			enemy_died.emit()
			enemy_died_with_rewards.emit(exp_reward, gold_reward)
			return true
		else:
			_play_hit_effect()
			
			# Если получили урон и нет цели - атакуем атакующего
			if not target and attacker and attacker.is_in_group("hero"):
				target = attacker
				current_state = State.CHASING
				detected_hero.emit(attacker)
				print("👾 Атакую атакующего!")
			
			return false
	return false

func _play_hit_effect():
	"""Эффект при получении урона"""
	if mesh_instance:
		var tween = create_tween()
		if tween:
			tween.tween_property(mesh_instance.material_override, "albedo_color", Color(1, 0.5, 0.5), 0.1)
			tween.tween_property(mesh_instance.material_override, "albedo_color", Color(0.8, 0.2, 0.2), 0.1)

func _on_health_component_died():
	"""Обработка смерти монстра"""
	is_dead = true
	current_state = State.IDLE
	velocity = Vector3.ZERO
	
	print("💀 Монстр умер! Опыт: " + str(exp_reward) + ", Золото: " + str(gold_reward))
	
	# Отключаем обработку
	set_physics_process(false)
	set_process(false)
	
	# Отключаем сигналы зон
	if detection_area:
		detection_area.body_entered.disconnect(_on_detection_area_body_entered)
		detection_area.body_exited.disconnect(_on_detection_area_body_exited)
	
	# Отключаем коллизии
	var collision = get_node_or_null("CollisionShape3D")
	if collision:
		collision.disabled = true
	
	if detection_area:
		var shape = _get_collision_shape(detection_area)
		if shape:
			shape.disabled = true
	
	# Убираем из группы врагов
	remove_from_group("enemies")
	
	# Визуальные изменения при смерти
	if mesh_instance:
		mesh_instance.material_override.albedo_color = Color(0.3, 0.3, 0.3, 0.7)
	
	# Излучаем оба сигнала о смерти
	enemy_died.emit()
	enemy_died_with_rewards.emit(exp_reward, gold_reward)
	
	# Удаляем через 2 секунды
	await get_tree().create_timer(2.0).timeout
	queue_free()

func _on_took_damage(damage: int, current_health: int):
	pass

func is_alive() -> bool:
	return not is_dead

func get_exp_reward() -> int:
	return exp_reward

func get_gold_reward() -> int:
	return gold_reward

# ===== ОБРАБОТКА СИГНАЛОВ ОТ ЗОН =====

func _on_detection_area_body_entered(body: Node3D):
	"""Герой вошел в зону обнаружения"""
	if body.is_in_group("hero") and body.has_method("is_alive") and body.is_alive():
		if not target:
			target = body
			current_state = State.CHASING
			detected_hero.emit(body)
			print("👾 Обнаружен герой! Начинаю преследование.")

func _on_detection_area_body_exited(body: Node3D):
	"""Герой вышел из зоны обнаружения"""
	if body == target:
		var distance = global_position.distance_to(body.global_position)
		if distance > detection_range:
			target = null
			current_state = State.IDLE
			lost_hero.emit()
			print("👾 Герой вышел из зоны обнаружения")

# ===== ДОПОЛНИТЕЛЬНЫЕ МЕТОДЫ =====

func get_state_string() -> String:
	"""Получить строковое представление состояния"""
	match current_state:
		State.IDLE:
			return "IDLE"
		State.CHASING:
			return "CHASING"
		State.ATTACKING:
			return "ATTACKING"
		_:
			return "UNKNOWN"

func debug_info() -> Dictionary:
	"""Информация для отладки"""
	var distance = 0
	if target:
		distance = global_position.distance_to(target.global_position)
	
	return {
		"state": get_state_string(),
		"target": target.name if target else "None",
		"distance_to_target": distance,
		"attack_range": attack_range,
		"health": health_component.get_health() if health_component else 0,
		"alive": is_alive()
	}

# ===== ДЛЯ ОТЛАДКИ =====
func _process(delta):
	# Отладка каждые 60 кадров
	if Engine.get_frames_drawn() % 60 == 0 and target:
		var distance = global_position.distance_to(target.global_position)
		print("📏 Расстояние до цели: ", distance, 
			  " (атака: ", attack_range, ", обнаружение: ", detection_range, ")")
