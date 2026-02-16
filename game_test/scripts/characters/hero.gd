extends CharacterBody3D

class_name Hero

# ===== НАСТРОЙКИ =====
@export var move_speed: float = 8.0
@export var attack_damage: int = 15
@export var attack_range: float = 2.0
@export var attack_cooldown: float = 1.0
@export var rotation_speed: float = 10.0
@export var base_defense: int = 0

# ===== НАСТРОЙКИ УРОВНЕЙ =====
@export var max_level: int = 20
@export var base_exp_required: int = 100
@export var exp_growth_rate: float = 1.5
@export var health_per_level: int = 20
@export var damage_per_level: int = 5
@export var mana_per_level: int = 10
@export var defense_per_level: int = 1

# ===== ССЫЛКИ =====
@onready var health_component = $HealthComponent
@onready var mesh_instance = $MeshInstance3D
@onready var attack_area = $AttackArea
@onready var inventory_system = $InventorySystem
@onready var equipment_system = $EquipmentSystem

# ===== ПЕРЕМЕННЫЕ =====
var target_position: Vector3 = Vector3.ZERO
var is_moving: bool = false
var is_dead: bool = false
var last_attack_time: float = 0
var current_target: Node3D = null
var is_attacking: bool = false

# ===== ПЕРЕМЕННЫЕ УРОВНЕЙ =====
var current_level: int = 1
var current_exp: int = 0
var exp_to_next_level: int = 100
var stat_points: int = 0  # Очки характеристик для распределения
var skill_points: int = 0  # Очки умений

# Сигналы героя
signal hero_died()
signal hero_took_damage(damage: int)
signal target_changed(new_target: Node3D)
signal moving_to_position(position: Vector3)
signal attacking_target(target: Node3D)
signal inventory_updated()
signal equipment_updated()
signal level_up(new_level: int, old_level: int)
signal exp_gained(exp_amount: int, total_exp: int, exp_needed: int)
signal stats_changed(new_stats: Dictionary)
signal stat_points_changed(points: int)
signal skill_points_changed(points: int)



func _ready():
	target_position = global_position
	
	# Инициализация системы уровней
	exp_to_next_level = _calculate_exp_for_level(current_level + 1)
	
	# Добавляем в группу
	add_to_group("hero")
	add_to_group("player_controlled")
	
	# Подписываемся на сигналы HealthComponent
	if health_component:
		health_component.died.connect(_on_health_component_died)
		health_component.took_damage.connect(_on_took_damage)
	
	# Настраиваем зону атаки
	if attack_area:
		attack_area.body_entered.connect(_on_body_entered_attack_area)
		attack_area.body_exited.connect(_on_body_exited_attack_area)
	
	# Инициализация систем
	if inventory_system:
		inventory_system.inventory_updated.connect(_on_inventory_updated)
	
	if equipment_system:
		equipment_system.equipment_updated.connect(_on_equipment_updated)
		_update_stats_from_equipment()
		
	if inventory_system:
		print("✅ InventorySystem найден")
		# Подписываемся ТОЛЬКО на существующий сигнал
		if inventory_system.has_signal("inventory_updated"):
			inventory_system.inventory_updated.connect(_on_inventory_updated)
	
	if equipment_system:
		print("✅ EquipmentSystem найден")
		if equipment_system.has_signal("equipment_updated"):
			equipment_system.equipment_updated.connect(_on_equipment_updated)
	
	print("🦸 Герой создан. Уровень: " + str(current_level))

# ===== СИСТЕМА УРОВНЕЙ И ОПЫТА =====

func add_experience(exp_amount: int):
	"""Добавить опыт герою"""
	if is_dead or exp_amount <= 0:
		return
	
	var old_exp = current_exp
	current_exp += exp_amount
	
	print("📊 +" + str(exp_amount) + " опыта. Всего: " + str(current_exp) + "/" + str(exp_to_next_level))
	exp_gained.emit(exp_amount, current_exp, exp_to_next_level)
	
	# Проверяем повышение уровня
	var levels_gained = 0
	while current_exp >= exp_to_next_level and current_level < max_level:
		_level_up()
		levels_gained += 1
	
	# Визуальный эффект получения опыта
	if exp_amount > 0:
		_play_exp_gain_effect(exp_amount, levels_gained)

