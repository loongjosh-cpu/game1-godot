extends Control

## LoadoutScreen — 星核整备舱
## 装配结构：已装备槽位列表 / 已拥有芯片托盘。装备/卸下调用 MetaSystem。

var ui_manager
var star_label: Label
var equipped_list: VBoxContainer
var owned_grid: GridContainer
var back_button: Button
var current_chip_id: String = ""


func setup(um) -> void:
	ui_manager = um
	_build()


func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.1, 0.14)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	back_button = Button.new()
	back_button.text = "返回主页"
	back_button.position = Vector2(20, 20)
	back_button.size = Vector2(120, 40)
	back_button.pressed.connect(func(): ui_manager.show_screen("home"))
	add_child(back_button)

	star_label = Label.new()
	star_label.add_theme_font_size_override("font_size", 22)
	star_label.position = Vector2(160, 28)
	add_child(star_label)

	# 左侧：已装备槽位
	var equipped_title := Label.new()
	equipped_title.text = "已装备芯片"
	equipped_title.add_theme_font_size_override("font_size", 20)
	equipped_title.position = Vector2(20, 80)
	add_child(equipped_title)

	equipped_list = VBoxContainer.new()
	equipped_list.position = Vector2(20, 120)
	equipped_list.size = Vector2(300, 520)
	add_child(equipped_list)

	# 右侧：已拥有芯片托盘
	var owned_title := Label.new()
	owned_title.text = "已拥有芯片（点击装备/卸下）"
	owned_title.add_theme_font_size_override("font_size", 20)
	owned_title.position = Vector2(360, 80)
	add_child(owned_title)

	owned_grid = GridContainer.new()
	owned_grid.columns = 3
	owned_grid.position = Vector2(360, 120)
	owned_grid.size = Vector2(600, 520)
	owned_grid.add_theme_constant_override("h_separation", 10)
	owned_grid.add_theme_constant_override("v_separation", 10)
	add_child(owned_grid)

	refresh()


func refresh() -> void:
	if star_label:
		star_label.text = "星核：%d" % ui_manager.meta.star_cores
	_refresh_equipped()
	_refresh_owned()


func _refresh_equipped() -> void:
	for c in equipped_list.get_children():
		c.queue_free()
	var dt := get_tree().root.get_node("DataTable")
	var meta = ui_manager.meta
	for chip_id in meta.equipped_chips:
		var chip: Dictionary = dt.get_chip(chip_id)
		var lbl := Label.new()
		lbl.text = "● %s" % str(chip.get("name", chip_id))
		lbl.add_theme_font_size_override("font_size", 16)
		equipped_list.add_child(lbl)
	if meta.equipped_chips.is_empty():
		var empty := Label.new()
		empty.text = "（暂无装备）"
		empty.add_theme_font_size_override("font_size", 16)
		equipped_list.add_child(empty)


func _refresh_owned() -> void:
	for c in owned_grid.get_children():
		c.queue_free()
	var dt := get_tree().root.get_node("DataTable")
	var meta = ui_manager.meta
	for chip_id in meta.owned_chips:
		var chip: Dictionary = dt.get_chip(chip_id)
		var equipped: bool = meta.equipped_chips.has(chip_id)
		var btn := Button.new()
		btn.text = str(chip.get("name", chip_id)) + (" [已装备]" if equipped else "")
		btn.custom_minimum_size = Vector2(180, 44)
		btn.pressed.connect(_on_toggle_chip.bind(chip_id))
		owned_grid.add_child(btn)


func _on_toggle_chip(chip_id: String) -> void:
	var meta = ui_manager.meta
	if meta.equipped_chips.has(chip_id):
		var ok: bool = meta.unequip_chip(chip_id)
		print("[整备舱] 卸下 %s: %s" % [chip_id, "成功" if ok else "失败"])
	else:
		var ok: bool = meta.equip_chip(chip_id)
		print("[整备舱] 装备 %s: %s" % [chip_id, "成功" if ok else "失败"])
	refresh()
