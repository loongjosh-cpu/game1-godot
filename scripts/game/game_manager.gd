extends Node2D

## GameManager — 游戏编排（M1 阶段）
## 整合地图、飞船、敌人、塔、反应炉。管理敌人波次、塔建造、接触检测。

var map_renderer
var ship
var reactor
var camera

var enemies_alive: int = 0
var current_wave: int = 0
var waves: Array = []
var wave_timer: float = 0.0
var wave_spawned: Array = []

const MAP_PATH := "res://assets/maps/refined/关卡数据1.json"


func _ready() -> void:
	_build_scene()
	_load_wave_data()
	_start_wave(0)
	# 建造一个测试 P1 塔（建在第一条路径中点附近，便于验证攻击）
	var paths = map_renderer.get_paths()
	if paths.size() > 0 and paths[0].size() >= 4:
		var mid = Vector2(paths[0][2][0], paths[0][2][1])
		_build_tower("P1", mid)
	else:
		_build_tower("P1", map_renderer.get_reactor_pos() + Vector2(300, 200))


func _build_scene() -> void:
	# 地图
	map_renderer = preload("res://scripts/game/map_renderer.gd").new()
	map_renderer.name = "MapRenderer"
	add_child(map_renderer)
	map_renderer.load_map(MAP_PATH)

	# 飞船
	ship = preload("res://scripts/game/ship.gd").new()
	ship.name = "Ship"
	ship.position = map_renderer.get_reactor_pos() + Vector2(200, 0)
	add_child(ship)

	# 反应炉
	reactor = preload("res://scripts/game/reactor.gd").new()
	reactor.name = "Reactor"
	reactor.position = map_renderer.get_reactor_pos()
	add_child(reactor)
	reactor.reactor_destroyed.connect(_on_reactor_destroyed)

	# 相机
	camera = Camera2D.new()
	camera.name = "Camera"
	camera.zoom = Vector2(0.15, 0.15)  # 缩放到能看到大图
	camera.position = map_renderer.get_reactor_pos()
	add_child(camera)
	camera.make_current()


func _load_wave_data() -> void:
	var dt := get_node("/root/DataTable")
	if dt.levels.has("level1"):
		waves = dt.levels["level1"]
	else:
		# 兜底：默认一波
		waves = [{"scale": 1.0, "lanes": [0], "roster": ["E1", "E1", "E1"]}]


func _start_wave(idx: int) -> void:
	if idx >= waves.size():
		return
	current_wave = idx
	wave_spawned = []
	var wave = waves[idx]
	var paths = map_renderer.get_paths()
	var spawns = map_renderer.get_spawns()
	for ei in range(wave["roster"].size()):
		var eid = wave["roster"][ei]
		var lane = wave["lanes"][ei % wave["lanes"].size()]
		var path_pts: PackedVector2Array = PackedVector2Array()
		if lane < paths.size():
			for p in paths[lane]:
				path_pts.append(Vector2(p[0], p[1]))
		else:
			# 兜底：从出生点直线到反应炉
			if lane < spawns.size():
				path_pts.append(Vector2(spawns[lane][0], spawns[lane][1]))
			path_pts.append(map_renderer.get_reactor_pos())
		_spawn_enemy(eid, path_pts)


func _spawn_enemy(eid: String, path_pts: PackedVector2Array) -> void:
	var e = preload("res://scripts/game/enemy.gd").new()
	e.name = "Enemy_" + eid
	e.add_to_group("enemies")
	add_child(e)
	e.setup(eid, path_pts)
	e.died.connect(_on_enemy_died)
	enemies_alive += 1


func _on_enemy_died(enemy) -> void:
	enemies_alive -= 1


func _build_tower(tid: String, pos: Vector2) -> void:
	var t = preload("res://scripts/game/tower.gd").new()
	t.name = "Tower_" + tid
	t.position = pos
	add_child(t)
	t.setup(tid)


func _process(delta: float) -> void:
	# 检测敌人是否到达反应炉
	_check_reactor_contact()


func _check_reactor_contact() -> void:
	var enemies := get_tree().get_nodes_in_group("enemies")
	var rpos = reactor.position
	for e in enemies:
		if e.is_dead():
			continue
		if e.position.distance_to(rpos) < 80.0:
			if not reactor._attackers.has(e):
				reactor._attackers.append(e)
		else:
			reactor._attackers.erase(e)


func _on_reactor_destroyed() -> void:
	print("[M1] 反应炉被摧毁，游戏失败！")


func get_status() -> Dictionary:
	return {
		"enemies_alive": enemies_alive,
		"current_wave": current_wave,
		"energy": reactor.get_energy(),
		"reactor_hp": reactor.hp,
	}
