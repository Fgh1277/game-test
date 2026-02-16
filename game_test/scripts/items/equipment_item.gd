class_name EquipmentItem
extends ItemBase

# Типы экипировки
enum EquipmentType { 
	WEAPON = 0,
	ARMOR = 1, 
	HELMET = 2, 
	GLOVES = 3, 
	BOOTS = 4, 
	RING = 5, 
	AMULET = 6 
}

@export var equipment_type: EquipmentType = EquipmentType.WEAPON
@export var attack_bonus: int = 5
@export var defense_bonus: int = 0
@export var health_bonus: int = 0
@export var mana_bonus: int = 0
@export var required_level: int = 1

func _ready():
	super._ready()
	item_type = ItemType.EQUIPMENT

func use_item(user: Node3D) -> bool:
	# Для экипировки "использование" = экипировать
	if user and user.has_method("equip_item"):
		return user.equip_item(self)
	return false

func get_item_data() -> Dictionary:
	var data = super.get_item_data()
	data["equipment_type"] = equipment_type
	data["attack_bonus"] = attack_bonus
	data["defense_bonus"] = defense_bonus
	data["health_bonus"] = health_bonus
	data["mana_bonus"] = mana_bonus
	data["required_level"] = required_level
	return data

func get_equipment_stats() -> Dictionary:
	return {
		"attack": attack_bonus,
		"defense": defense_bonus,
		"health": health_bonus,
		"mana": mana_bonus
	}
