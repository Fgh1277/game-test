class_name BaseCharacter
extends CharacterBody3D

# Сигналы базового персонажа
signal character_died()
signal character_took_damage(damage: int, attacker: Node)
signal health_changed(old_value: int, new_value: int)
signal mana_changed(old_value: int, new_value: int)

# Базовые настройки
@export var max_health: int = 100
@export var max_mana: int = 50
@export var move_speed: float = 5.0
@export var material_override: StandardMaterial3D

# Состояния
enum State { IDLE, MOVING, ATTACKING, DEAD }
var current_state: State = State.IDLE
var is_dead: bool = false

# Ссылки
@onready var health_component = $HealthComponent
@onready var mesh_instance = $MeshInstance3D

func _ready():
	# Настраиваем HealthComponent
	if health_component:
		health_component.max_health = max_health
		health_component.max_mana = max_mana
		health_component.died.connect(_on_health_component_died)
		health_component.took_damage.connect(_on_took_damage)
		health_component.health_changed.connect(_on_health_changed)
		health_component.mana_changed.connect(_on_mana_changed)
	
	# Настраиваем материал
	if material_override and mesh_instance:
		mesh_instance.material_override = material_override

func _physics_process(delta):
	if is_dead:
		velocity = Vector3.ZERO
		return
	
	match current_state:
		State.IDLE:
			_state_idle(delta)
		State.MOVING:
			_state_moving(delta)
		State.ATTACKING:
			_state_attacking(delta)
		State.DEAD:
			pass

func _state_idle(delta: float):
	# Базовая логика бездействия
	pass

func _state_moving(delta: float):
	# Базовая логика движения
	pass

func _state_attacking(delta: float):
	# Базовая логика атаки
	pass

func move_to(target_position: Vector3) -> void:
	"""Базовое движение к точке"""
	if is_dead:
		return
	
	current_state = State.MOVING
	# Реализация в дочерних классах

func take_damage(amount: int, attacker: Node = null) -> bool:
	"""Базовый метод получения урона"""
	if is_dead:
		return true
	
	if health_component:
		return health_component.take_damage(amount, attacker)
	
	return false

func heal(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	
	if health_component:
		health_component.heal(amount)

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
	"""Обработка смерти от HealthComponent"""
	is_dead = true
	current_state = State.DEAD
	velocity = Vector3.ZERO
	character_died.emit()
	
	# Визуальные изменения при смерти
	_change_appearance_on_death()

func _on_took_damage(damage: int, current_health: int):
	"""Обработка получения урона"""
	character_took_damage.emit(damage, self)

func _on_health_changed(old_value: int, new_value: int):
	health_changed.emit(old_value, new_value)

func _on_mana_changed(old_value: int, new_value: int):
	mana_changed.emit(old_value, new_value)

func _change_appearance_on_death():
	"""Изменение внешнего вида при смерти"""
	if mesh_instance:
		var material = mesh_instance.material_override
		if material:
			# Создаем копию материала для безопасного изменения
			var death_material = material.duplicate()
			death_material.albedo_color = Color(0.3, 0.3, 0.3, 0.7)
			mesh_instance.material_override = death_material

func revive(health_percent: float = 0.3, mana_percent: float = 0.5) -> void:
	"""Воскрешение персонажа"""
	if health_component:
		health_component.revive(health_percent, mana_percent)
		is_dead = false
		current_state = State.IDLE
		
		# Восстанавливаем внешний вид
		if mesh_instance and material_override:
			mesh_instance.material_override = material_override
