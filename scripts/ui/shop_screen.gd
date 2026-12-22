extends Control

## ShopScreen — 专精商店
## 三栏结构：分类导航（舰载系统/防御塔）/ 芯片阵列 / 详情面板。

var ui_manager
var star_label: Label
var chip_grid: GridContainer
var detail_panel: PanelContainer
var detail_label: Label
var buy_button: Button
var current_category: String = "ship"
var current_chip_id: String = ""
var back_button: Button


func setup(um) -> void:
	ui_manager = um
	_build()


func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.1, 0.14)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# 返回按钮
	back_button = Button.new()
	back_button.text = "返回主页"
	back_button.position = Vector2(20, 20)
	back_button.size = Vector2(120, 40)
	back_button.pressed.connect(func(): ui_manager.show_screen("home"))
	add_child(back_button)

	# 星核显示
	star_label = Label.new()
	star_label.add_theme_font_size_override("font_size", 22)
	star_label.position = Vector2(160, 28)
	add_child(star_label)

	# 分类导航（左侧）
	var cat_ship := Button.new()
	cat_ship.text = "舰载系统"
	cat_ship.position = Vector2(20, 80)
	cat_ship.size = Vector2(140, 44)
	cat_ship.pressed.connect(func(): _set_category("ship"))
	add_child(cat_ship)

	var cat_tower := Button.new()
	cat_tower.text = "防御塔"
	cat_tower.position = Vector2(20, 132)
	cat_tower.size = Vector2(140, 44)
	cat_tower.pressed.connect(func(): _set_category("tower"))
	add_child(cat_tower)

	# 芯片阵列（中间）
	chip_grid = GridContainer.new()
	chip_grid.columns = 4
	chip_grid.position = Vector2(190, 80)
	chip_grid.size = Vector2(600, 520)
	chip_grid.add_theme_constant_override("h_separation", 12)
	chip_grid.add_theme_constant_override("v_separation", 12)
	add_child(chip_grid)

	# 详情面板（右侧）
	detail_panel = PanelContainer.new()
	detail_panel.position = Vector2(820, 80)
	detail_panel.size = Vector2(420, 520)
	add_child(detail_panel)
	var dv := VBoxContainer.new()
	detail_panel.add_child(dv)
	detail_label = Label.new()
	detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	detail_label.add_theme_font_size_override("font_size", 18)
	dv.add_child(detail_label)
	buy_button = Button.new()
	buy_button.text = "购买"
	buy_button.pressed.connect(_on_buy)
	dv.add_child(buy_button)

	_set_category("ship")


func _set_category(cat: String) -> void:
	current_category = cat
	_refresh_chips()


func _refresh_chips() -> void:
	# 清空阵列
	for c in chip_grid.get_children():
		c.queue_free()
	var dt := get_tree().root.get_node("DataTable")
	var chips: Array = dt.get_all_chips()
	for chip in chips:
		if str(chip.get("group", "ship")) != current_category:
			continue
		var btn := Button.new()
		btn.text = str(chip.get("name", chip["id"]))
		btn.custom_minimum_size = Vector2(140, 50)
		btn.pressed.connect(_on_select_chip.bind(str(chip["id"])))
		chip_grid.add_child(btn)
	refresh()


func _on_select_chip(chip_id: String) -> void:
	current_chip_id = chip_id
	var dt := get_tree().root.get_node("DataTable")
	var chip: Dictionary = dt.get_chip(chip_id)
	var meta = ui_manager.meta
	var text := "名称：%s\n\n%s\n\n费用：%d 星核\n\n状态：%s" % [
		str(chip.get("name", chip_id)),
		str(chip.get("desc", "")),
		int(chip.get("cost", 0)),
		"已拥有" if meta.owned_chips.has(chip_id) else "未拥有",
	]
	if chip.has("req"):
		text += "\n前置：%s" % str(chip["req"])
	detail_label.text = text
	buy_button.disabled = meta.owned_chips.has(chip_id)


func _on_buy() -> void:
	if current_chip_id == "":
		return
	var ok: bool = ui_manager.meta.buy_chip(current_chip_id)
	print("[商店] 购买 %s: %s" % [current_chip_id, "成功" if ok else "失败"])
	ui_manager.refresh()
	_on_select_chip(current_chip_id)


func refresh() -> void:
	if star_label:
		star_label.text = "星核：%d" % ui_manager.meta.star_cores
