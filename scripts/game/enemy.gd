extends Node2D

## Enemy — 敌人单位
## 沿 paths 路径从出生点移动到反应炉。M1 阶段：仅实现直线沿路径移动 + 掉血/死亡。

signal died(enemy)

var enemy_id: String = "E1"
var hp: float = 30.0
var max_hp: float = 30.0
var speed: float = 240.0
var damage: float = 3.0
var danger: int = 1

var _path_points: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _dead: bool = false


func setup(eid: String, path_points: PackedVector2Array) -> void:
	enemy_id = eid
	var dt := get_node("/root/DataTable")
	var data: Dictionary = dt.get_enemy(eid)
	if not data.is_empty():
		hp = float(data["hp"])
		max_hp = hp
		speed = float(data["spd"])
		damage = float(data["dmg"])
		danger = int(data["danger"])
	_path_points = path_points
	if _path_points.size() > 0:
		position = _path_points[0]
		_path_index = 1
	_update_visual()


func _process(delta: float) -> void:
	if _dead or _path_index >= _path_points.size():
		return
	var target := _path_points[_path_index]
	var to_target := target - position
	var step := speed * delta
	if to_target.length() <= step:
		position = target
		_path_index += 1
	else:
		position += to_target.normalized() * step


func take_damage(amount: float) -> void:
	if _dead:
		return
	hp -= amount
	if hp <= 0:
		hp = 0
		_die()


func _die() -> void:
	_dead = true
	died.emit(self)
	queue_free()


func _update_visual() -> void:
	var dt := get_node("/root/DataTable")
	var data: Dictionary = dt.get_enemy(enemy_id)
	var color_str: String = str(data.get("color", "e94560"))
	var c := Color(color_str)
	var poly := Polygon2D.new()
	poly.polygon = _circle_polygon(16.0)
	poly.color = c
	add_child(poly)


func _circle_polygon(radius: float, segments: int = 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts


func is_dead() -> bool:
	return _dead
