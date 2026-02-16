extends CanvasLayer  # Наследуемся от CanvasLayer!

class_name InventoryUI

# Ссылки на узлы
@onready var main_panel = $MainPanel
@onready var inventory_grid = $MainPanel/InventoryGrid
@onready var gold_label = $MainPanel/GoldLabel
@onready var close_button = $MainPanel/CloseButton

# Префаб для ячейки инвентаря
@export var slot_scene: PackedScene

var hero: Hero = null
var inventory_slots: Array = []
var is_visible: bool = false

func _ready():
	# Скрываем панель при запуске
	main_panel.visible = false
	visible = true  # CanvasLayer видим, но панель скрыта
	
	# Находим героя
	hero = get_tree().get_first_node_in_group("hero")
	
	if hero:
		# Подписываемся на инвентарь
		var inventory_system = hero.get_node("InventorySystem")
		if inventory_system:
			inventory_system.inventory_updated.connect(_update_inventory)
		
		# Создаем слоты
		_create_slots()
		_update_inventory()
	else:
		print("⚠️ InventoryUI: Герой не найден")
		# Пробуем найти позже
		await get_tree().create_timer(1.0).timeout
		hero = get_tree().get_first_node_in_group("hero")
		if hero:
			var inventory_system = hero.get_node("InventorySystem")
			if inventory_system:
				inventory_system.inventory_updated.connect(_update_inventory)
			_create_slots()
			_update_inventory()
	
	# Подписываемся на кнопку закрытия
	close_button.pressed.connect(_toggle_visibility)
	
	print("🎒 InventoryUI инициализирован")

func _create_slots():
	# Очищаем старые слоты
	for child in inventory_grid.get_children():
		child.queue_free()
	
	inventory_slots.clear()
	
	if not hero:
		print("⚠️ Не могу создать слоты: герой не найден")
		return
	
	var inventory_system = hero.get_node("InventorySystem")
	if not inventory_system:
		print("⚠️ Не могу создать слоты: система инвентаря не найдена")
		return
	
	# Проверяем, есть ли префаб слота
	var slot_instance_template = null
	if slot_scene:
		slot_instance_template = slot_scene
	else:
		# Создаем простой слот на лету
		print("ℹ️ Slot scene не установлен, создаю простые слоты")
	
	# Создаем слоты
	for i in range(inventory_system.max_slots):
		var slot_instance = null
		
		if slot_instance_template:
			# Используем префаб
			slot_instance = slot_instance_template.instantiate()
			inventory_grid.add_child(slot_instance)
			
			# Настраиваем слот
			slot_instance.custom_minimum_size = Vector2(64, 64)
			
			# Устанавливаем индекс слота
			if slot_instance.has_method("set_slot_index"):
				slot_instance.set_slot_index(i)
			else:
				slot_instance.slot_index = i
			
			# Подписываемся на клик
			if slot_instance.has_signal("slot_clicked"):
				slot_instance.slot_clicked.connect(_on_slot_clicked.bind(i))
		else:
			# Создаем простую кнопку
			slot_instance = _create_simple_slot(i)
			inventory_grid.add_child(slot_instance)
		
		inventory_slots.append(slot_instance)
	
	print("✅ Создано слотов:", inventory_system.max_slots)

func _create_simple_slot(slot_index: int) -> Button:
	# Создаем простую кнопку для слота
	var button = Button.new()
	button.custom_minimum_size = Vector2(64, 64)
	button.name = "Slot_" + str(slot_index)
	
	# Настраиваем внешний вид
	var stylebox = StyleBoxFlat.new()
	stylebox.bg_color = Color(0.1, 0.1, 0.1, 0.8)
	
	# Устанавливаем границы для всех сторон (Godot 4)
	stylebox.border_width_left = 2
	stylebox.border_width_right = 2
	stylebox.border_width_top = 2
	stylebox.border_width_bottom = 2
	
	stylebox.border_color = Color(0.3, 0.3, 0.3)
	button.add_theme_stylebox_override("normal", stylebox)
	
	var hover_stylebox = stylebox.duplicate()
	hover_stylebox.bg_color = Color(0.15, 0.15, 0.15, 0.9)
	button.add_theme_stylebox_override("hover", hover_stylebox)
	
	var pressed_stylebox = stylebox.duplicate()
	pressed_stylebox.bg_color = Color(0.05, 0.05, 0.05, 0.9)
	button.add_theme_stylebox_override("pressed", pressed_stylebox)
	
	# Контейнер для содержимого
	var container = HBoxContainer.new()
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.add_child(container)
	
	# Текстура предмета
	var texture_rect = TextureRect.new()
	texture_rect.name = "ItemIcon"
	texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texture_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	texture_rect.visible = false
	container.add_child(texture_rect)
	
	# Метка количества
	var count_label = Label.new()
	count_label.name = "CountLabel"
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	count_label.add_theme_font_size_override("font_size", 10)
	count_label.add_theme_color_override("font_color", Color.WHITE)
	count_label.add_theme_constant_override("outline_size", 1)
	count_label.add_theme_color_override("font_outline_color", Color.BLACK)
	count_label.visible = false
	container.add_child(count_label)
	
	# Сохраняем индекс слота
	button.slot_index = slot_index
	
	# Подписываемся на клик
	button.pressed.connect(_on_simple_slot_clicked.bind(slot_index))
	
	return button

func _update_inventory():
	if not hero:
		print("⚠️ Не могу обновить инвентарь: герой не найден")
		return
	
	var inventory_system = hero.get_node("InventorySystem")
	if not inventory_system:
		print("⚠️ Не могу обновить инвентарь: система инвентаря не найдена")
		return
	
	# Обновляем золото
	gold_label.text = "Золото: " + str(inventory_system.gold)
	
	# Обновляем слоты
	for i in range(min(inventory_system.max_slots, inventory_slots.size())):
		var slot_ui = inventory_slots[i]
		var item_data = inventory_system.get_item(i)
		
		if item_data.is_empty():
			# Пустой слот
			_set_slot_empty(slot_ui, i)
		else:
			# Заполненный слот
			_set_slot_item(slot_ui, item_data)

func _set_slot_empty(slot_ui: Control, slot_index: int):
	# Очищаем слот
	var texture_rect = slot_ui.get_node_or_null("ItemIcon")
	if texture_rect:
		texture_rect.texture = null
		texture_rect.visible = false
	
	var count_label = slot_ui.get_node_or_null("CountLabel")
	if count_label:
		count_label.text = ""
		count_label.visible = false
	
	# Убираем tooltip
	slot_ui.tooltip_text = "Слот " + str(slot_index + 1) + " (пусто)"
	
	# Сбрасываем цвет рамки для простых кнопок
	if slot_ui is Button:
		var stylebox = slot_ui.get_theme_stylebox("normal").duplicate()
		stylebox.border_color = Color(0.3, 0.3, 0.3)
		slot_ui.add_theme_stylebox_override("normal", stylebox)

func _set_slot_item(slot_ui: Control, item_data: Dictionary):
	# Устанавливаем предмет в слот
	var texture_rect = slot_ui.get_node_or_null("ItemIcon")
	if texture_rect:
		var icon = item_data.get("icon", null)
		if icon:
			texture_rect.texture = icon
			texture_rect.visible = true
		else:
			# Заглушка для отсутствующей иконки
			texture_rect.visible = false
	
	var count_label = slot_ui.get_node_or_null("CountLabel")
	if count_label:
		var item_count = item_data.get("count", 1)
		if item_count > 1:
			count_label.text = str(item_count)
			count_label.visible = true
		else:
			count_label.visible = false
	
	# Устанавливаем цвет рамки по редкости
	var rarity = item_data.get("rarity", 0)
	if slot_ui is Button:
		var stylebox = slot_ui.get_theme_stylebox("normal").duplicate()
		
		match rarity:
			1:  # UNCOMMON
				stylebox.border_color = Color(0.2, 0.8, 0.2)
			2:  # RARE
				stylebox.border_color = Color(0.2, 0.4, 0.9)
			3:  # EPIC
				stylebox.border_color = Color(0.7, 0.2, 0.9)
			4:  # LEGENDARY
				stylebox.border_color = Color(1.0, 0.5, 0.0)
			_:  # COMMON
				stylebox.border_color = Color(0.8, 0.8, 0.8)
		
		slot_ui.add_theme_stylebox_override("normal", stylebox)
	
	# Устанавливаем tooltip
	var item_name = item_data.get("name", "Неизвестный предмет")
	var description = item_data.get("description", "Нет описания")
	var rarity_text = ["Обычный", "Необычный", "Редкий", "Эпический", "Легендарный"]
	slot_ui.tooltip_text = item_name + " [" + rarity_text[clamp(rarity, 0, 4)] + "]\n" + description

