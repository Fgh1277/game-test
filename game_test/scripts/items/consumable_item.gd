class_name ConsumableItem
extends ItemBase

@export var heal_amount: int = 50
@export var mana_restore: int = 0
@export var effect_duration: float = 0.0

func _ready():
	super._ready()
	item_type = ItemType.CONSUMABLE

func use_item(user: Node3D) -> bool:
	if not user or not user.has_method("get_health"):
		return false
	
	print("💊 Использовано зелье здоровья:", item_name)
	
	# Лечение
	if heal_amount > 0 and user.has_method("heal"):
		user.heal(heal_amount)
		print("❤️ Восстановлено здоровья:", heal_amount)
	
	# Восстановление маны
	if mana_restore > 0 and user.has_method("restore_mana"):
		if user.has_method("use_mana"):  # Проверяем что это герой
			# Для героя используем метод restore_mana
			user.restore_mana(mana_restore)
		print("🔵 Восстановлено маны:", mana_restore)
	
	return true

func get_item_data() -> Dictionary:
	var data = super.get_item_data()
	data["heal_amount"] = heal_amount
	data["mana_restore"] = mana_restore
	data["effect_duration"] = effect_duration
	return data
