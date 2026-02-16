class_name ItemBase
extends Area3D

# Типы предметов
enum ItemType { CONSUMABLE, EQUIPMENT, MATERIAL, QUEST }
enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }

# Свойства предмета
@export var item_name: String = "Предмет"
@export var item_type: ItemType = ItemType.CONSUMABLE
@export var rarity: Rarity = Rarity.COMMON
@export var item_icon: Texture2D
@export var item_description: String = "Описание предмета"
@export var value: int = 1  # Стоимость
@export var stackable: bool = true
@export var max_stack: int = 99

# Анимация
@onready var animation_player = $AnimationPlayer

var is_pickable: bool = true

func _ready():
	# Запускаем анимацию парения
	if animation_player:
		animation_player.play("float")
	
	# Подписываемся на сигналы
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D):
	if not is_pickable:
		return
	
	# Проверяем, что это герой
	if body.is_in_group("hero"):
		_pickup(body)

func _pickup(picker: Node3D):
	if not is_pickable:
		return
	
	is_pickable = false
	
	# Уведомляем систему инвентаря
	if picker.has_method("pickup_item"):
		var picked = picker.pickup_item(self)
		if picked:
			_on_picked_up(picker)
	else:
		print("⚠️ У персонажа нет метода pickup_item")
		is_pickable = true

func _on_picked_up(picker: Node3D):
	# Визуальные эффекты при подборе
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ZERO, 0.3)
	tween.tween_callback(queue_free)
	
	print("🎁 Подобран предмет:", item_name)

# Метод для использования предмета (переопределяется в дочерних классах)
func use_item(user: Node3D) -> bool:
	print("🔄 Использование предмета:", item_name)
	return false

# Метод для получения данных предмета
func get_item_data() -> Dictionary:
	return {
		"name": item_name,
		"type": item_type,
		"rarity": rarity,
		"icon": item_icon,
		"description": item_description,
		"value": value,
		"stackable": stackable,
		"max_stack": max_stack
	}

# Получить цвет редкости
func get_rarity_color() -> Color:
	match rarity:
		Rarity.COMMON:
			return Color(0.8, 0.8, 0.8)  # Серый
		Rarity.UNCOMMON:
			return Color(0.2, 0.8, 0.2)  # Зеленый
		Rarity.RARE:
			return Color(0.2, 0.4, 0.9)  # Синий
		Rarity.EPIC:
			return Color(0.7, 0.2, 0.9)  # Фиолетовый
		Rarity.LEGENDARY:
			return Color(1.0, 0.5, 0.0)  # Оранжевый
		_:
			return Color.WHITE
