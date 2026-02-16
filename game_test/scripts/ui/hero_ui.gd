extends Control

class_name HeroUI

# Ссылки на узлы
@onready var portrait = $HBoxContainer/Portrait
@onready var health_bar = $HBoxContainer/VBoxContainer/HealthBar
@onready var mana_bar = $HBoxContainer/VBoxContainer/ManaBar
@onready var level_label = $LevelLabel

# Ссылка на героя
var hero: Hero = null
# Флаг для отслеживания подключения сигналов
var connections_established: bool = false

func _ready():
	# Ждем один кадр, чтобы все узлы были готовы
	call_deferred("_initialize_ui")

func _initialize_ui():
	# Находим героя в сцене
	hero = get_tree().get_first_node_in_group("hero")
	
	if hero:
		# Подписываемся на сигналы героя
		_setup_hero_connections()
		
		# Инициализируем UI текущими значениями
		_update_ui()
	else:
		print("⚠️ HeroUI: Герой не найден в сцене")
		# Пробуем найти героя через 0.5 секунды
		await get_tree().create_timer(0.5).timeout
		hero = get_tree().get_first_node_in_group("hero")
		if hero:
			_setup_hero_connections()
			_update_ui()

func _setup_hero_connections():
	if not hero or connections_established:
		return
	
	# Отписываемся от старых сигналов (на всякий случай)
	_cleanup_connections()
	
	# Подписываемся на HealthComponent героя
	var health_component = hero.get_node("HealthComponent")
	if health_component:
		# Проверяем, не подключены ли уже сигналы
		if not health_component.health_changed.is_connected(_on_health_changed):
			health_component.health_changed.connect(_on_health_changed)
		if not health_component.mana_changed.is_connected(_on_mana_changed):
			health_component.mana_changed.connect(_on_mana_changed)
		if not health_component.died.is_connected(_on_hero_died):
			health_component.died.connect(_on_hero_died)
	
	# Подписываемся на сигналы самого героя
	if hero.has_signal("hero_died") and not hero.hero_died.is_connected(_on_hero_died_alt):
		hero.hero_died.connect(_on_hero_died_alt)
	
	if hero.has_signal("hero_took_damage") and not hero.hero_took_damage.is_connected(_on_hero_took_damage):
		hero.hero_took_damage.connect(_on_hero_took_damage)
	
	connections_established = true
	print("✅ HeroUI: Сигналы подключены")

func _cleanup_connections():
	if not hero:
		return
	
	# Отписываемся от HealthComponent
	var health_component = hero.get_node("HealthComponent")
	if health_component:
		if health_component.health_changed.is_connected(_on_health_changed):
			health_component.health_changed.disconnect(_on_health_changed)
		if health_component.mana_changed.is_connected(_on_mana_changed):
			health_component.mana_changed.disconnect(_on_mana_changed)
		if health_component.died.is_connected(_on_hero_died):
			health_component.died.disconnect(_on_hero_died)
	
	# Отписываемся от сигналов героя
	if hero.has_signal("hero_died") and hero.hero_died.is_connected(_on_hero_died_alt):
		hero.hero_died.disconnect(_on_hero_died_alt)
	
	if hero.has_signal("hero_took_damage") and hero.hero_took_damage.is_connected(_on_hero_took_damage):
		hero.hero_took_damage.disconnect(_on_hero_took_damage)
	
	connections_established = false
	print("🔌 HeroUI: Сигналы отключены")

func _update_ui():
	if not hero:
		return
	
	# Обновляем полоски здоровья/маны
	var health_component = hero.get_node("HealthComponent")
	if health_component:
		var current_health = health_component.get_health()
		var max_health = health_component.get_max_health()
		var current_mana = health_component.get_mana()
		var max_mana = health_component.get_max_mana()
		
		if health_bar:
			health_bar.update_values(current_health, max_health)
		if mana_bar:
			mana_bar.update_values(current_mana, max_mana)
	
	# Обновляем уровень
	_update_level_display()

