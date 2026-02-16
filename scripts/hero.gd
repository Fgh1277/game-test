extends CharacterBody3D
## Герой MOBA-PVE. Правый клик по земле — движение. Правый клик по врагу — атака.

@export var move_speed: float = 8.0
@export var max_hp: float = 100.0
@export var max_mana: float = 50.0
@export var mana_regen: float = 2.0
@export var attack_damage: float = 15.0
@export var attack_range: float = 2.0
@export var attack_cooldown: float = 0.8

## Статы героя
@export var strength: int = 20
@export var agility: int = 18
@export var intellect: int = 16

var hp: float
var mana: float

## Слоты скиллов: { "name", "cooldown_max", "cooldown_left", "icon" } — для отображения в HUD
var skills: Array[Dictionary] = []
## Активные предметы в быстрых слотах (индексы 0..7, 2 ряда по 4)
var active_items: Array = [null, null, null, null, null, null, null, null]
## Экипировка: слот -> данные предмета
var equipment: Dictionary = {}  # "weapon", "armor", "boots", "helmet", "gloves", "amulet"
## Рюкзак: массив до 24 слотов
var backpack: Array = []
const BACKPACK_SIZE: int = 24
const ACTIVE_SLOTS: int = 8
const SKILL_SLOTS: int = 6
var _target_position: Vector3
var _has_target: bool = false
var _attack_target: Node = null
var _attack_timer: float = 0.0

func _ready() -> void:
	hp = max_hp
	mana = max_mana
	equipment = {
		"weapon": null, "armor": null, "boots": null,
		"helmet": null, "gloves": null, "amulet": null
	}
	# Два скилла
	skills.clear()
	skills.append({
		"name": "Удар молнии",
		"cooldown_max": 8.0,
		"cooldown_left": 0.0,
		"icon": null
	})
	skills.append({
		"name": "Рывок",
		"cooldown_max": 5.0,
		"cooldown_left": 0.0,
		"icon": null
	})
	# Пассивная экипировка (пара предметов): name, description, статы, icon_color для иконки)
	equipment["gloves"] = {
		"id": "ring_strength",
		"name": "Кольцо силы",
		"description": "Увеличивает физическую мощь носителя.",
		"strength_bonus": 2,
		"icon_color": Color(0.85, 0.4, 0.2)
	}
	equipment["boots"] = {
		"id": "boots_swift",
		"name": "Сапоги скорохода",
		"description": "Лёгкие сапоги, повышающие скорость передвижения.",
		"move_speed_bonus": 1.0,
		"icon_color": Color(0.3, 0.6, 0.9)
	}
	# Активные предметы (пара слотов)
	active_items[0] = {
		"id": "potion_heal",
		"name": "Зелье лечения",
		"description": "Восстанавливает здоровье при использовании.",
		"cooldown_max": 30.0,
		"cooldown_left": 0.0,
		"icon_color": Color(0.2, 0.85, 0.3)
	}
	active_items[1] = {
		"id": "scroll_teleport",
		"name": "Свиток телепорта",
		"description": "Телепортирует к выбранной точке. Долгое перезаряжание.",
		"cooldown_max": 60.0,
		"cooldown_left": 0.0,
		"icon_color": Color(0.7, 0.4, 0.95)
	}
	_apply_equipment_bonuses()
	_setup_move_action()

func _apply_equipment_bonuses() -> void:
	strength = 20
	move_speed = 8.0
	for slot_name in equipment:
		var item = equipment[slot_name]
		if item == null:
			continue
		if item.get("strength_bonus", 0) > 0:
			strength += item.strength_bonus
		if item.get("move_speed_bonus", 0.0) > 0.0:
			move_speed += item.move_speed_bonus

func _setup_move_action() -> void:
	if not InputMap.has_action("hero_move"):
		InputMap.add_action("hero_move")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_RIGHT
		ev.pressed = true
		InputMap.action_add_event("hero_move", ev)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("hero_move"):
		var camera := get_viewport().get_camera_3d()
		if not camera:
			return
		var space_state := get_world_3d().direct_space_state
		var from := camera.project_ray_origin(event.position)
		var to := from + camera.project_ray_normal(event.position) * 1000.0
		var query := PhysicsRayQueryParameters3D.create(from, to)
		query.collision_mask = 3  # 1 = ground, 2 = enemies
		var hit := space_state.intersect_ray(query)
		if hit.is_empty():
			return
		var collider = hit.collider
		if collider.is_in_group("enemy") and collider.has_method("take_damage"):
			_attack_target = collider
			_has_target = false
		else:
			_attack_target = null
			_target_position = hit.position
			_has_target = true

func take_damage(amount: float) -> void:
	hp -= amount
	if hp <= 0:
		queue_free()


func use_active_item(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= active_items.size():
		return
	var item = active_items[slot_index]
	if item == null:
		return
	var cd_left: float = item.get("cooldown_left", 0.0)
	if cd_left > 0:
		return
	var cd_max: float = item.get("cooldown_max", 0.0)
	if cd_max > 0:
		item["cooldown_left"] = cd_max
	# Здесь можно вызвать эффект по item["id"] (зелье лечения, свиток и т.д.)
	if item.get("id", "") == "potion_heal":
		hp = minf(hp + 30, max_hp)
	elif item.get("id", "") == "scroll_teleport":
		pass  # телепорт — нужна цель

func _physics_process(delta: float) -> void:
	_attack_timer -= delta
	mana = minf(mana + mana_regen * delta, max_mana)
	for s in skills:
		var left: float = s.get("cooldown_left", 0.0)
		s["cooldown_left"] = maxf(0.0, left - delta)

	# Атака по цели
	if is_instance_valid(_attack_target):
		var dir: Vector3 = _attack_target.global_position - global_position
		dir.y = 0
		var dist: float = dir.length()
		if dist < attack_range and _attack_timer <= 0:
			_attack_timer = attack_cooldown
			_attack_target.take_damage(attack_damage)
			velocity = Vector3.ZERO
		elif dist < attack_range:
			velocity = Vector3.ZERO
		else:
			dir = dir.normalized()
			velocity.x = dir.x * move_speed
			velocity.z = dir.z * move_speed
	# Движение к точке
	elif _has_target:
		var dir := (_target_position - global_position)
		dir.y = 0
		if dir.length() < 0.5:
			_has_target = false
			velocity.x = 0
			velocity.z = 0
		else:
			dir = dir.normalized()
			velocity.x = dir.x * move_speed
			velocity.z = dir.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed * 2)
		velocity.z = move_toward(velocity.z, 0, move_speed * 2)

	velocity.y -= 20.0 * delta
	move_and_slide()
