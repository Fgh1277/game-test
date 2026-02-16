extends Node

class_name InventorySystem

# === СИГНАЛЫ ===
signal inventory_updated()  # Когда инвентарь изменился
signal gold_changed(new_amount: int)  # Когда изменилось золото
signal item_added(item_data: Dictionary, slot: int)  # Когда добавлен предмет
signal item_removed(slot: int)  # Когда удален предмет

# === ПЕРЕМЕННЫЕ ===
var gold: int = 0
var max_slots: int = 30
var items: Dictionary = {}  # {slot_index: item_data}

# === БАЗОВЫЕ МЕТОДЫ ===
func _ready():
	print("🎒 InventorySystem создан")
	# Добавляем немного золота для теста
	add_gold(1000)
	# Добавляем тестовые предметы
	_add_test_items()

func _add_test_items():
	"""Добавить тестовые предметы"""
	var test_items = [
		{"name": "Зелье здоровья", "description": "Восстанавливает 50 HP", "type": "consumable", "count": 3},
		{"name": "Зелье маны", "description": "Восстанавливает 30 MP", "type": "consumable", "count": 2},
		{"name": "Стальной меч", "description": "Простой меч", "type": "equipment", "attack": 10},
		{"name": "Кожаный доспех", "description": "Базовая защита", "type": "equipment", "defense": 5}
	]
	
	for item in test_items:
		add_item(item)

# === ЗОЛОТО ===
func add_gold(amount: int):
	gold += amount
	gold_changed.emit(gold)
	print("💰 +" + str(amount) + " золота. Всего: " + str(gold))

func remove_gold(amount: int) -> bool:
	if gold >= amount:
		gold -= amount
		gold_changed.emit(gold)
		print("💰 -" + str(amount) + " золота. Осталось: " + str(gold))
		return true
	return false

func get_gold() -> int:
	return gold

# === ПРЕДМЕТЫ ===
func add_item(item_data: Dictionary) -> bool:
	"""Добавить предмет в первый свободный слот"""
	for i in range(max_slots):
		if not i in items:
			items[i] = item_data
			print("✅ Предмет добавлен в слот", i, ":", item_data.get("name", "Предмет"))
			item_added.emit(item_data, i)
			inventory_updated.emit()
			return true
	print("⚠️ Нет свободных слотов!")
	return false

func remove_item(slot: int) -> bool:
	"""Удалить предмет из слота"""
	if slot in items:
		var item_name = items[slot].get("name", "Предмет")
		items.erase(slot)
		print("🗑️ Предмет удален из слота", slot, ":", item_name)
		item_removed.emit(slot)
		inventory_updated.emit()
		return true
	return false

func use_item(slot: int, user: Node = null) -> bool:
	"""Использовать предмет из слота"""
	if not slot in items:
		return false
	
	var item = items[slot]
	print("🎯 Использование предмета из слота", slot, ":", item.get("name", "Предмет"))
	
	# Простая логика использования
	if item.get("type") == "consumable":
		var count = item.get("count", 1)
		if count > 1:
			item["count"] = count - 1
			inventory_updated.emit()
		else:
			remove_item(slot)
		return true
	
	return false

# === ДАННЫЕ ДЛЯ UI ===
func get_inventory_data() -> Dictionary:
	"""Получить все данные инвентаря для UI"""
	return {
		"items": items,
		"max_slots": max_slots,
		"gold": gold,
		"used_slots": items.size(),
		"free_slots": max_slots - items.size()
	}

func get_item(slot: int) -> Dictionary:
	"""Получить предмет из конкретного слота"""
	return items.get(slot, {})

func is_slot_empty(slot: int) -> bool:
	"""Проверить, пуст ли слот"""
	return not slot in items

# === ДЛЯ ОТЛАДКИ ===
func print_inventory():
	"""Вывести инвентарь в консоль"""
	print("=== ИНВЕНТАРЬ ===")
	print("Золото:", gold)
	print("Занято слотов:", items.size(), "/", max_slots)
	
	for slot in items:
		var item = items[slot]
		var count_text = " x" + str(item.get("count", 1)) if item.get("count", 1) > 1 else ""
		print("  [", slot, "]", item.get("name", "Предмет"), count_text)
