extends Node2D

## R-32 星际殖民塔防 — 主场景入口
## Godot 4.x 迁移版，当前为数据迁移验证阶段。

func _ready() -> void:
	print("R-32 星际殖民塔防 (Godot 4.x) 已启动")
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
