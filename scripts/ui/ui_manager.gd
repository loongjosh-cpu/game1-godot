extends CanvasLayer

## UIManager — UI 管理器
## 管理主页面、专精商店、星核整备舱的界面切换。逻辑层调用 MetaSystem。

var meta                      # MetaSystem autoload
var home_screen               # 主页面
var shop_screen               # 专精商店
var loadout_screen            # 星核整备舱
var current_screen = null


func _ready() -> void:
	meta = get_tree().root.get_node("MetaSystem")
	_build_home()
	_build_shop()
	_build_loadout()
	show_screen("home")


func _build_home() -> void:
	home_screen = preload("res://scripts/ui/home_screen.gd").new()
	home_screen.name = "HomeScreen"
	add_child(home_screen)
	home_screen.setup(self)


func _build_shop() -> void:
	shop_screen = preload("res://scripts/ui/shop_screen.gd").new()
	shop_screen.name = "ShopScreen"
	add_child(shop_screen)
	shop_screen.setup(self)


func _build_loadout() -> void:
	loadout_screen = preload("res://scripts/ui/loadout_screen.gd").new()
	loadout_screen.name = "LoadoutScreen"
	add_child(loadout_screen)
	loadout_screen.setup(self)


func show_screen(name: String) -> void:
	if home_screen:
		home_screen.visible = (name == "home")
	if shop_screen:
		shop_screen.visible = (name == "shop")
	if loadout_screen:
		loadout_screen.visible = (name == "loadout")
	current_screen = name


func refresh() -> void:
	# 刷新所有界面的星核显示
	if home_screen:
		home_screen.refresh()
	if shop_screen:
		shop_screen.refresh()
	if loadout_screen:
		loadout_screen.refresh()
