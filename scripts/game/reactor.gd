extends Node2D

## Reactor — 主反应炉
## 拥有 HP 和能源产出。敌人到达后持续攻击掉血，HP 归零游戏失败。

signal reactor_destroyed

var hp: float = 120.0
var max_hp: float = 120.0
var production: float = 4.0  # 能源/秒

var _energy: float = 0.0
var _attackers: Array = []


func _ready() -> void:
	var dt := get_node("/root/DataTable")
	var cfg = dt.get_config("mainReactor")
	if cfg is Dictionary:
		var lv1 = cfg["upg"][0]
		hp = float(lv1["hp"])
		max_hp = hp
		production = float(lv1["prod"])
	_update_visual()


func _process(delta: float) -> void:
	# 能源产出
	_energy += production * delta
	# 敌人攻击
	for a in _attackers:
		if is_instance_valid(a) and not a.is_dead():
			hp -= a.damage * delta
	if hp <= 0:
		hp = 0
		reactor_destroyed.emit()
		set_process(false)


func get_energy() -> float:
	return _energy


func _on_body_entered(enemy) -> void:
	if not _attackers.has(enemy):
		_attackers.append(enemy)


func _on_body_exited(enemy) -> void:
	_attackers.erase(enemy)


func _update_visual() -> void:
	var poly := Polygon2D.new()
	poly.polygon = _circle_polygon(60.0)
	poly.color = Color(1.0, 0.35, 0.35)
	add_child(poly)


func _circle_polygon(radius: float, segments: int = 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts
