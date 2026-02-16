class_name HealthComponent
extends Node

# Сигналы
signal health_changed(old_value: int, new_value: int)
signal mana_changed(old_value: int, new_value: int)
signal died()
signal took_damage(damage: int, current_health: int)

# Настройки
@export var max_health: int = 100
@export var max_mana: int = 50
@export var health_regen_per_second: float = 0.5
@export var mana_regen_per_second: float = 1.5

# Текущие значения
var current_health: int
var current_mana: int
var is_alive: bool = true

# Таймер для регенерации
@onready var regen_timer = $RegenTimer

func _ready():
	current_health = max_health
	current_mana = max_mana
	
	# Настраиваем таймер регенерации
	regen_timer.wait_time = 1.0  # Каждую секунду
	regen_timer.timeout.connect(_on_regen_timer_timeout)
	regen_timer.start()

func _on_regen_timer_timeout():
	if not is_alive:
		return
	
	var old_health = current_health
	var old_mana = current_mana
	
	# Регенерация здоровья
	if current_health < max_health:
		current_health = min(max_health, current_health + int(health_regen_per_second))
		if current_health != old_health:
			health_changed.emit(old_health, current_health)
	
	# Регенерация маны
	if current_mana < max_mana:
		current_mana = min(max_mana, current_mana + int(mana_regen_per_second))
		if current_mana != old_mana:
			mana_changed.emit(old_mana, current_mana)

# === ПУБЛИЧНЫЙ ИНТЕРФЕЙС ===

func take_damage(amount: int, attacker: Node = null) -> bool:
	"""
	Нанести урон, возвращает true если умер
	"""
	if not is_alive or amount <= 0:
		return false
	
	var old_health = current_health
	current_health = max(0, current_health - amount)
	
	# Излучаем сигналы
	took_damage.emit(amount, current_health)
	health_changed.emit(old_health, current_health)
	
	if current_health <= 0:
		_die()
		return true
	
	return false

func heal(amount: int) -> void:
	if not is_alive or amount <= 0:
		return
	
	var old_health = current_health
	current_health = min(max_health, current_health + amount)
	health_changed.emit(old_health, current_health)

func use_mana(amount: int) -> bool:
	if not is_alive or current_mana < amount:
		return false
	
	var old_mana = current_mana
	current_mana -= amount
	mana_changed.emit(old_mana, current_mana)
	return true

func restore_mana(amount: int) -> void:
	if not is_alive or amount <= 0:
		return
	
	var old_mana = current_mana
	current_mana = min(max_mana, current_mana + amount)
	mana_changed.emit(old_mana, current_mana)

func revive(health_percent: float = 0.3, mana_percent: float = 0.5) -> void:
	"""Воскресить с указанным процентом здоровья/маны"""
	is_alive = true
	
	var old_health = current_health
	var old_mana = current_mana
	
	current_health = int(max_health * health_percent)
	current_mana = int(max_mana * mana_percent)
	
	if current_health != old_health:
		health_changed.emit(old_health, current_health)
	
	if current_mana != old_mana:
		mana_changed.emit(old_mana, current_mana)
	
	regen_timer.start()

func _die() -> void:
	is_alive = false
	regen_timer.stop()
	died.emit()

# === GETTERS ===

func get_health() -> int:
	return current_health

func get_mana() -> int:
	return current_mana

func get_max_health() -> int:
	return max_health

func get_max_mana() -> int:
	return max_mana

func get_health_percent() -> float:
	return float(current_health) / max_health if max_health > 0 else 0.0

func get_mana_percent() -> float:
	return float(current_mana) / max_mana if max_mana > 0 else 0.0

func is_dead() -> bool:
	return not is_alive

func has_enough_mana(amount: int) -> bool:
	return current_mana >= amount
