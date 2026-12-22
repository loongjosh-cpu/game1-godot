extends Control

## HomeScreen — 主页面
## 6 个入口：关卡模式、无尽模式、作战档案、专精商店、星核整备舱、设置。

var ui_manager
var star_label: Label


func setup(um) -> void:
	ui_manager = um
	_build()


func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# 背景
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.1, 0.14)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# 标题
	var title := Label.new()
	title.text = "R-32 星际殖民塔防"
	title.add_theme_font_size_override("font_size", 42)
	title.position = Vector2(60, 40)
	add_child(title)

	# 星核显示
	star_label = Label.new()
	star_label.add_theme_font_size_override("font_size", 24)
	star_label.position = Vector2(60, 110)
	add_child(star_label)

	# 入口按钮
	var buttons := [
		["关卡模式", "campaign"],
		["无尽模式", "endless"],
		["作战档案", "archive"],
		["专精商店", "shop"],
		["星核整备舱", "loadout"],
		["设置", "settings"],
	]
	var y := 170.0
	for b in buttons:
		var btn := Button.new()
		btn.text = b[0]
		btn.position = Vector2(60, y)
		btn.size = Vector2(240, 50)
		btn.pressed.connect(_on_button.bind(b[1]))
		add_child(btn)
		y += 65.0

	refresh()


func _on_button(action: String) -> void:
	match action:
		"shop":
			ui_manager.show_screen("shop")
		"loadout":
			ui_manager.show_screen("loadout")
		_:
			# 关卡/无尽/档案/设置 暂未实现，打印提示
			print("[UI] 入口未实现: ", action)


func refresh() -> void:
	if star_label:
		star_label.text = "星核：%d" % ui_manager.meta.star_cores
