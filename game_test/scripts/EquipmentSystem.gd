extends Node

class_name EquipmentSystem

# Сигналы
signal equipment_updated()
signal item_equipped(item_data: Dictionary, slot: int)
signal item_unequipped(item_data: Dictionary, slot: int)

# Текущая экипировка
var equipment: Dictionary = {}

# Типы экипировки (совместимо с BottomPanel и InventorySystem)
enum EquipmentType {
	HELMET,      # Шлем
	CHEST,       # Нагрудник
	GLOVES,      # Перчатки
	BOOTS,       # Ботинки
	WEAPON,      # Оружие
	SHIELD,      # Щит
	RING,        # Кольцо
	AMULET       # Амулет
}

func _ready():
	print("🛡️ EquipmentSystem: Инициализация...")
	# Инициализируем пустые слоты
	_initialize_empty_slots()

func _initialize_empty_slots():
	"""Инициализировать все слоты экипировки как пустые"""
	for i in range(8):
		equipment[i] = null

func equip_item(item_data: Dictionary) -> bool:
	"""Надеть предмет из инвентаря"""
	
	# Проверяем, что предмет - экипировка
	if not "equipment_type" in item_data:
		print("⚠️ Этот предмет нельзя экипировать")
		return false
	
	var eq_type = item_data["equipment_type"]
	
	# Проверяем корректность типа экипировки
	if eq_type < 0 or eq_type >= 8:
		print("⚠️ Неверный тип экипировки:", eq_type)
		return false
	
	# Проверяем, не занят ли уже этот слот
	if equipment[eq_type] != null:
		print("⚠️ Слот экипировки уже занят")
		return false
	
	# Экипируем предмет
	equipment[eq_type] = item_data.duplicate()  # Копируем данные
	equipment[eq_type]["equipped"] = true
	
	print("✅ Предмет экипирован:", item_data["name"], "в слот", _get_equipment_slot_name(eq_type))
	
	item_equipped.emit(item_data, eq_type)
	equipment_updated.emit()
	
	return true

func unequip_item(eq_type: int) -> bool:
	"""Снять предмет с экипировки"""
	
	# Проверяем корректность типа экипировки
	if eq_type < 0 or eq_type >= 8:
		print("⚠️ Неверный тип экипировки:", eq_type)
		return false
	
	# Проверяем, есть ли что снимать
	if equipment[eq_type] == null:
		print("⚠️ Слот экипировки пуст")
		return false
	
	var item_data = equipment[eq_type]
	equipment[eq_type] = null
	
	print("✅ Предмет снят:", item_data["name"], "из слота", _get_equipment_slot_name(eq_type))
	
	item_unequipped.emit(item_data, eq_type)
	equipment_updated.emit()
	
	return true

func get_current_equipment() -> Dictionary:
	"""Получить текущую экипировку (копию)"""
	return equipment.duplicate()

func get_equipped_item(eq_type: int) -> Dictionary:
	"""Получить предмет в указанном слоте экипировки"""
	return equipment.get(eq_type, {})

func is_slot_occupied(eq_type: int) -> bool:
	"""Проверить, занят ли слот экипировки"""
	return equipment.get(eq_type) != null

func get_total_stats() -> Dictionary:
	"""Получить сумму всех бонусов от экипировки"""
	var total_stats = {
		"attack": 0,
		"defense": 0,
		"health": 0,
		"mana": 0,
		"crit_chance": 0,
		"crit_damage": 0
	}
	
	for eq_type in equipment:
		var item = equipment[eq_type]
		if item:
			# Добавляем базовые статы
			var stats = item.get("stats", {})
			for stat in stats:
				if stat in total_stats:
					total_stats[stat] += stats[stat]
				else:
					total_stats[stat] = stats[stat]
			
			# Добавляем бонусы от улучшения
			var stats_bonus = item.get("stats_bonus", {})
			for stat in stats_bonus:
				if stat in total_stats:
					total_stats[stat] += stats_bonus[stat]
				else:
					total_stats[stat] = stats_bonus[stat]
	
	return total_stats

func get_equipment_bonus(stat_name: String) -> int:
	"""Получить бонус к конкретной характеристике от всей экипировки"""
	var bonus = 0
	
	for eq_type in equipment:
		var item = equipment[eq_type]
		if item:
			# Базовые статы
			var stats = item.get("stats", {})
			if stat_name in stats:
				bonus += stats[stat_name]
			
			# Бонусы от улучшения
			var stats_bonus = item.get("stats_bonus", {})
			if stat_name in stats_bonus:
				bonus += stats_bonus[stat_name]
	
	return bonus

func _get_equipment_slot_name(eq_type: int) -> String:
	"""Получить название слота экипировки"""
	match eq_type:
		EquipmentType.HELMET:
			return "Шлем"
		EquipmentType.CHEST:
			return "Нагрудник"
		EquipmentType.GLOVES:
			return "Перчатки"
		EquipmentType.BOOTS:
			return "Ботинки"
		EquipmentType.WEAPON:
			return "Оружие"
		EquipmentType.SHIELD:
			return "Щит"
		EquipmentType.RING:
			return "Кольцо"
		EquipmentType.AMULET:
			return "Амулет"
		_:
			return "Неизвестный слот"

func print_equipment():
	"""Вывести текущую экипировку в консоль"""
	print("=== ЭКИПИРОВКА ===")
	
	var has_equipment = false
	for i in range(8):
		var item = equipment[i]
		if item:
			has_equipment = true
			var slot_name = _get_equipment_slot_name(i)
			var upgrade_text = " +" + str(item.get("upgrade_level", 0)) if item.get("upgrade_level", 0) > 0 else ""
			print("  [", slot_name, "]", item["name"], upgrade_text)
	
	if not has_equipment:
		print("  (пусто)")
	
	# Выводим общие бонусы
	var total_stats = get_total_stats()
	if total_stats.size() > 0:
		print("\nОбщие бонусы:")
		for stat in total_stats:
			if total_stats[stat] > 0:
				print("  ", stat, ": +", total_stats[stat])
