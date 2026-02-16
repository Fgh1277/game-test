extends TextureRect

class_name Portrait

@onready var animation_player = $AnimationPlayer

# Текстуры для разных состояний
@export var idle_texture: Texture2D
@export var damaged_texture: Texture2D
@export var dead_texture: Texture2D

var is_dead: bool = false

func _ready():
	# Устанавливаем начальную текстуру
	if idle_texture:
		texture = idle_texture
	

func play_damage_animation():
	if is_dead:
		return
	
	# Мигание красным
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color(1, 0.5, 0.5, 0.8), 0.1)
	tween.tween_property(self, "modulate", Color.WHITE, 0.1)
	
	# Смена текстуры на поврежденную
	if damaged_texture:
		var original_texture = texture
		texture = damaged_texture
		await get_tree().create_timer(0.5).timeout
		if idle_texture and not is_dead:
			texture = idle_texture

func play_heal_animation():
	if is_dead:
		return
	
	# Мигание зеленым
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color(0.5, 1, 0.5, 0.8), 0.1)
	tween.tween_property(self, "modulate", Color.WHITE, 0.1)

func set_dead():
	is_dead = true
	if animation_player:
		animation_player.stop()
	
	if dead_texture:
		texture = dead_texture
	
	# Серый фильтр
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color(0.3, 0.3, 0.3, 0.7), 0.5)

func set_alive():
	is_dead = false
	if animation_player:
		animation_player.play("idle")
	
	if idle_texture:
		texture = idle_texture
	
	# Восстанавливаем цвет
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.5)
