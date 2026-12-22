extends Node2D

## R-32 星际殖民塔防 — 主场景入口
## M4：敌人全机制（远程/召唤/自爆/增益/分裂/加速）

var game_manager
var _status_timer: float = 0.0


func _ready() -> void:
	print("R-32 星际殖民塔防 (Godot 4.x) M4 启动")
	game_manager = preload("res://scripts/game/game_manager.gd").new()
	game_manager.name = "GameManager"
	add_child(game_manager)

	# 建一座 P1 塔
	var paths = game_manager.map_renderer.get_paths()
	if paths.size() > 0 and paths[0].size() >= 4:
		var mid = Vector2(paths[0][2][0], paths[0][2][1])
		game_manager.build_tower("P1", mid)


func _process(delta: float) -> void:
	if game_manager:
		var st = game_manager.get_status()
		_status_timer += delta
		if _status_timer >= 2.0:
			_status_timer = 0.0
			print("[M4状态] 波次=%d 敌人=%d 塔=%d 能源=%.0f 主炉HP=%.1f" % [
				st["current_wave"], st["enemies_alive"], st["towers"],
				st["energy"], st["reactor_hp"]
			])
