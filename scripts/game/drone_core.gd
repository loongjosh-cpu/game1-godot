extends Node2D

## DroneCore — 无人机制造核心（D1 蜂群巢 / D2 重装巢 / D3 维修巢）
## 管理核心 HP、危险等级、驻军上限、产速、补员耗能。生产并管理无人机。

signal core_destroyed(core)

var core_id: String = "D1"
var core_name: String = "蜂群巢"
var tower_type: String = "drone"  # 供 targeting_system 识别为无人机核心
var tower_id: String = "D1"        # 别名，供统一访问
var range: float = 700.0           # 别名 = core_range（供 targeting 统一用）
var level: int = 1
var core_hp: float = 120.0
var core_max_hp: float = 120.0
var danger: int = 1
var max_drones: int = 13
var drone_hp: float = 10.0
var drone_damage: float = 2.0
var drone_heal: float = 0.0       # D3 治疗量
var core_range: float = 700.0
var prod_time: float = 5.0        # 产速（秒/架）
var drone_cost: int = 2           # 补员耗能/架
var is_healer: bool = false       # D3 是否维修型

var _drones: Array = []
var _dead: bool = false
var _prod_timer: float = 0.0
var _game_manager = null


func setup(cid: String, gm = null) -> void:
	core_id = cid
	tower_id = cid
	_game_manager = gm
	var dt := get_node("/root/DataTable")
	var t: Dictionary = dt.get_tower(cid)
	core_name = str(t.get("name", cid))
	is_healer = (cid == "D3")
	drone_cost = int(t.get("droneCost", 2))
	_apply_level(1)
	range = core_range
	_update_visual()
	# 首次建造立即产出一架
	_spawn_drone()


func _apply_level(lv: int) -> void:
	level = lv
	var dt := get_node("/root/DataTable")
	var u: Dictionary = dt.get_tower_upgrade(core_id, lv)
	if not u.is_empty():
		core_hp = float(u.get("coreHp", core_hp))
		core_max_hp = core_hp
		danger = int(u.get("danger", danger))
		max_drones = int(u.get("md", max_drones))
		drone_hp = float(u.get("hp", drone_hp))
		drone_damage = float(u.get("d", drone_damage))
		drone_heal = float(u.get("hl", 0))
		core_range = float(u.get("r", core_range))
		prod_time = float(u.get("prod", 5000)) / 1000.0


func _process(delta: float) -> void:
	if _dead:
		return
	# 生产无人机（补员）
	if _drones.size() < max_drones:
		_prod_timer += delta
		if _prod_timer >= prod_time:
			_prod_timer = 0.0
			if _try_spend_drone_cost():
				_spawn_drone()
			# 能量不足则保留生产进度（下次能量足够继续）


func _try_spend_drone_cost() -> bool:
	if _game_manager == null:
		return true
	if _game_manager.energy >= drone_cost:
		_game_manager.energy -= drone_cost
		return true
	return false


func _spawn_drone() -> void:
	var d = preload("res://scripts/game/drone.gd").new()
	d.name = "Drone"
	add_child(d)
	d.setup(self)
	_drones.append(d)


func on_drone_died(drone) -> void:
	_drones.erase(drone)


func take_damage(amount: float) -> void:
	if _dead:
		return
	core_hp -= amount
	if core_hp <= 0:
		core_hp = 0
		_die()


func _die() -> void:
	_dead = true
	# 核心被摧毁，无人机全部失联销毁
	for d in _drones:
		if is_instance_valid(d):
			d.queue_free()
	_drones.clear()
	core_destroyed.emit(self)
	queue_free()


func is_dead() -> bool:
	return _dead


func can_be_attacked() -> bool:
	return true  # 无人机核心可被攻击


func _update_visual() -> void:
	var dt := get_node("/root/DataTable")
	var t: Dictionary = dt.get_tower(core_id)
	var color_str: String = str(t.get("color", "ffcc44"))
	var c := Color(color_str)
	# 范围圈
	var base := Polygon2D.new()
	base.polygon = _circle_polygon(core_range)
	base.color = Color(c.r, c.g, c.b, 0.08)
	add_child(base)
	# 核心本体（六边形）
	var body := Polygon2D.new()
	body.polygon = _hexagon_polygon(35.0)
	body.color = c
	add_child(body)


func _circle_polygon(radius: float, segments: int = 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts


func _hexagon_polygon(radius: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(6):
		var a := TAU * float(i) / 6.0 + PI / 6.0
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts
