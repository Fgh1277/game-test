extends CharacterBody3D
## Монстр: преследует героя и атакует в ближнем бою.

@export var max_hp: float = 50.0
@export var attack_damage: float = 10.0
@export var attack_range: float = 1.5
@export var chase_range: float = 15.0
@export var move_speed: float = 4.0
@export var attack_cooldown: float = 1.0

var hp: float
var _hero: Node3D
var _attack_timer: float = 0.0
var _hp_bar_fill: MeshInstance3D
var _hp_bar: Node3D

func _ready() -> void:
	_hp_bar = get_node_or_null("HpBar")
	_hp_bar_fill = get_node_or_null("HpBar/HpBarFill")
	hp = max_hp
	add_to_group("enemy")
	_hero = get_tree().get_first_node_in_group("hero")
	if not _hero:
		call_deferred("_find_hero")

func _find_hero() -> void:
	_hero = get_tree().get_first_node_in_group("hero")

func _process(_delta: float) -> void:
	_update_hp_bar()

func _update_hp_bar() -> void:
	if not _hp_bar_fill:
		return
	var ratio: float = clampf(hp / max_hp, 0.0, 1.0)
	_hp_bar_fill.scale.x = ratio
	_hp_bar_fill.position.x = -0.5 + ratio * 0.5
	# Поворачиваем к камере
	var camera := get_viewport().get_camera_3d()
	if camera:
		_hp_bar.look_at(camera.global_position, Vector3.UP)

func _physics_process(delta: float) -> void:
	_attack_timer -= delta
	if not is_instance_valid(_hero):
		_find_hero()
		velocity = Vector3.ZERO
		move_and_slide()
		return

	var to_hero: Vector3 = _hero.global_position - global_position
	to_hero.y = 0
	var dist := to_hero.length()

	if dist < attack_range and _attack_timer <= 0:
		# Атака
		_attack_timer = attack_cooldown
		if _hero.has_method("take_damage"):
			_hero.take_damage(attack_damage)
		velocity = Vector3.ZERO
	elif dist < chase_range:
		# Преследование
		to_hero = to_hero.normalized()
		velocity.x = to_hero.x * move_speed
		velocity.z = to_hero.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0, move_speed)
		velocity.z = move_toward(velocity.z, 0, move_speed)

	velocity.y -= 20.0 * delta
	move_and_slide()

func take_damage(amount: float) -> void:
	hp -= amount
	if hp <= 0:
		queue_free()