func _level_up():
	"""Повышение уровня"""
	var old_level = current_level
	current_level += 1
	
	current_exp -= exp_to_next_level
	exp_to_next_level = _calculate_exp_for_level(current_level + 1)
	
	# Начисляем очки
	stat_points += 2
	skill_points += 1
	
	# Улучшаем характеристики
	_improve_base_stats_on_level_up()
	
	# Излучаем сигналы
	level_up.emit(current_level, old_level)
	stat_points_changed.emit(stat_points)
	skill_points_changed.emit(skill_points)
	
	_play_level_up_effect()

func _calculate_exp_for_level(level: int) -> int:
	"""Вычислить необходимый опыт для уровня"""
	if level <= 1:
		return 0
	
	# Формула: base * level^growth_rate
	return int(base_exp_required * pow(level, exp_growth_rate))

func _improve_base_stats_on_level_up():
	"""Улучшение базовых характеристик при повышении уровня"""
	# Сохраняем старые значения для сравнения
	var old_damage = attack_damage
	var old_defense = base_defense
	var old_health = health_component.max_health if health_component else 0
	var old_mana = health_component.max_mana if health_component else 0
	
	# Улучшаем базовые характеристики
	attack_damage += damage_per_level
	base_defense += defense_per_level
	
	# Улучшаем HealthComponent
	if health_component:
		health_component.max_health += health_per_level
		health_component.max_mana += mana_per_level
		
		# Восстанавливаем часть здоровья и маны
		health_component.heal(int(health_per_level * 0.5))
		health_component.restore_mana(int(mana_per_level * 0.5))
	
	# Излучаем сигнал об изменении статов
	var stat_changes = {
		"level": current_level,
		"base_damage": attack_damage,
		"base_defense": base_defense,
		"max_health": health_component.max_health if health_component else 0,
		"max_mana": health_component.max_mana if health_component else 0,
		"damage_increase": attack_damage - old_damage,
		"defense_increase": base_defense - old_defense,
		"health_increase": health_component.max_health - old_health if health_component else 0,
		"mana_increase": health_component.max_mana - old_mana if health_component else 0
	}
	
	stats_changed.emit(stat_changes)
	
	print("📈 Базовые статы улучшены:")
	print("   Урон: " + str(old_damage) + " → " + str(attack_damage) + " (+" + str(damage_per_level) + ")")
	print("   Защита: " + str(old_defense) + " → " + str(base_defense) + " (+" + str(defense_per_level) + ")")
	print("   Здоровье: " + str(old_health) + " → " + str(health_component.max_health if health_component else "N/A") + " (+" + str(health_per_level) + ")")
	print("   Мана: " + str(old_mana) + " → " + str(health_component.max_mana if health_component else "N/A") + " (+" + str(mana_per_level) + ")")

func _play_exp_gain_effect(exp_amount: int, levels_gained: int):
	"""Визуальный эффект получения опыта"""
	if mesh_instance:
		var tween = create_tween()
		if tween:
			tween.tween_property(mesh_instance.material_override, "albedo_color", Color(1, 1, 0.5, 1), 0.1)
			tween.tween_property(mesh_instance.material_override, "albedo_color", Color.WHITE, 0.1)
	
	# Если получили уровень - дополнительный эффект
	if levels_gained > 0:
		_show_level_up_popup(levels_gained)

func _play_level_up_effect():
	"""Визуальный эффект повышения уровня"""
	if mesh_instance:
		var tween = create_tween()
		if tween:
			for i in range(3):
				tween.tween_property(mesh_instance.material_override, "albedo_color", Color(1, 0.8, 0, 1), 0.1)
				tween.tween_property(mesh_instance.material_override, "albedo_color", Color.WHITE, 0.1)
			
			# Временное увеличение размера
			tween.parallel().tween_property(self, "scale", Vector3(1.2, 1.2, 1.2), 0.2)
			tween.tween_property(self, "scale", Vector3(1.0, 1.0, 1.0), 0.2)

func _show_level_up_popup(levels: int):
	"""Показать всплывающий текст уровня"""
	print("🌟 LEVEL UP! +" + str(levels) + " level(s)")

# ===== МЕТОДЫ ДЛЯ РАСПРЕДЕЛЕНИЯ ХАРАКТЕРИСТИК =====

func increase_stat(stat_name: String) -> bool:
	"""Увеличить характеристику за очки"""
	if stat_points <= 0:
		return false
	
	match stat_name:
		"strength":  # Сила - увеличивает урон
			attack_damage += 2
			print("💪 Сила увеличена! Новый урон: " + str(attack_damage))
		
		"defense":  # Защита - уменьшает получаемый урон
			base_defense += 1
			print("🛡️ Защита увеличена! Новая защита: " + str(base_defense))
		
		"vitality":  # Живучесть - увеличивает здоровье
			if health_component:
				health_component.max_health += 10
				health_component.heal(5)
				print("❤️ Живучесть увеличена! Новое здоровье: " + str(health_component.max_health))
		
		"intelligence":  # Интеллект - увеличивает ману
			if health_component:
				health_component.max_mana += 5
				health_component.restore_mana(3)
				print("🧠 Интеллект увеличен! Новая мана: " + str(health_component.max_mana))
		
		"agility":  # Ловкость - увеличивает скорость атаки
			attack_cooldown = max(0.3, attack_cooldown - 0.05)
			print("⚡ Ловкость увеличена! Новый кулдаун атаки: " + str(attack_cooldown))
		
		_:
			print("⚠️ Неизвестная характеристика: " + stat_name)
			return false
	
	stat_points -= 1
	stat_points_changed.emit(stat_points)
	
	# Излучаем сигнал об изменении характеристик
	stats_changed.emit({
		"level": current_level,
		"base_damage": attack_damage,
		"base_defense": base_defense,
		"max_health": health_component.max_health if health_component else 0,
		"max_mana": health_component.max_mana if health_component else 0,
		"attack_cooldown": attack_cooldown,
		"stat_points": stat_points
	})
	
	return true

func _decrease_skill_points(amount: int):
	"""Уменьшить количество очков умений"""
	skill_points = max(0, skill_points - amount)
	skill_points_changed.emit(skill_points)

func get_skill_points() -> int:
	return skill_points

func get_stat_points() -> int:
	return stat_points
	
# ===== GETTERS ДЛЯ СИСТЕМЫ УРОВНЕЙ =====

func get_level() -> int:
	return current_level

func get_current_exp() -> int:
	return current_exp

func get_exp_to_next_level() -> int:
	return exp_to_next_level

func get_exp_progress() -> float:
	"""Получить прогресс до следующего уровня (0-1)"""
	return float(current_exp) / exp_to_next_level if exp_to_next_level > 0 else 0.0

func get_required_exp_for_level(level: int) -> int:
	"""Получить необходимый опыт для конкретного уровня"""
	return _calculate_exp_for_level(level)

func get_total_stats() -> Dictionary:
	"""Получить все характеристики героя (база + экипировка)"""
	var total_stats = {
		"level": current_level,
		"exp": current_exp,
		"exp_to_next": exp_to_next_level,
		"exp_progress": get_exp_progress(),
		"base_damage": attack_damage,
		"base_defense": base_defense,
		"attack_cooldown": attack_cooldown,
		"move_speed": move_speed,
		"stat_points": stat_points,
		"skill_points": skill_points
	}
	
	# Добавляем характеристики HealthComponent
	if health_component:
		total_stats["max_health"] = health_component.max_health
		total_stats["max_mana"] = health_component.max_mana
		total_stats["current_health"] = health_component.get_health()
		total_stats["current_mana"] = health_component.get_mana()
	
	# Добавляем бонусы от экипировки
	if equipment_system:
		var equipment_stats = equipment_system.get_total_stats()
		for stat in equipment_stats:
			if stat in total_stats:
				total_stats[stat] += equipment_stats[stat]
			else:
				total_stats[stat] = equipment_stats[stat]
	
	# Рассчитываем итоговый урон
	total_stats["total_damage"] = attack_damage + (equipment_system.get_total_stats()["attack"] if equipment_system else 0)
	
	return total_stats

# ===== ОСТАВШИЕСЯ МЕТОДЫ БЕЗ ИЗМЕНЕНИЙ =====

func _physics_process(delta):
	if is_dead:
		velocity = Vector3.ZERO
		return
	
	if is_moving:
		_move_to_target(delta)
	
	if is_attacking and current_target:
		_auto_attack()


func _move_to_target(delta):
	var direction = target_position - global_position
	direction.y = 0
	
	if direction.length() < 0.5:
		velocity = Vector3.ZERO
		is_moving = false
		
		if is_attacking and current_target:
			_try_attack_target(current_target)
		return
	
	if direction.length() > 0.1:
		var target_rotation = atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_rotation, rotation_speed * delta)
	
	direction = direction.normalized()
	velocity = direction * move_speed
	move_and_slide()

func _input(event):
	if is_dead:
		return
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_handle_right_click()
	
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_handle_left_click()

func _handle_right_click():
	var mouse_pos = get_viewport().get_mouse_position()
	var camera = get_viewport().get_camera_3d()
	
	if not camera:
		return
	
	var from = camera.project_ray_origin(mouse_pos)
	var to = from + camera.project_ray_normal(mouse_pos) * 1000
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_bodies = true
	query.exclude = [self]
	
	var result = space_state.intersect_ray(query)
	
	if result and result.collider:
		var clicked_object = result.collider
		
		if _can_attack_target(clicked_object):
			_set_attack_target(clicked_object)
		else:
			_set_move_target(result.position)
	else:
		var ground_pos = camera.project_position(mouse_pos, 10)
		_set_move_target(ground_pos)

func _handle_left_click():
	if is_attacking:
		_cancel_attack()

func _cancel_attack():
	if current_target and current_target.has_signal("enemy_died"):
		current_target.enemy_died.disconnect(_on_target_died)
	
	current_target = null
	is_attacking = false
	is_moving = false
	target_position = global_position
	target_changed.emit(null)

func _set_attack_target(target: Node3D):
	if not _can_attack_target(target):
		return
	
	if current_target and current_target.has_signal("enemy_died"):
		current_target.enemy_died.disconnect(_on_target_died)
	
	current_target = target
	is_attacking = true
	
	if target.has_signal("enemy_died"):
		target.enemy_died.connect(_on_target_died)
	
	target_changed.emit(current_target)
	attacking_target.emit(current_target)
	
	target_position = target.global_position
	is_moving = true
	_create_attack_marker(target.global_position)

func _set_move_target(position: Vector3):
	if current_target and current_target.has_signal("enemy_died"):
		current_target.enemy_died.disconnect(_on_target_died)
	
	current_target = null
	is_attacking = false
	target_position = Vector3(position.x, global_position.y, position.z)
	is_moving = true
	
	target_changed.emit(null)
	moving_to_position.emit(target_position)
	
	_create_move_marker(position)

func _create_move_marker(pos: Vector3):
	var marker = _create_base_marker()
	marker.material_override.albedo_color = Color(0, 1, 0, 0.7)
	_place_and_remove_marker(marker, pos)

func _create_attack_marker(pos: Vector3):
	var marker = _create_base_marker()
	marker.material_override.albedo_color = Color(1, 0, 0, 0.7)
	_place_and_remove_marker(marker, pos)

func _create_base_marker() -> MeshInstance3D:
	var marker = MeshInstance3D.new()
	marker.mesh = CylinderMesh.new()
	marker.mesh.top_radius = 0.4
	marker.mesh.bottom_radius = 0.4
	marker.mesh.height = 0.05
	
	var material = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = material
	marker.rotation_degrees = Vector3(90, 0, 0)
	
	return marker

