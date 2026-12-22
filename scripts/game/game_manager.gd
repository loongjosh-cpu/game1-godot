extends Node2D

## GameManager — 游戏编排（M3）
## 整合地图、飞船、三类塔、危险等级锁定、波次、反应炉（主+小）、经济系统。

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
const REACTOR_MIN_DISTANCE := 1000.0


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
	var main_reactor = preload("res://scripts/game/reactor.gd").new()
	main_reactor.name = "MainReactor"
	main_reactor.position = map_renderer.get_reactor_pos()
	add_child(main_reactor)
	main_reactor.setup("R0", "主反应炉", true)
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
	prep_timer = 3.0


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
		if _enemies.size() == 0 and wave_active:
			wave_active = false
			current_wave += 1
			if current_wave < waves.size():
				_enter_prep()
			else:
				print("[M3] 全部波次完成！")
		return
	spawn_timer -= delta
	if spawn_timer <= 0:
		var info = wave_spawn_queue.pop_front()
		_spawn_enemy(info["id"], info["path"])
		spawn_timer = 0.8


func _spawn_enemy(eid: String, path_pts: PackedVector2Array) -> void:
	var e = preload("res://scripts/game/enemy.gd").new()
	e.name = "Enemy_" + eid
	e.add_to_group("enemies")
	add_child(e)
	e.setup(eid, path_pts, self)
	e.died.connect(_on_enemy_died)
	_enemies.append(e)


func register_enemy(e) -> void:
	# 供召唤物注册（召唤物不回能）
	e.died.connect(_on_enemy_died)
	_enemies.append(e)


func _on_enemy_died(enemy) -> void:
	_enemies.erase(enemy)
	# 击杀回能：威胁成本 × 3（召唤物不回能）
	if enemy.is_summon:
		return
	var dt := get_node("/root/DataTable")
	var cost: int = dt.get_threat_cost(enemy.enemy_id)
	var reward: float = cost * 3.0
	energy = min(energy + reward, float(dt.get_config("economy.cap")))


# ---- 塔建造/升级/出售（M3 经济） ----

func build_tower(tid: String, pos: Vector2) -> bool:
	var dt := get_node("/root/DataTable")
	var t: Dictionary = dt.get_tower(tid)
	var cost := float(t.get("cost", 0))
	if energy < cost:
		return false
	energy -= cost
	if str(t.get("type", "path")) == "drone":
		_build_drone_core(tid, pos)
	else:
		_build_tower(tid, pos)
	return true


func _build_drone_core(cid: String, pos: Vector2) -> void:
	var c = preload("res://scripts/game/drone_core.gd").new()
	c.name = "DroneCore_" + cid
	c.position = pos
	c.add_to_group("towers")
	add_child(c)
	c.setup(cid, self)
	c.core_destroyed.connect(_on_drone_core_destroyed)
	_towers.append(c)


func _on_drone_core_destroyed(core) -> void:
	_towers.erase(core)


func _build_tower(tid: String, pos: Vector2) -> void:
	var t = preload("res://scripts/game/tower.gd").new()
	t.name = "Tower_" + tid
	t.position = pos
	t.add_to_group("towers")
	add_child(t)
	t.setup(tid)
	t.tower_destroyed.connect(_on_tower_destroyed)
	var atk = preload("res://scripts/game/tower_attack.gd").new()
	atk.name = "Attack"
	t.add_child(atk)
	atk.setup(t)
	_towers.append(t)


func upgrade_tower(tower) -> bool:
	var dt := get_node("/root/DataTable")
	var u: Dictionary = dt.get_tower_upgrade(tower.tower_id, tower.level + 1)
	if u.is_empty():
		return false
	var cost := float(u.get("c", 0))
	if energy < cost:
		return false
	energy -= cost
	tower._apply_level(tower.level + 1)
	return true


func sell_tower(tower) -> void:
	# 回收 50% 建造+升级投入（M3 简化：回收基础费的 50%）
	var dt := get_node("/root/DataTable")
	var t: Dictionary = dt.get_tower(tower.tower_id)
	var cost := float(t.get("cost", 0))
	energy += cost * 0.5
	_towers.erase(tower)
	tower.queue_free()


func _on_tower_destroyed(tower) -> void:
	_towers.erase(tower)


# ---- 反应炉建造/升级（M3 经济） ----

func build_small_reactor(pos: Vector2) -> bool:
	var dt := get_node("/root/DataTable")
	var cfg: Dictionary = dt.get_config("smallReactor")
	var max_count := int(cfg.get("maxCount", 5))
	# 检查数量上限
	if _reactors.size() >= max_count + 1:  # +1 是主反应炉
		return false
	# 检查 1000 码间距
	if not _check_reactor_distance(pos):
		return false
	var cost := float(cfg.get("cost", 200))
	if energy < cost:
		return false
	energy -= cost
	var r = preload("res://scripts/game/reactor.gd").new()
	r.name = "SmallReactor"
	r.position = pos
	add_child(r)
	r.setup("R1", "小反应炉", false)
	r.reactor_destroyed.connect(_on_reactor_destroyed)
	_reactors.append(r)
	return true


func _check_reactor_distance(pos: Vector2) -> bool:
	for r in _reactors:
		if r.is_dead():
			continue
		if pos.distance_to(r.position) < REACTOR_MIN_DISTANCE:
			return false
	return true


func upgrade_reactor(reactor) -> bool:
	if not reactor.can_upgrade():
		return false
	var cost: float = reactor.get_upgrade_cost()
	if energy < cost:
		return false
	energy -= cost
	reactor.upgrade()
	return true


func _on_main_reactor_destroyed(reactor) -> void:
	print("[M3] 主反应炉被摧毁，游戏失败！")
	_reactors.erase(reactor)


func _on_reactor_destroyed(reactor) -> void:
	_reactors.erase(reactor)


# ---- 查询接口 ----

func get_enemies() -> Array:
	return _enemies


func get_towers() -> Array:
	return _towers


func get_reactors() -> Array:
	return _reactors


func get_status() -> Dictionary:
	var reactor_hp := -1.0
	var main_level := 0
	for r in _reactors:
		if r.is_main:
			reactor_hp = r.hp
			main_level = r.level
			break
	return {
		"enemies_alive": _enemies.size(),
		"towers": _towers.size(),
		"reactors": _reactors.size(),
		"current_wave": current_wave,
		"energy": energy,
		"reactor_hp": reactor_hp,
		"main_level": main_level,
		"in_prep": in_prep,
	}
