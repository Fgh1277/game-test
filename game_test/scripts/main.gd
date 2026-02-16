extends Node3D

@onready var hero = $hero
@onready var monster = $Monster
@onready var hero_ui = $CanvasLayer/HeroUI

func _ready():
	print("🎮 Игра запущена!")
	
	# Устанавливаем героя в UI
	if hero_ui and hero:
		hero_ui.set_hero(hero)
	
	# Проверяем наличие BottomPanel
	var bottom_panel = $CanvasLayer.get_node_or_null("BottomPanel")
	if bottom_panel and hero:
		bottom_panel.set_hero(hero)
	
	# Подписываемся на сигналы
	if hero:
		hero.hero_died.connect(_on_hero_died)
		hero.hero_took_damage.connect(_on_hero_took_damage)
	
	if monster:
		# Подписываемся на сигнал с параметрами
		monster.enemy_died_with_rewards.connect(_on_monster_died)
		
	_force_monster_detection()

func _force_monster_detection():
	if monster and hero:
	# 1. Проверяем зоны
		print("=== FORCE DETECTION DEBUG ===")
		print("Monster position: ", monster.global_position)
		print("Hero position: ", hero.global_position)

	# 2. Принудительно ставим цель
		monster.target = hero
		monster.current_state = monster.State.CHASING
		print("💥 Монстру принудительно установлена цель!")
func _on_hero_died():
	print("💀 ГЕРОЙ УМЕР! Игра окончена")

func _on_hero_took_damage(damage: int):
	print("❤️‍🩹 Герой получил урон:", damage)

func _on_monster_died(exp_reward: int, gold_reward: int):
	print("🎉 Монстр убит! Опыт: " + str(exp_reward) + ", Золото: " + str(gold_reward))
	
	# Даем опыт герою
	if hero and hero.has_method("add_experience"):
		hero.add_experience(exp_reward)
		
				
func _input(event):
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_F9:
				# Тест экипировки
				_test_equipment_system()
			KEY_F8:
				# Тест инвентаря
				_test_inventory_system()
			KEY_F12:
				# Тест инвентаря
				if hero and hero.inventory_system:
					hero.inventory_system.print_inventory()
			
			KEY_F11:
				# Добавить золото
				if hero and hero.inventory_system:
					hero.inventory_system.add_gold(100)
			
			KEY_F10:
				# Добавить тестовый предмет
				if hero and hero.inventory_system:
					var item = hero.inventory_system.create_item(
						"Тестовый меч", 
						"Меч для тестирования", 
						hero.inventory_system.ItemType.EQUIPMENT,
						{"attack": 15},
						hero.inventory_system.EquipmentType.WEAPON
					)
					hero.inventory_system.add_item(item)

func _test_equipment_system():
	if hero and hero.has_node("EquipmentSystem"):
		var eq_system = hero.get_node("EquipmentSystem")
		eq_system.print_equipment()

func _test_inventory_system():
	if hero and hero.has_node("InventorySystem"):
		var inv_system = hero.get_node("InventorySystem")
		inv_system.print_inventory()
