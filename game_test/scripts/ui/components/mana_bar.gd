extends ColorRect

class_name ManaBar

@onready var mana_text = $ManaText

var max_value: int = 50
var current_value: int = 50

func _ready():
	update_display()

func update_values(current: int, max_val: int):
	current_value = current
	max_value = max_val
	
	# Вычисляем ширину
	var ratio = float(current_value) / max_value if max_value > 0 else 0.0
	size.x = 200 * ratio
	
	# Обновляем цвет в зависимости от процента
	_update_color(ratio)
	
	# Обновляем текст
	mana_text.text = str(current_value) + "/" + str(max_value)

func _update_color(ratio: float):
	if ratio > 0.3:
		color = Color("#3498db")  # Синий
	else:
		color = Color("#2980b9")  # Темно-синий

func update_display():
	update_values(current_value, max_value)
