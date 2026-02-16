extends CanvasLayer
## HUD: полоски HP/маны, нижняя панель (портрет, статы, скиллы, активные предметы, кнопка инвентаря).

@onready var hp_bar: ProgressBar = $TopLeftAnchor/HBoxContainer/VBoxContainer/HpRow/HpBar
@onready var mana_bar: ProgressBar = $TopLeftAnchor/HBoxContainer/VBoxContainer/ManaRow/ManaBar
@onready var hp_label: Label = $TopLeftAnchor/HBoxContainer/VBoxContainer/HpRow/HpLabel
@onready var mana_label: Label = $TopLeftAnchor/HBoxContainer/VBoxContainer/ManaRow/ManaLabel

@onready var portrait_viewport: SubViewport = $TopLeftAnchor/HBoxContainer/PortraitSection/PortraitContainer/PortraitViewport
@onready var strength_value: Label = $BottomBarAnchor/PanelContainer/MainHBox/StatsSection/StrengthRow/StrengthValue
@onready var agility_value: Label = $BottomBarAnchor/PanelContainer/MainHBox/StatsSection/AgilityRow/AgilityValue
@onready var intellect_value: Label = $BottomBarAnchor/PanelContainer/MainHBox/StatsSection/IntellectRow/IntellectValue
@onready var skills_section: HBoxContainer = $BottomBarAnchor/PanelContainer/MainHBox/SkillsSection
@onready var active_items_section: GridContainer = $BottomBarAnchor/PanelContainer/MainHBox/ActiveItemsSection
@onready var inventory_btn: Button = $BottomBarAnchor/PanelContainer/MainHBox/InventoryButton
@onready var inventory_ui: Node = $InventoryUI

var _hero: Node = null
var _portrait_hero: Node3D = null
var _item_tooltip: PopupPanel = null
var _item_tooltip_label: RichTextLabel = null
var _drag_from_index: int = -1

const HERO_SCENE := "res://scenes/hero.tscn"

func _ready() -> void:
	_hero = get_tree().get_first_node_in_group("hero")
	if not _hero:
		call_deferred("_find_hero")
	inventory_btn.pressed.connect(_on_inventory_pressed)
	_setup_portrait_viewport()
	_setup_item_tooltip()
	_setup_active_slot_icons()
	for i in active_items_section.get_child_count():
		var slot: Panel = active_items_section.get_child(i)
		slot.gui_input.connect(_on_active_slot_gui_input.bind(i))

func _find_hero() -> void:
	_hero = get_tree().get_first_node_in_group("hero")


func _setup_portrait_viewport() -> void:
	# Отдельный мир только для портрета — двойник героя не попадает в игровую зону
	portrait_viewport.world_3d = World3D.new()

	var world := Node3D.new()
	world.name = "PortraitWorld"

	# Фон и подсветка для портрета
	var env := WorldEnvironment.new()
	env.name = "PortraitEnv"
	var env_res := Environment.new()
	env_res.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_res.ambient_light_color = Color(0.4, 0.45, 0.5)
	env_res.ambient_light_energy = 0.6
	env.environment = env_res
	world.add_child(env)

	# Камера смотрит на героя спереди (look_at_from_position — до добавления в дерево)
	var camera := Camera3D.new()
	camera.name = "PortraitCamera"
	camera.look_at_from_position(Vector3(0.0, 0.9, 1.8), Vector3(0.0, 0.9, 0.0), Vector3.UP)
	world.add_child(camera)

	# Лёгкий свет, чтобы модель была видна
	var light := DirectionalLight3D.new()
	light.name = "PortraitLight"
	light.rotation_degrees = Vector3(-45, 30, 0)
	light.light_energy = 1.0
	world.add_child(light)

	# Копия героя для портрета (без логики)
	var hero_packed: PackedScene = load(HERO_SCENE) as PackedScene
	if hero_packed:
		var hero_copy: Node = hero_packed.instantiate()
		hero_copy.name = "PortraitHero"
		hero_copy.set_script(null)
		hero_copy.process_mode = Node.PROCESS_MODE_DISABLED
		hero_copy.position = Vector3.ZERO
		world.add_child(hero_copy)
		_portrait_hero = hero_copy as Node3D

	portrait_viewport.add_child(world)


func _setup_item_tooltip() -> void:
	_item_tooltip = PopupPanel.new()
	_item_tooltip.name = "ItemTooltip"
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
	_item_tooltip.add_theme_stylebox_override("panel", style)
	_item_tooltip_label = RichTextLabel.new()
	_item_tooltip_label.bbcode_enabled = true
	_item_tooltip_label.fit_content = true
	_item_tooltip_label.custom_minimum_size = Vector2(200, 0)
	_item_tooltip_label.add_theme_font_size_override("normal_font_size", 12)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.add_child(_item_tooltip_label)
	_item_tooltip.add_child(margin)
	add_child(_item_tooltip)


func _setup_active_slot_icons() -> void:
	for i in active_items_section.get_child_count():
		var slot: Panel = active_items_section.get_child(i)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		if slot.get_node_or_null("Icon") == null:
			var icon := ColorRect.new()
			icon.name = "Icon"
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.set_anchors_preset(Control.PRESET_FULL_RECT)
			icon.offset_left = 2
			icon.offset_top = 2
			icon.offset_right = -2
			icon.offset_bottom = -2
			icon.color = Color(0.22, 0.22, 0.28)
			slot.add_child(icon)
		else:
			var icon: ColorRect = slot.get_node("Icon")
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.mouse_entered.connect(_on_active_slot_mouse_entered.bind(slot))
		slot.mouse_exited.connect(_on_active_slot_mouse_exited.bind(slot))
		slot.set_meta("slot_index", i)


