extends Button  # Обычный Button, а не TextureButton!

class_name InventorySlot

signal slot_clicked(slot_index: int, button_index: int)

@export var slot_index: int = 0
@onready var item_icon = $HBoxContainer/ItemIcon  # Это TextureRect
@onready var count_label = $HBoxContainer/CountLabel  # Это Label

func _ready():
	# Настраиваем базовый стиль
	var normal_style = StyleBoxFlat.new()
	normal_style.bg_color = Color(0.1, 0.1, 0.1, 0.8)
	
	# Устанавливаем границы для всех сторон (Godot 4)
	normal_style.border_width_left = 2
	normal_style.border_width_right = 2
	normal_style.border_width_top = 2
	normal_style.border_width_bottom = 2
	
	normal_style.border_color = Color(0.3, 0.3, 0.3)
	add_theme_stylebox_override("normal", normal_style)
	
	# Стиль при наведении
	var hover_style = normal_style.duplicate()
	hover_style.bg_color = Color(0.15, 0.15, 0.15, 0.9)
	add_theme_stylebox_override("hover", hover_style)
	
	# Стиль при нажатии
	var pressed_style = normal_style.duplicate()
	pressed_style.bg_color = Color(0.05, 0.05, 0.05, 0.9)
	add_theme_stylebox_override("pressed", pressed_style)
	
	# Подписываемся на события
	gui_input.connect(_on_gui_input)
	
	# Инициализируем как пустой слот
	set_empty()

func set_empty():
	# Очищаем ТОЛЬКО TextureRect, не саму кнопку!
	if item_icon:
		item_icon.texture = null
		item_icon.visible = false
	
	if count_label:
		count_label.text = ""
		count_label.visible = false
	
	tooltip_text = "Пустой слот " + str(slot_index + 1)
	
	# Сбрасываем цвет рамки
	var stylebox = get_theme_stylebox("normal").duplicate()
	stylebox.border_color = Color(0.3, 0.3, 0.3)
	add_theme_stylebox_override("normal", stylebox)

func set_item(item_name: String, icon: Texture2D, count: int, rarity: int):
	# Устанавливаем иконку в TextureRect
	if item_icon:
		item_icon.texture = icon
		item_icon.visible = (icon != null)
	
	# Устанавливаем количество
	if count_label:
		if count > 1:
			count_label.text = str(count)
			count_label.visible = true
		else:
			count_label.visible = false
	
	# Меняем цвет рамки по редкости
	var stylebox = get_theme_stylebox("normal").duplicate()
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
	
	add_theme_stylebox_override("normal", stylebox)
	
	# Также обновляем стили для hover и pressed
	var hover_style = stylebox.duplicate()
	hover_style.bg_color = Color(0.15, 0.15, 0.15, 0.9)
	add_theme_stylebox_override("hover", hover_style)
	
	var pressed_style = stylebox.duplicate()
	pressed_style.bg_color = Color(0.05, 0.05, 0.05, 0.9)
	add_theme_stylebox_override("pressed", pressed_style)
	
	tooltip_text = item_name

func _on_gui_input(event):
	if event is InputEventMouseButton and event.pressed:
		slot_clicked.emit(slot_index, event.button_index)
