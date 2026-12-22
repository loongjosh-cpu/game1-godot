extends Node2D

## Tower — 防御塔（M1 阶段仅实现 P1 能量炮塔）
## 自动攻击范围内最近的敌人。

var tower_id: String = "P1"
var level: int = 1
var range: float = 500.0
var damage: float = 5.0
var interval: float = 1.0

var _cooldown: float = 0.0


func setup(tid: String) -> void:
	tower_id = tid
	_apply_level(1)
	_update_visual()


func _apply_level(lv: int) -> void:
	level = lv
	var dt := get_node("/root/DataTable")
	var t: Dictionary = dt.get_tower(tower_id)
	var u: Dictionary = dt.get_tower_upgrade(tower_id, lv)
	if not u.is_empty():
		range = float(u.get("r", t.get("range", 500)))
		damage = float(u.get("d", t.get("dmg", 5)))
		interval = float(u.get("i", t.get("intv", 1000))) / 1000.0
	else:
		range = float(t.get("range", 500))
		damage = float(t.get("dmg", 5))
		interval = float(t.get("intv", 1000)) / 1000.0


func _process(delta: float) -> void:
	_cooldown -= delta
	if _cooldown > 0:
		return
	var target = _find_target()
	if target == null:
		return
	_attack(target)
	_cooldown = interval


func _find_target() -> Node2D:
	var enemies := get_tree().get_nodes_in_group("enemies")
	var best = null
	var best_dist := INF
	for e in enemies:
		if e.is_dead():
			continue
		var d := position.distance_to(e.position)
		if d <= range and d < best_dist:
			best = e
			best_dist = d
	return best


func _attack(target) -> void:
	target.take_damage(damage)
	# 简单攻击特效：一条瞬时线
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = Color(0.3, 1.0, 0.4)
	line.points = PackedVector2Array([Vector2.ZERO, to_local(target.position)])
	add_child(line)
	var tween := create_tween()
	tween.tween_property(line, "modulate:a", 0.0, 0.15)
	tween.tween_callback(line.queue_free)


func _update_visual() -> void:
	var dt := get_node("/root/DataTable")
	var t: Dictionary = dt.get_tower(tower_id)
	var color_str: String = str(t.get("color", "22cc66"))
	var c := Color(color_str)
	var base := Polygon2D.new()
	base.polygon = _circle_polygon(range)
	base.color = Color(c.r, c.g, c.b, 0.08)
	add_child(base)
	var body := Polygon2D.new()
	body.polygon = _square_polygon(24.0)
	body.color = c
	add_child(body)


func _circle_polygon(radius: float, segments: int = 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts


func _square_polygon(half: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half),
		Vector2(half, half), Vector2(-half, half)
	])
