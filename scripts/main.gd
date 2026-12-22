extends Node2D

## R-32 星际殖民塔防 — 主场景入口
## M2：三类塔 + 危险等级锁定 + 波次 + 反应炉

var game_manager
var _status_timer: float = 0.0


func _ready() -> void:
	print("R-32 星际殖民塔防 (Godot 4.x) M2 启动")
	game_manager = preload("res://scripts/game/game_manager.gd").new()
	game_manager.name = "GameManager"
	add_child(game_manager)

	# 建造测试塔：一座 P1 路径塔 + 一座 B1 阻挡塔（测试危险等级锁定）
	var paths = game_manager.map_renderer.get_paths()
	if paths.size() > 0 and paths[0].size() >= 4:
		var mid = Vector2(paths[0][2][0], paths[0][2][1])
		game_manager._build_tower("P1", mid)
		# 阻挡塔放在路径第3个点附近
		var block_pos = Vector2(paths[0][3][0], paths[0][3][1])
		game_manager._build_tower("B1", block_pos)

	_verify_data()


func _verify_data() -> void:
	var dt := get_node("/root/DataTable")
	print("--- 数据加载验证 ---")
	print("塔总数: ", dt.all_towers.size(),
			" (路径塔 ", dt.path_towers.size(),
			" / 阻挡塔 ", dt.block_towers.size(),
			" / 无人机核心 ", dt.drone_towers.size(), ")")
	print("敌人种类: ", dt.enemy_by_id.size())
	print("关卡波次: ", dt.levels.size(), " 个关卡")
	print("B1 钢塔危险等级: ", dt.get_tower("B1").get("danger"))
	print("P1 能量炮塔危险等级: ", dt.get_tower("P1").get("danger", 0))
	print("--- 数据验证完成 ---")


func _process(delta: float) -> void:
	if game_manager:
		var st = game_manager.get_status()
		_status_timer += delta
		if _status_timer >= 2.0:
			_status_timer = 0.0
			print("[M2状态] 波次=%d 准备=%s 敌人=%d 塔=%d 反应炉=%d 能源=%.0f 主炉HP=%.1f" % [
				st["current_wave"], "是" if st["in_prep"] else "否",
				st["enemies_alive"], st["towers"], st["reactors"],
				st["energy"], st["reactor_hp"]
			])