func _on_slot_clicked(slot_index: int, button_index: int):
	_handle_slot_click(slot_index, button_index)

func _on_simple_slot_clicked(slot_index: int):
	# Для простых кнопок - ЛКМ
	_handle_slot_click(slot_index, 1)

func _handle_slot_click(slot_index: int, button_index: int):
	if not hero:
		print("⚠️ Не могу обработать клик: герой не найден")
		return
	
	match button_index:
		1:  # ЛКМ - использовать
			print("🎯 Использовать предмет из слота", slot_index)
			hero.use_item_from_inventory(slot_index)
		2:  # ПКМ - информация
			print("ℹ️ Информация о предмете в слоте", slot_index)
			_show_item_info(slot_index)
		3:  # Средняя кнопка - выбросить
			print("🗑️ Выбросить предмет из слота", slot_index)
			_drop_item(slot_index)
		_:
			print("🔘 Кнопка", button_index, "на слоте", slot_index)

func _show_item_info(slot_index: int):
	var inventory_system = hero.get_node("InventorySystem")
	if not inventory_system:
		return
	
	var item_data = inventory_system.get_item(slot_index)
	if item_data.is_empty():
		print("📭 Слот", slot_index, "пустой")
		return
	
	print("📋 Информация о предмете в слоте", slot_index + 1, ":")
	print("   Название:", item_data["name"])
	print("   Описание:", item_data.get("description", "Нет описания"))
	print("   Редкость:", item_data.get("rarity", 0))
	print("   Количество:", item_data.get("count", 1))

func _drop_item(slot_index: int):
	var inventory_system = hero.get_node("InventorySystem")
	if not inventory_system:
		return
	
	var item_data = inventory_system.get_item(slot_index)
	if item_data.is_empty():
		print("📭 Слот", slot_index, "пустой, нечего выбрасывать")
		return
	
	print("🗑️ Выбросить предмет:", item_data["name"], "из слота", slot_index)
	# Здесь можно добавить подтверждение и создание предмета в мире
	# Пока просто удаляем
	inventory_system.remove_item(slot_index, 1)

func _toggle_visibility():
	is_visible = !is_visible
	main_panel.visible = is_visible
	
	# Пауза игры при открытом инвентаре
	get_tree().paused = is_visible
	
	if is_visible:
		print("🎒 Открыт инвентарь")
		_update_inventory()  # Обновляем при открытии
	else:
		print("🎒 Закрыт инвентарь")

func _input(event):
	# Открытие/закрытие инвентаря по I или Tab
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_I, KEY_TAB:
				if not event.is_echo():  # Игнорируем автоповтор
					_toggle_visibility()
					get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				if is_visible:  # ESC закрывает инвентарь
					_toggle_visibility()
					get_viewport().set_input_as_handled()

# Дополнительные методы для обновления UI
func force_update():
	"""Принудительное обновление UI"""
	if hero:
		_update_inventory()
		print("🔄 InventoryUI принудительно обновлен")

func set_hero(new_hero: Hero):
	"""Установить нового героя для UI"""
	if hero != new_hero:
		hero = new_hero
		if hero:
			_create_slots()
			_update_inventory()
			print("🎯 InventoryUI переключен на нового героя")
