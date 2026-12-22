extends Node2D

## Reactor — 反应炉（主反应炉 + 小反应炉）
## 拥有 HP、能源产出和升级。敌人锁定后靠近攻击掉血。危险等级固定 3（全图兜底）。

signal reactor_destroyed(reactor)

var reactor_id: String = "R0"
var reactor_name: String = "主反应炉"
var is_main: bool = false
var level: int = 1
var hp: float = 120.0
var max_hp: float = 120.0
var production: float = 4.0   # 能源/秒
var danger: int = 3            # 反应炉标称危险固定 3

var _dead: bool = false


func setup(rid: String, rname: String, main: bool) -> void:
	reactor_id = rid
	reactor_name = rname
	is_main = main
	_apply_level(1)


func _apply_level(lv: int) -> void:
	level = lv
	var dt := get_node("/root/DataTable")
	var key := "mainReactor" if is_main else "smallReactor"
	var cfg: Dictionary = dt.get_config(key)
	var upg: Array = cfg.get("upg", [])
	if lv >= 1 and lv <= upg.size():
		var u: Dictionary = upg[lv - 1]
		hp = float(u.get("hp", hp))
		max_hp = hp
		production = float(u.get("prod", production))
	_update_visual()


func can_upgrade() -> bool:
	var dt := get_node("/root/DataTable")
	var key := "mainReactor" if is_main else "smallReactor"
	var cfg: Dictionary = dt.get_config(key)
	var upg: Array = cfg.get("upg", [])
	return level < upg.size()


func get_upgrade_cost() -> float:
	if not can_upgrade():
		return -1.0
	var dt := get_node("/root/DataTable")
	var key := "mainReactor" if is_main else "smallReactor"
	var cfg: Dictionary = dt.get_config(key)
	var upg: Array = cfg.get("upg", [])
	var next: Dictionary = upg[level]  # level 是当前等级，next 是下一级（索引 = level）
	return float(next.get("c", 0))


func upgrade() -> bool:
	if not can_upgrade():
		return false
	_apply_level(level + 1)
	return true


func take_damage(amount: float) -> void:
	if _dead:
		return
	hp -= amount
	if hp <= 0:
		hp = 0
		_dead = true
		reactor_destroyed.emit(self)
		queue_free()


func is_dead() -> bool:
	return _dead


func _update_visual() -> void:
	# 清理旧图形
	for c in get_children():
		c.queue_free()
	var radius := 60.0 if is_main else 40.0
	var col := Color(1.0, 0.35, 0.35) if is_main else Color(1.0, 0.6, 0.3)
	var poly := Polygon2D.new()
	poly.polygon = _circle_polygon(radius)
	poly.color = col
	add_child(poly)


func _circle_polygon(radius: float, segments: int = 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts
