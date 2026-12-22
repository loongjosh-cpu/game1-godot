extends Node2D

## Tower — 防御塔（三类：path 路径塔 / block 阻挡塔 / drone 无人机核心）
## M2：完整属性 + 危险等级 + 受击死亡。攻击逻辑见 tower_attack.gd。

signal tower_destroyed(tower)

var tower_id: String = "P1"
var tower_type: String = "path"
var level: int = 1
var range: float = 500.0
var damage: float = 5.0
var interval: float = 1.0
var hp: float = -1.0          # -1 表示无 HP（路径塔不可被攻击）
var max_hp: float = -1.0
var danger: int = 0           # 危险等级：路径塔=0，阻挡塔/无人机核心=1~3
var t_size: float = 45.0

var _cooldown: float = 0.0
var _dead: bool = false


func setup(tid: String) -> void:
	tower_id = tid
	var dt := get_node("/root/DataTable")
	var t: Dictionary = dt.get_tower(tid)
	tower_type = str(t.get("type", "path"))
	t_size = float(t.get("tSize", 45.0))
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
		hp = float(u.get("hp", t.get("hp", -1)))
		danger = int(u.get("danger", t.get("danger", 0)))
		if hp > 0:
			max_hp = hp
	else:
		range = float(t.get("range", 500))
		damage = float(t.get("dmg", 5))
		interval = float(t.get("intv", 1000)) / 1000.0
		hp = float(t.get("hp", -1))
		danger = int(t.get("danger", 0))
		if hp > 0:
			max_hp = hp


func take_damage(amount: float) -> void:
	if _dead or hp < 0:
		return
	hp -= amount
	if hp <= 0:
		hp = 0
		_die()


func _die() -> void:
	_dead = true
	tower_destroyed.emit(self)
	queue_free()


func is_dead() -> bool:
	return _dead


func can_be_attacked() -> bool:
	return hp >= 0


func _update_visual() -> void:
	var dt := get_node("/root/DataTable")
	var t: Dictionary = dt.get_tower(tower_id)
	var color_str: String = str(t.get("color", "22cc66"))
	var c := Color(color_str)
	# 范围圈（半透明）
	var base := Polygon2D.new()
	base.polygon = _circle_polygon(range)
	base.color = Color(c.r, c.g, c.b, 0.08)
	add_child(base)
	# 塔身
	var body := Polygon2D.new()
	body.polygon = _square_polygon(t_size * 0.5)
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
