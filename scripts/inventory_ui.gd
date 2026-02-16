extends PopupPanel
## Окно инвентаря: экипировка и рюкзак. Предметы — иконки, при наведении тултип (название, статы, описание).

@onready var equipment_grid: GridContainer = $MarginContainer/VBoxContainer/HBoxContainer/EquipmentSection/EquipmentGrid
@onready var backpack_grid: GridContainer = $MarginContainer/VBoxContainer/HBoxContainer/BackpackSection/BackpackGrid
@onready var close_btn: Button = $MarginContainer/VBoxContainer/CloseButton

const EQUIPMENT_SLOTS: Array[String] = ["weapon", "armor", "boots", "helmet", "gloves", "amulet"]
const EQUIPMENT_LABELS: Dictionary = {
	"weapon": "Оружие",
	"armor": "Броня",
	"boots": "Сапоги",
	"helmet": "Шлем",
	"gloves": "Перчатки",
	"amulet": "Амулет"
}
const BACKPACK_COLS: int = 6
const BACKPACK_ROWS: int = 4
const SLOT_SIZE_EQ: int = 56
const SLOT_SIZE_BP: int = 48

var _hero: Node = null
var _equipment_slot_nodes: Array[Panel] = []
var _backpack_slot_nodes: Array[Panel] = []
var _tooltip: PopupPanel = null
var _tooltip_label: RichTextLabel = null

func _ready() -> void:
	close_btn.pressed.connect(_on_close_pressed)
	_hero = get_tree().get_first_node_in_group("hero")
	_build_tooltip()
	_build_equipment_slots()
	_build_backpack_slots()


func _build_tooltip() -> void:
	_tooltip = PopupPanel.new()
	_tooltip.name = "ItemTooltip"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.12, 0.98)
	style.border_color = Color(0.45, 0.45, 0.6)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_right = 4
	style.corner_radius_bottom_left = 4
	_tooltip.add_theme_stylebox_override("panel", style)
	_tooltip_label = RichTextLabel.new()
	_tooltip_label.name = "TooltipLabel"
	_tooltip_label.bbcode_enabled = true
	_tooltip_label.fit_content = true
	_tooltip_label.custom_minimum_size = Vector2(240, 100)
	_tooltip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_label.add_theme_font_size_override("normal_font_size", 12)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.add_child(_tooltip_label)
	_tooltip.add_child(margin)
	add_child(_tooltip)


func _build_equipment_slots() -> void:
	for slot_name in EQUIPMENT_SLOTS:
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(SLOT_SIZE_EQ, SLOT_SIZE_EQ)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.add_theme_stylebox_override("panel", _get_slot_style_normal())
		slot.set_meta("slot_name", slot_name)
		slot.set_meta("slot_label", EQUIPMENT_LABELS.get(slot_name, slot_name))
		slot.mouse_entered.connect(_on_equipment_slot_mouse_entered.bind(slot))
		slot.mouse_exited.connect(_on_slot_mouse_exited.bind(slot))
		var icon := ColorRect.new()
		icon.name = "Icon"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.set_anchor(SIDE_LEFT, 0)
		icon.set_anchor(SIDE_TOP, 0)
		icon.set_anchor(SIDE_RIGHT, 1)
		icon.set_anchor(SIDE_BOTTOM, 1)
		icon.offset_left = 2
		icon.offset_top = 2
		icon.offset_right = -2
		icon.offset_bottom = -2
		icon.color = Color(0.25, 0.25, 0.32)
		slot.add_child(icon)
		equipment_grid.add_child(slot)
		_equipment_slot_nodes.append(slot)


func _build_backpack_slots() -> void:
	for i in BACKPACK_COLS * BACKPACK_ROWS:
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(SLOT_SIZE_BP, SLOT_SIZE_BP)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.add_theme_stylebox_override("panel", _get_slot_style_normal())
		slot.mouse_entered.connect(_on_backpack_slot_mouse_entered.bind(slot))
		slot.mouse_exited.connect(_on_slot_mouse_exited.bind(slot))
		var icon := ColorRect.new()
		icon.name = "Icon"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.set_anchor(SIDE_LEFT, 0)
		icon.set_anchor(SIDE_TOP, 0)
		icon.set_anchor(SIDE_RIGHT, 1)
		icon.set_anchor(SIDE_BOTTOM, 1)
		icon.offset_left = 2
		icon.offset_top = 2
		icon.offset_right = -2
		icon.offset_bottom = -2
		icon.color = Color(0.22, 0.22, 0.28)
		slot.add_child(icon)
		backpack_grid.add_child(slot)
		_backpack_slot_nodes.append(slot)


