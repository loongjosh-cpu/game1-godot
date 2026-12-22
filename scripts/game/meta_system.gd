extends Node

## MetaSystem — 局外养成系统（星核货币 + 专精商店 + 星核整备舱 + 存档）
## 管理星核、芯片购买（前置检查）、装备/卸下（同塔互斥、毒药三选一）。

const SAVE_PATH := "user://meta_save.json"

var star_cores: int = 0              # 星核
var owned_chips: Array = []          # 已拥有芯片 id
var equipped_chips: Array = []       # 已装备芯片 id

# 存档结构版本
const SAVE_VERSION := 1


func _ready() -> void:
	load_save()


# ---- 星核货币 ----

func add_star_cores(amount: int) -> void:
	star_cores += amount
	save()


func spend_star_cores(amount: int) -> bool:
	if star_cores < amount:
		return false
	star_cores -= amount
	save()
	return true


# ---- 专精商店：购买芯片 ----

func buy_chip(chip_id: String) -> bool:
	var dt := get_node("/root/DataTable")
	var chip: Dictionary = dt.get_chip(chip_id)
	if chip.is_empty():
		return false
	# 已拥有
	if owned_chips.has(chip_id):
		return false
	# 前置检查（已拥有前置芯片）
	if chip.has("req"):
		for req in chip["req"]:
			if not owned_chips.has(req):
				return false
	# 扣星核
	var cost := int(chip.get("cost", 0))
	if not spend_star_cores(cost):
		return false
	owned_chips.append(chip_id)
	save()
	return true


# ---- 星核整备舱：装备/卸下芯片 ----

func equip_chip(chip_id: String) -> bool:
	if not owned_chips.has(chip_id):
		return false
	if equipped_chips.has(chip_id):
		return false  # 已装备
	var dt := get_node("/root/DataTable")
	var chip: Dictionary = dt.get_chip(chip_id)
	# 装备前置检查（已装备前置芯片）
	if chip.has("req"):
		for req in chip["req"]:
			if not equipped_chips.has(req):
				return false
	# 同塔互斥：同一塔专属芯片最多装备 1 枚
	if chip.has("tower"):
		var tower_id = str(chip["tower"])
		for eq in equipped_chips:
			var eq_chip: Dictionary = dt.get_chip(eq)
			if eq_chip.has("tower") and str(eq_chip["tower"]) == tower_id:
				# 自动卸下旧同塔芯片
				equipped_chips.erase(eq)
	# 毒药三选一互斥
	if chip.has("mutex"):
		var mutex = str(chip["mutex"])
		for eq in equipped_chips.duplicate():
			var eq_chip: Dictionary = dt.get_chip(eq)
			if eq_chip.has("mutex") and str(eq_chip["mutex"]) == mutex:
				equipped_chips.erase(eq)
	equipped_chips.append(chip_id)
	save()
	return true


func unequip_chip(chip_id: String) -> bool:
	if not equipped_chips.has(chip_id):
		return false
	equipped_chips.erase(chip_id)
	# 依赖此前置的芯片自动卸下
	var dt := get_node("/root/DataTable")
	for eq in equipped_chips.duplicate():
		var eq_chip: Dictionary = dt.get_chip(eq)
		if eq_chip.has("req") and eq_chip["req"].has(chip_id):
			equipped_chips.erase(eq)
	save()
	return true


# ---- 存档 ----

func save() -> void:
	var data := {
		"version": SAVE_VERSION,
		"star_cores": star_cores,
		"owned_chips": owned_chips,
		"equipped_chips": equipped_chips,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("MetaSystem: 无法写入存档 " + SAVE_PATH)
		return
	file.store_string(JSON.stringify(data))
	file.close()


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed == null:
		return
	star_cores = int(parsed.get("star_cores", 0))
	owned_chips = parsed.get("owned_chips", [])
	equipped_chips = parsed.get("equipped_chips", [])


# ---- 查询 ----

func get_status() -> Dictionary:
	return {
		"star_cores": star_cores,
		"owned": owned_chips.size(),
		"equipped": equipped_chips.size(),
	}
