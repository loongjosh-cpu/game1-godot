extends Node2D

## GameManager — 游戏编排（M2）
## 整合地图、飞船、三类塔、危险等级锁定、波次、反应炉（主+小）、建造/升级。

var map_renderer
var ship
var camera
var targeting

var energy: float = 0.0
var current_wave: int = 0
var waves: Array = []
var wave_active: bool = false
var wave_spawn_queue: Array = []
var spawn_timer: float = 0.0
var prep_timer: float = 0.0
var in_prep: bool = true

var _towers: Array = []
var _reactors: Array = []
var _enemies: Array = []

const MAP_PATH := "res://assets/maps/refined/关卡数据1.json"
const EN_START := 200.0


func _ready() -> void:
	var dt := get_node("/root/DataTable")
	energy = float(dt.get_config("economy.start"))
	_build_scene()
	_load_wave_data()
	_enter_prep()


func _build_scene() -> void:
	# 地图
	map_renderer = preload("res://scripts/game/map_renderer.gd").new()
	map_renderer.name = "MapRenderer"
	add_child(map_renderer)
	map_renderer.load_map(MAP_PATH)

	# 主反应炉
	var dt := get_node("/root/DataTable")
	var main_cfg: Dictionary = dt.get_config("mainReactor")
	var main_lv1: Dictionary = main_cfg["upg"][0]
	var main_reactor = preload("res://scripts/game/reactor.gd").new()
	main_reactor.name = "MainReactor"
	main_reactor.position = map_renderer.get_reactor_pos()
	add_child(main_reactor)
	main_reactor.setup("R0", "主反应炉", true, float(main_lv1["hp"]), float(main_lv1["prod"]))
	main_reactor.reactor_destroyed.connect(_on_main_reactor_destroyed)
	_reactors.append(main_reactor)

	# 飞船
	ship = preload("res://scripts/game/ship.gd").new()
	ship.name = "Ship"
	ship.position = main_reactor.position + Vector2(200, 0)
	add_child(ship)

	# 相机
	camera = Camera2D.new()
	camera.name = "Camera"
	camera.zoom = Vector2(0.15, 0.15)
	camera.position = main_reactor.position
	add_child(camera)
	camera.make_current()

	# 危险等级锁定系统
	targeting = preload("res://scripts/game/targeting_system.gd").new()
	targeting.name = "TargetingSystem"
	add_child(targeting)
	targeting.setup(self)


func _load_wave_data() -> void:
	var dt := get_node("/root/DataTable")
	if dt.levels.has("level1"):
		waves = dt.levels["level1"]
	else:
		waves = [{"scale": 1.0, "lanes": [0], "roster": ["E1", "E1", "E1"]}]


func _enter_prep() -> void:
	in_prep = true
	prep_timer = 3.0  # M2 简化：准备 3 秒


func _process(delta: float) -> void:
	# 能源产出
	var dt := get_node("/root/DataTable")
	var total_prod := 0.0
	for r in _reactors:
		if r.is_dead():
			continue
		total_prod += r.production
	var cap := float(dt.get_config("economy.cap"))
	energy = min(cap, energy + total_prod * delta)

	# 波次推进
	if in_prep:
		prep_timer -= delta
		if prep_timer <= 0:
			in_prep = false
			_start_wave(current_wave)
	else:
		_spawn_process(delta)


func _start_wave(idx: int) -> void:
	if idx >= waves.size():
		return
	current_wave = idx
	wave_active = true
	var wave = waves[idx]
	# 构建出怪队列（带出生间隔）
	wave_spawn_queue.clear()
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
			if lane < spawns.size():
				path_pts.append(Vector2(spawns[lane][0], spawns[lane][1]))
			path_pts.append(map_renderer.get_reactor_pos())
		wave_spawn_queue.append({"id": eid, "path": path_pts})
	spawn_timer = 0.0


func _spawn_process(delta: float) -> void:
	if wave_spawn_queue.size() == 0:
		# 本波出怪完成，检查是否清空
		if _enemies.size() == 0 and wave_active:
			wave_active = false
			current_wave += 1
			if current_wave < waves.size():
				_enter_prep()
			else:
				print("[M2] 全部波次完成！")
		return
	spawn_timer -= delta
	if spawn_timer <= 0:
		var info = wave_spawn_queue.pop_front()
		_spawn_enemy(info["id"], info["path"])
		spawn_timer = 0.8  # 出怪间隔


func _spawn_enemy(eid: String, path_pts: PackedVector2Array) -> void:
	var e = preload("res://scripts/game/enemy.gd").new()
	e.name = "Enemy_" + eid
	e.add_to_group("enemies")
	add_child(e)
	e.setup(eid, path_pts)
	e.died.connect(_on_enemy_died)
	_enemies.append(e)


func _on_enemy_died(enemy) -> void:
	_enemies.erase(enemy)


func _build_tower(tid: String, pos: Vector2) -> void:
	var t = preload("res://scripts/game/tower.gd").new()
	t.name = "Tower_" + tid
	t.position = pos
	t.add_to_group("towers")
	add_child(t)
	t.setup(tid)
	t.tower_destroyed.connect(_on_tower_destroyed)
	# 挂攻击逻辑
	var atk = preload("res://scripts/game/tower_attack.gd").new()
	atk.name = "Attack"
	t.add_child(atk)
	atk.setup(t)
	_towers.append(t)


func _on_tower_destroyed(tower) -> void:
	_towers.erase(tower)


func _build_small_reactor(pos: Vector2) -> void:
	var dt := get_node("/root/DataTable")
	var cfg: Dictionary = dt.get_config("smallReactor")
	var lv1: Dictionary = cfg["upg"][0]
	var r = preload("res://scripts/game/reactor.gd").new()
	r.name = "SmallReactor"
	r.position = pos
	add_child(r)
	r.setup("R1", "小反应炉", false, float(lv1["hp"]), float(lv1["prod"]))
	r.reactor_destroyed.connect(_on_reactor_destroyed)
	_reactors.append(r)


func _on_main_reactor_destroyed(reactor) -> void:
	print("[M2] 主反应炉被摧毁，游戏失败！")
	_reactors.erase(reactor)


func _on_reactor_destroyed(reactor) -> void:
	_reactors.erase(reactor)


# ---- 查询接口（供 TargetingSystem / tower 等使用） ----

func get_enemies() -> Array:
	return _enemies


func get_towers() -> Array:
	return _towers


func get_reactors() -> Array:
	return _reactors


func get_status() -> Dictionary:
	var reactor_hp := -1.0
	for r in _reactors:
		if r.is_main:
			reactor_hp = r.hp
			break
	return {
		"enemies_alive": _enemies.size(),
		"towers": _towers.size(),
		"reactors": _reactors.size(),
		"current_wave": current_wave,
		"energy": energy,
		"reactor_hp": reactor_hp,
		"in_prep": in_prep,
	}
