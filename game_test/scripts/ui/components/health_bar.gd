extends ColorRect

class_name HealthBar

@onready var health_text = $HealthText

var max_value: int = 100
var current_value: int = 100

func _ready():
	update_display()

func update_values(current: int, max_val: int):
	current_value = current
	max_value = max_val
	
	# Вычисляем ширину (0-1)
	var ratio = float(current_value) / max_value if max_value > 0 else 0.0
	size.x = 200 * ratio
	
	# Обновляем цвет в зависимости от процента
	_update_color(ratio)
	
	# Обновляем текст
	health_text.text = str(current_value) + "/" + str(max_value)
	
	# Анимация изменения
	_animate_change()

func _update_color(ratio: float):
	if ratio > 0.6:
		color = Color("#2ecc71")  # Зеленый
	elif ratio > 0.3:
		color = Color("#f39c12")  # Оранжевый
	else:
		color = Color("#e74c3c")  # Красный

func _animate_change():
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.05, 1.0), 0.1)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)

func update_display():
	update_values(current_value, max_value)
