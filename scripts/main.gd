extends Node2D

## R-32 星际殖民塔防 — 主场景入口
## M1 阶段：地图渲染 + 飞船 + 敌人 + P1 塔 + 主反应炉

var game_manager
var _status_timer: float = 0.0


func _ready() -> void:
	print("R-32 星际殖民塔防 (Godot 4.x) M1 启动")
	game_manager = preload("res://scripts/game/game_manager.gd").new()
	game_manager.name = "GameManager"
	add_child(game_manager)

	# 数据加载验证（保留，便于 headless 检查）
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
	print("飞船速度: ", dt.get_config("ship.speed"))
	print("能源上限: ", dt.get_config("economy.cap"))
	print("P1 能量炮塔: ", dt.get_tower("P1").get("name"))
	print("E6 重甲兽 HP: ", dt.get_enemy("E6").get("hp"))
	print("--- 数据验证完成 ---")


func _process(delta: float) -> void:
	if game_manager:
		var st = game_manager.get_status()
		# 用真实时间累计，每 2 秒打印一次状态（headless 下帧率不可靠）
		_status_timer += delta
		if _status_timer >= 2.0:
			_status_timer = 0.0
			print("[M1状态] 存活敌人=%d 当前波次=%d 能源=%.1f 反应炉HP=%.1f" % [
				st["enemies_alive"], st["current_wave"], st["energy"], st["reactor_hp"]
			])