func _get_item_tooltip_bbcode(item: Variant, slot_label: String) -> String:
	if item == null:
		return "[b]%s[/b]\n(пусто)" % slot_label
	var lines: Array[String] = []
	lines.append("[b]%s[/b]" % item.get("name", "?"))
	lines.append("[color=#888]%s[/color]" % slot_label)
	# Статы
	var stats: Array[String] = []
	if item.get("strength_bonus", 0) > 0:
		stats.append("Сила +%d" % item.strength_bonus)
	if item.get("move_speed_bonus", 0.0) > 0.0:
		stats.append("Скорость +%.1f" % item.move_speed_bonus)
	if item.get("cooldown_max", 0.0) > 0.0:
		stats.append("Кулдаун %d сек" % int(item.cooldown_max))
	if stats.size() > 0:
		lines.append("[color=#6a9]%s[/color]" % ", ".join(stats))
	var desc: String = item.get("description", "")
	if desc != "":
		lines.append(desc)
	return "\n".join(lines)


func _on_equipment_slot_mouse_entered(slot: Panel) -> void:
	slot.add_theme_stylebox_override("panel", _get_slot_style_hover())
	var item = slot.get_meta("item")
	var slot_label: String = slot.get_meta("slot_label", "")
	_tooltip_label.text = _get_item_tooltip_bbcode(item, slot_label)
	_show_tooltip_near(slot, true)


func _on_backpack_slot_mouse_entered(slot: Panel) -> void:
	slot.add_theme_stylebox_override("panel", _get_slot_style_hover())
	var item = slot.get_meta("item")
	_tooltip_label.text = _get_item_tooltip_bbcode(item, "Рюкзак")
	_show_tooltip_near(slot, true)


func _get_slot_style_normal() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.18, 0.18, 0.25, 1)
	s.border_color = Color(0.35, 0.35, 0.5, 1)
	s.border_width_left = 1
	s.border_width_top = 1
	s.border_width_right = 1
	s.border_width_bottom = 1
	s.corner_radius_top_left = 4
	s.corner_radius_top_right = 4
	s.corner_radius_bottom_right = 4
	s.corner_radius_bottom_left = 4
	return s

func _get_slot_style_hover() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.26, 0.26, 0.36, 1)
	s.border_color = Color(0.5, 0.65, 0.95, 1)
	s.border_width_left = 2
	s.border_width_top = 2
	s.border_width_right = 2
	s.border_width_bottom = 2
	s.corner_radius_top_left = 4
	s.corner_radius_top_right = 4
	s.corner_radius_bottom_right = 4
	s.corner_radius_bottom_left = 4
	return s

func _show_tooltip_near(control: Control, to_left: bool) -> void:
	_tooltip.popup()
	var tw: float = _tooltip_label.custom_minimum_size.x + 24
	var th: float = maxf(_tooltip_label.custom_minimum_size.y, 90) + 20
	if to_left:
		var x: float = control.position.x - tw - 12
		var y: float = control.position.y
		if x < 8:
			x = control.position.x + control.size.x + 4
		_tooltip.position = Vector2(x, clampf(y, 8, size.y - th - 8))
	else:
		var x: float = control.position.x + control.size.x + 4
		var y: float = control.position.y
		if x + tw > size.x - 8:
			x = control.position.x - tw - 4
		_tooltip.position = Vector2(x, clampf(y, 8, size.y - th - 8))


func _on_slot_mouse_exited(slot: Panel) -> void:
	_tooltip.hide()
	slot.add_theme_stylebox_override("panel", _get_slot_style_normal())


func open_inventory(hero: Node) -> void:
	_hero = hero
	_refresh()
	popup_centered()


func _refresh() -> void:
	if not is_instance_valid(_hero):
		return
	# Экипировка: иконка по icon_color, meta для тултипа
	for i in range(EQUIPMENT_SLOTS.size()):
		var slot_name: String = EQUIPMENT_SLOTS[i]
		var item = _hero.equipment.get(slot_name, null)
		var slot: Panel = _equipment_slot_nodes[i]
		slot.set_meta("item", item)
		var icon: ColorRect = slot.get_node("Icon")
		if item != null and item.get("icon_color") != null:
			icon.color = item.icon_color
		else:
			icon.color = Color(0.25, 0.25, 0.32)
	# Рюкзак
	var backpack: Array = _hero.backpack
	for i in _backpack_slot_nodes.size():
		var slot: Panel = _backpack_slot_nodes[i]
		var item = null
		if i < backpack.size():
			item = backpack[i]
		slot.set_meta("item", item)
		var icon: ColorRect = slot.get_node("Icon")
		if item != null and item.get("icon_color") != null:
			icon.color = item.icon_color
		else:
			icon.color = Color(0.22, 0.22, 0.28)


func _on_close_pressed() -> void:
	hide()
