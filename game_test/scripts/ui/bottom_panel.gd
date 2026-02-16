extends CanvasLayer

class_name BottomPanel

# ТОЛЬКО самые необходимые ссылки
@onready var main_container = $BottomContainer
@onready var inventory_slots_container = $BottomContainer/HBoxContainer/LeftPanel/InventorySlots
@onready var gold_label = $BottomContainer/HBoxContainer/RightPanel/GoldPanel/GoldLabel
@onready var inventory_button = $BottomContainer/HBoxContainer/RightPanel/InventoryButtonPanel/InventoryButton

# Ссылки
var hero = null
var inventory_system = null

# 9 слотов
var inventory_slots: Array = []

func _ready():
	print("🔄 BottomPanel: Запуск...")
	
	# Ждем и находим героя
	await get_tree().process_frame
	hero = get_tree().get_first_node_in_group("hero")
	
	if hero:
		print("✅ Герой найден")
		_setup_inventory_system()
		_setup_inventory_slots()
		_update_gold()
	else:
		print("⚠️ Герой не найден, пробую через 1 секунду")
		await get_tree().create_timer(1.0).timeout
		hero = get_tree().get_first_node_in_group("hero")
		if hero:
			_setup_inventory_system()
			_setup_inventory_slots()
			_update_gold()
	
	# Кнопка инвентаря
	if inventory_button:
		inventory_button.pressed.connect(_on_inventory_button_pressed)
		inventory_button.text = "👜 ИНВ."

func _setup_inventory_system():
	"""Найти InventorySystem"""
	if hero:
		inventory_system = hero.get_node_or_null("InventorySystem")
		if inventory_system:
			print("✅ InventorySystem найден")
			# Подписываемся ТОЛЬКО если сигнал есть
			if inventory_system.has_signal("inventory_updated"):
				inventory_system.inventory_updated.connect(_update_inventory)
			if inventory_system.has_signal("gold_changed"):
				inventory_system.gold_changed.connect(_update_gold)
		else:
			print("❌ InventorySystem не найден!")

func _setup_inventory_slots():
	"""Создать 9 простых слотов"""
	# Очищаем
	for child in inventory_slots_container.get_children():
		child.queue_free()
	
	inventory_slots.clear()
	
	# Сетка 3x3
	var grid = GridContainer.new()
	grid.columns = 3
	grid.custom_minimum_size = Vector2(180, 180)
	
	for i in range(9):
		var button = Button.new()
		button.name = "Slot_" + str(i)
		button.custom_minimum_size = Vector2(50, 50)
		button.text = str(i + 1)
		button.tooltip_text = "Слот " + str(i + 1)
		
		# Простой стиль
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.1, 0.1, 0.15, 0.8)
		style.border_color = Color(0.3, 0.3, 0.4)
		style.border_width_left = 1
		style.border_width_top = 1
		style.border_width_right = 1
		style.border_width_bottom = 1
		button.add_theme_stylebox_override("normal", style)
		
		button.pressed.connect(_on_slot_clicked.bind(i))
		
		grid.add_child(button)
		inventory_slots.append(button)
	
	inventory_slots_container.add_child(grid)
	
	# Обновляем слоты
	_update_inventory()

func _update_inventory():
	"""Обновить отображение слотов"""
	if not inventory_system:
		print("⚠️ Не могу обновить: нет InventorySystem")
		return
	
	var inventory_data = inventory_system.get_inventory_data()
	var items = inventory_data.get("items", {})
	
	# Сбрасываем все слоты
	for i in range(9):
		var button = inventory_slots[i] if i < inventory_slots.size() else null
		if button:
			button.text = str(i + 1)
			button.tooltip_text = "Слот " + str(i + 1) + " (пусто)"
	
	# Заполняем занятые
	for slot_index in items:
		if slot_index < 9:
			var button = inventory_slots[slot_index]
			var item = items[slot_index]
			var name = item.get("name", "Предмет")
			
			# Первая буква названия
			if name.length() > 0:
				button.text = name.substr(0, 1)
			
			button.tooltip_text = name
			
			# Цвет для предметов
			var style = button.get_theme_stylebox("normal").duplicate()
			style.border_color = Color(0.8, 0.8, 0.8)
			button.add_theme_stylebox_override("normal", style)

func _update_gold():
	"""Обновить отображение золота"""
	if inventory_system and inventory_system.has_method("get_gold"):
		var gold = inventory_system.get_gold()
		gold_label.text = "💰 " + str(gold)
	else:
		gold_label.text = "💰 0"

func _on_slot_clicked(slot_index: int):
	"""Клик по слоту"""
	print("🎯 Клик по слоту", slot_index)
	
	if inventory_system and inventory_system.has_method("use_item"):
		inventory_system.use_item(slot_index, hero)

func _on_inventory_button_pressed():
	print("🎒 Нажата кнопка инвентаря")
	# Пока просто сообщение
	# Позже откроем InventoryUI
	
	# Сигнал для других систем
	inventory_opened.emit()

# Простые сигналы
signal inventory_opened()
