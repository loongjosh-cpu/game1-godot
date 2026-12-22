extends Node

## DataTable — 数据加载单例（Autoload）
## 统一加载 assets/data/ 下的 JSON 数据，供游戏逻辑与 UI 访问。
## 数据来源：原 Phaser 项目 src/data/ 迁移而来，保持单一数据源原则。

# 数据缓存（懒加载）
var towers: Dictionary = {}
var enemies: Dictionary = {}
var config: Dictionary = {}
var levels: Dictionary = {}
var chips: Dictionary = {}          # 专精芯片数据

# 常用快捷索引
var all_towers: Array = []           # 全部塔（path + block + drone）扁平列表
var path_towers: Array = []          # 路径塔 P1~P7
var block_towers: Array = []         # 阻挡塔 B1~B7
var drone_towers: Array = []         # 无人机核心 D1~D3
var tower_by_id: Dictionary = {}     # id -> 塔数据
var enemy_by_id: Dictionary = {}     # id -> 敌人数据
var chip_by_id: Dictionary = {}      # id -> 芯片数据


func _ready() -> void:
	_load_all()


func _load_all() -> void:
	towers = _load_json("res://assets/data/towers.json")
	enemies = _load_json("res://assets/data/enemies.json")
	config = _load_json("res://assets/data/config.json")
	levels = _load_json("res://assets/data/levels.json")
	chips = _load_json("res://assets/data/chips.json")
	_build_indexes()


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("DataTable: 找不到数据文件 " + path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("DataTable: 无法打开 " + path)
		return {}
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if parsed == null:
		push_error("DataTable: JSON 解析失败 " + path)
		return {}
	return parsed


func _build_indexes() -> void:
	all_towers.clear()
	path_towers.clear()
	block_towers.clear()
	drone_towers.clear()
	tower_by_id.clear()
	enemy_by_id.clear()
	chip_by_id.clear()

	for key in ["path", "block", "drone"]:
		if towers.has(key):
			for t in towers[key]:
				all_towers.append(t)
				tower_by_id[t["id"]] = t
				match t["type"]:
					"path":
						path_towers.append(t)
					"block":
						block_towers.append(t)
					"drone":
						drone_towers.append(t)

	if enemies.has("enemies"):
		for eid in enemies["enemies"]:
			enemy_by_id[eid] = enemies["enemies"][eid]

	if chips.has("chips"):
		for c in chips["chips"]:
			chip_by_id[c["id"]] = c


# ---- 查询接口 ----

func get_tower(id: String) -> Dictionary:
	return tower_by_id.get(id, {})


func get_enemy(id: String) -> Dictionary:
	return enemy_by_id.get(id, {})


func get_chip(id: String) -> Dictionary:
	return chip_by_id.get(id, {})


func get_all_chips() -> Array:
	if chips.has("chips"):
		return chips["chips"]
	return []


func get_threat_cost(enemy_id: String) -> int:
	if enemies.has("threatCost") and enemies["threatCost"].has(enemy_id):
		return int(enemies["threatCost"][enemy_id])
	return 0


func get_tower_upgrade(tower_id: String, level: int) -> Dictionary:
	var t: Dictionary = get_tower(tower_id)
	if t.is_empty() or not t.has("upg"):
		return {}
	for u in t["upg"]:
		if int(u.get("l", 0)) == level:
			return u
	return {}


func get_config(path: String):
	## 按点分路径读取 config，如 get_config("ship.speed")
	var node = config
	for key in path.split("."):
		if node is Dictionary and node.has(key):
			node = node[key]
		else:
			return null
	return node