func _get_item_tooltip_bbcode(item: Variant) -> String:
	if item == null:
		return "[b](пусто)[/b]"
	var lines: Array[String] = []
	lines.append("[b]%s[/b]" % item.get("name", "?"))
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


func _get_slot_style_normal() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.2, 0.2, 0.28, 1)
	s.border_color = Color(0.4, 0.4, 0.55, 1)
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
	s.bg_color = Color(0.28, 0.28, 0.38, 1)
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

func _on_active_slot_mouse_entered(slot: Panel) -> void:
	slot.add_theme_stylebox_override("panel", _get_slot_style_hover())
	var item = slot.get_meta("item")
	_item_tooltip_label.text = _get_item_tooltip_bbcode(item)
	_item_tooltip.popup()
	# Тултип слева от слота — наведение с левого края
	_item_tooltip.position = slot.global_position + Vector2(-_item_tooltip_label.custom_minimum_size.x - 12, 0)


func _on_active_slot_mouse_exited(slot: Panel) -> void:
	_item_tooltip.hide()
	slot.add_theme_stylebox_override("panel", _get_slot_style_normal())


func _on_active_slot_gui_input(event: InputEvent, slot_index: int) -> void:
	if event is InputEventMouseButton:
		var e: InputEventMouseButton = event
		if e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			_drag_from_index = slot_index


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var e: InputEventMouseButton = event
		if e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and _drag_from_index >= 0:
			var drop_slot_index := _get_active_slot_at_position(e.position)
			if drop_slot_index >= 0 and drop_slot_index != _drag_from_index and is_instance_valid(_hero):
				var arr: Array = _hero.active_items
				var a: int = _drag_from_index
				var b: int = drop_slot_index
				if a < arr.size() and b < arr.size():
					var tmp = arr[a]
					arr[a] = arr[b]
					arr[b] = tmp
			_drag_from_index = -1
	if event is InputEventKey:
		var ek: InputEventKey = event
		if ek.pressed and not ek.echo:
			var idx: int = -1
			if ek.keycode == KEY_1: idx = 0
			elif ek.keycode == KEY_2: idx = 1
			elif ek.keycode == KEY_3: idx = 2
			elif ek.keycode == KEY_4: idx = 3
			elif ek.keycode == KEY_5: idx = 4
			elif ek.keycode == KEY_6: idx = 5
			elif ek.keycode == KEY_7: idx = 6
			elif ek.keycode == KEY_8: idx = 7
			if idx >= 0 and is_instance_valid(_hero) and _hero.has_method("use_active_item"):
				_hero.use_active_item(idx)


func _get_active_slot_at_position(global_pos: Vector2) -> int:
	for i in active_items_section.get_child_count():
		var slot: Control = active_items_section.get_child(i)
		var r: Rect2 = Rect2(slot.global_position, slot.size)
		if r.has_point(global_pos):
			return i
	return -1


func _process(_delta: float) -> void:
	if not is_instance_valid(_hero):
		_find_hero()
		return
	# HP / Mana
	hp_bar.max_value = _hero.max_hp
	hp_bar.value = _hero.hp
	mana_bar.max_value = _hero.max_mana
	mana_bar.value = _hero.mana
	hp_label.text = "%d / %d" % [int(_hero.hp), int(_hero.max_hp)]
	mana_label.text = "%d / %d" % [int(_hero.mana), int(_hero.max_mana)]
	# Статы в нижней панели
	strength_value.text = str(_hero.strength)
	agility_value.text = str(_hero.agility)
	intellect_value.text = str(_hero.intellect)
	# Портрет в реальном времени: синхронизируем поворот копии героя
	if is_instance_valid(_portrait_hero):
		_portrait_hero.rotation.y = _hero.rotation.y
	# Скиллы: показываем кулдаун на слотах (подсказка или прогресс — по желанию можно доработать)
	_update_skill_slots()
	# Активные предметы: заглушки (позже — иконки предметов)
	_update_active_slots()


func _update_skill_slots() -> void:
	var skills: Array = _hero.skills
	for i in min(skills_section.get_child_count(), skills.size()):
		var slot: Panel = skills_section.get_child(i)
		if slot.get_child_count() == 0:
			var new_lbl := Label.new()
			new_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			new_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			slot.add_child(new_lbl)
		var data: Dictionary = skills[i]
		var cd_left: float = data.get("cooldown_left", 0.0)
		var lbl: Label = slot.get_child(0)
		if cd_left > 0:
			lbl.text = "%.1f" % cd_left
		else:
			lbl.text = ""


func _update_active_slots() -> void:
	var items: Array = _hero.active_items
	for i in min(active_items_section.get_child_count(), items.size()):
		var slot: Panel = active_items_section.get_child(i)
		var item = items[i]
		slot.set_meta("item", item)
		var icon: ColorRect = slot.get_node_or_null("Icon")
		if icon:
			if item != null and item.get("icon_color") != null:
				icon.color = item.get("icon_color")
			else:
				icon.color = Color(0.22, 0.22, 0.28)


func _on_inventory_pressed() -> void:
	if is_instance_valid(_hero) and inventory_ui.has_method("open_inventory"):
		inventory_ui.open_inventory(_hero)