func _place_and_remove_marker(marker: MeshInstance3D, pos: Vector3):
	var parent = get_parent()
	if parent:
		parent.add_child(marker)
		marker.global_position = Vector3(pos.x, 0.1, pos.z)
		
		await get_tree().create_timer(2.0).timeout
		if marker and is_instance_valid(marker):
			marker.queue_free()

func _on_body_entered_attack_area(body: Node3D):
	if _can_attack_target(body):
		# Если у нас нет цели, но враг вошел в зону - начинаем атаковать
		if not current_target and not is_attacking:
			current_target = body
			is_attacking = true
			
			# Подписываемся на смерть цели
			if body.has_signal("enemy_died"):
				body.enemy_died.connect(_on_target_died)

func _on_body_exited_attack_area(body: Node3D):
	if body == current_target:
		# Если цель ушла из зоны атаки, но мы все еще в режиме атаки
		# Продолжаем преследовать
		if is_attacking:
			print("Цель вышла из зоны, продолжаю преследовать")
			target_position = body.global_position
			is_moving = true

func _can_attack_target(target: Node3D) -> bool:
	if not target or target == self:
		return false
	
	if target.is_in_group("enemies") and target.has_method("is_alive"):
		return target.is_alive()
	
	return false

func _auto_attack():
	if not current_target or not is_attacking or is_dead:
		return
	
	var current_time = Time.get_ticks_msec() / 1000.0
	var distance = global_position.distance_to(current_target.global_position)
	
	if current_time - last_attack_time >= attack_cooldown and distance <= attack_range:
		_try_attack_target(current_target)
		last_attack_time = current_time
		
		is_moving = false
		velocity = Vector3.ZERO
	elif distance > attack_range:
		target_position = current_target.global_position
		is_moving = true

func _try_attack_target(target: Node3D):
	if not _can_attack_target(target):
		current_target = null
		is_attacking = false
		is_moving = false
		return
	
	# Получаем все характеристики
	var total_stats = get_total_stats()
	var total_attack = total_stats["total_damage"]
	
	print("⚔️ Атакую:", target.name, " урон:", total_attack)
	
	if target.has_method("take_damage"):
		target.take_damage(total_attack, self)
	
	_play_attack_effect(target)
	
	if target.has_method("is_alive") and not target.is_alive():
		print("✅ Цель уничтожена!")
		current_target = null
		is_attacking = false
		is_moving = false

func _play_attack_effect(target: Node3D):
	if mesh_instance:
		var original_color = mesh_instance.material_override.albedo_color if mesh_instance.material_override else Color.WHITE
		
		var tween = create_tween()
		if tween:
			tween.tween_property(mesh_instance.material_override, "albedo_color", Color(1, 0.5, 0.5), 0.1)
			tween.tween_property(mesh_instance.material_override, "albedo_color", original_color, 0.1)
			
			# Вращение при атаке
			tween.parallel().tween_property(self, "rotation:y", rotation.y + 0.1, 0.1)
			tween.tween_property(self, "rotation:y", rotation.y, 0.1)

func _on_target_died():
	"""Обработка смерти цели (сигнал без параметров)"""
	print("🎯 Цель умерла")
	if current_target:
		current_target = null
	is_attacking = false
	is_moving = false

func take_damage(amount: int, attacker: Node = null) -> bool:
	if is_dead:
		return true
	
	var total_stats = get_total_stats()
	var total_defense = total_stats["base_defense"] + (total_stats["defense"] if "defense" in total_stats else 0)
	
	var actual_damage = max(1, amount - total_defense)
	
	if total_defense > 0:
		print("🛡️ Защита", total_defense, "уменьшила урон с", amount, "до", actual_damage)
	
	if health_component:
		var died = health_component.take_damage(actual_damage, attacker)
		if died:
			hero_died.emit()
		return died
	return false

func heal(amount: int):
	if is_dead or amount <= 0:
		return
	
	if health_component:
		health_component.heal(amount)

func restore_mana(amount: int):
	if is_dead or amount <= 0:
		return
	
	if health_component:
		health_component.restore_mana(amount)

func use_mana(amount: int) -> bool:
	if is_dead:
		return false
	
	if health_component:
		return health_component.use_mana(amount)
	return false

func get_health() -> int:
	if health_component:
		return health_component.get_health()
	return 0

func get_mana() -> int:
	if health_component:
		return health_component.get_mana()
	return 0

func is_alive() -> bool:
	return not is_dead

func _on_health_component_died():
	is_dead = true
	is_moving = false
	velocity = Vector3.ZERO
	
	if current_target and current_target.has_signal("enemy_died"):
		current_target.enemy_died.disconnect(_on_target_died)
	
	_change_appearance_on_death()
	
	set_process_input(false)
	set_physics_process(false)
	
	hero_died.emit()
	
	print("💀 Герой умер!")

func _on_took_damage(damage: int, current_health: int):
	hero_took_damage.emit(damage)

func _change_appearance_on_death():
	if mesh_instance:
		var material = mesh_instance.material_override
		if not material:
			material = StandardMaterial3D.new()
			mesh_instance.material_override = material
		
		material.albedo_color = Color(0.3, 0.3, 0.3, 0.7)
		
		var tween = create_tween()
		tween.tween_property(self, "scale", Vector3(1, 0.1, 1), 0.5)

func revive(health_percent: float = 0.3, mana_percent: float = 0.5):
	if not is_dead:
		return
	
	if health_component:
		health_component.revive(health_percent, mana_percent)
		
		is_dead = false
		
		if mesh_instance:
			var material = mesh_instance.material_override
			if material:
				material.albedo_color = Color(1, 1, 1, 1)
		
		scale = Vector3(1, 1, 1)
		
		set_process_input(true)
		set_physics_process(true)
		
		print("🔄 Герой воскрес!")

# ===== СИСТЕМЫ ИНВЕНТАРЯ И ЭКИПИРОВКИ =====

func _on_inventory_updated():
	print("🎒 Инвентарь обновлен")
	inventory_updated.emit()

func _on_equipment_updated():
	print("🛡️ Экипировка обновлена")
	equipment_updated.emit()
	_update_stats_from_equipment()

func _update_stats_from_equipment():
	if equipment_system:
		var stats = equipment_system.get_total_stats()
		print("📊 Бонусы от экипировки:")
		print("   Атака: +", stats.get("attack", 0))
		print("   Защита: +", stats.get("defense", 0))
		print("   Здоровье: +", stats.get("health", 0))
		print("   Мана: +", stats.get("mana", 0))

func pickup_item(item: Node) -> bool:
	if inventory_system and item.has_method("get_item_data"):
		var picked = inventory_system.add_item(item)
		if picked:
			print("🎁 Подобран предмет:", item.item_name)
		return picked
	return false

func equip_item(item: Node) -> bool:
	if equipment_system and item.has_method("get_equipment_data"):
		return equipment_system.equip_item(item)
	return false

func use_item_from_inventory(slot: int) -> bool:
	if inventory_system:
		return inventory_system.use_item(slot, self)
	return false

func get_inventory() -> Dictionary:
	if inventory_system:
		return inventory_system.get_inventory_data()
	return {}

func get_equipment_stats() -> Dictionary:
	if equipment_system:
		return equipment_system.get_total_stats()
	return {}

func add_gold(amount: int):
	if inventory_system:
		inventory_system.add_gold(amount)

# ===== ДОПОЛНИТЕЛЬНЫЕ МЕТОДЫ =====

func stop_moving():
	is_moving = false
	velocity = Vector3.ZERO

func get_current_target():
	return current_target

func is_busy() -> bool:
	return is_moving or is_attacking

func get_state() -> String:
	if is_dead:
		return "dead"
	elif is_attacking:
		return "attacking"
	elif is_moving:
		return "moving"
	else:
		return "idle"