func _update_level_display():
	# Здесь можно получить уровень героя
	# Пока используем заглушку
	if level_label:
		level_label.text = "Lvl 1"
		
		# Если у героя есть метод get_level():
		# if hero and hero.has_method("get_level"):
		#     var level = hero.get_level()
		#     level_label.text = "Lvl " + str(level)

func _on_health_changed(old_value: int, new_value: int):
	if not hero or not health_bar:
		return
	
	var health_component = hero.get_node("HealthComponent")
	if health_component:
		var max_health = health_component.get_max_health()
		health_bar.update_values(new_value, max_health)
		
		# Анимация при получении урона
		if new_value < old_value:
			_play_damage_effect()
		elif new_value > old_value:
			_play_heal_effect()

func _on_mana_changed(old_value: int, new_value: int):
	if not hero or not mana_bar:
		return
	
	var health_component = hero.get_node("HealthComponent")
	if health_component:
		var max_mana = health_component.get_max_mana()
		mana_bar.update_values(new_value, max_mana)

func _on_hero_died():
	# Сигнал от HealthComponent
	_handle_hero_death()

func _on_hero_died_alt():
	# Сигнал от самого героя
	_handle_hero_death()

func _handle_hero_death():
	# Эффект при смерти героя
	if portrait:
		var tween = create_tween()
		tween.tween_property(portrait, "modulate", Color(0.3, 0.3, 0.3, 0.7), 0.5)
	
	# Отключаем UI обновления
	connections_established = false
	
	print("💀 UI: Герой умер")

func _on_hero_took_damage(damage: int):
	# Всплывающий текст урона
	_show_damage_popup(damage)

func _play_damage_effect():
	# Мигание портрета при получении урона
	if portrait and portrait.has_method("play_damage_animation"):
		portrait.play_damage_animation()
	else:
		# Запасной вариант
		var original_color = portrait.modulate
		var tween = create_tween()
		tween.tween_property(portrait, "modulate", Color(1, 0.5, 0.5, 0.8), 0.1)
		tween.tween_property(portrait, "modulate", original_color, 0.1)

func _play_heal_effect():
	# Эффект при лечении
	if portrait and portrait.has_method("play_heal_animation"):
		portrait.play_heal_animation()

func _show_damage_popup(damage: int):
	# Создаем всплывающий текст урона
	var damage_label = Label.new()
	damage_label.text = "-" + str(damage)
	damage_label.add_theme_color_override("font_color", Color(1, 0.2, 0.2))
	damage_label.add_theme_font_size_override("font_size", 16)
	
	# Позиционируем над портретом
	add_child(damage_label)
	damage_label.position = portrait.position + Vector2(0, -30)
	
	# Анимация всплывания
	var tween = create_tween()
	tween.tween_property(damage_label, "position", damage_label.position + Vector2(0, -50), 0.5)
	tween.parallel().tween_property(damage_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(damage_label.queue_free)

# Публичные методы для обновления UI извне
func set_hero(new_hero: Hero):
	if hero == new_hero:
		return  # Уже установлен тот же герой
	
	# Отписываемся от старого героя
	if hero:
		_cleanup_connections()
	
	# Устанавливаем нового героя
	hero = new_hero
	connections_established = false
	
	# Подписываемся на сигналы нового героя
	if hero:
		_setup_hero_connections()
		_update_ui()
	else:
		print("⚠️ HeroUI: Передан null вместо героя")

func update_level(new_level: int):
	if level_label:
		level_label.text = "Lvl " + str(new_level)
		
		# Анимация при повышении уровня
		var tween = create_tween()
		tween.tween_property(level_label, "scale", Vector2(1.2, 1.2), 0.2)
		tween.tween_property(level_label, "scale", Vector2(1.0, 1.0), 0.2)

# Очистка при удалении узла
func _exit_tree():
	_cleanup_connections()
