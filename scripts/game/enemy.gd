extends Node2D

## Enemy — 敌人单位
## M2：沿路径移动 + 危险等级锁定目标 + 攻击目标（阻挡塔/反应炉）+ 掉血/死亡。

signal died(enemy)

var enemy_id: String = "E1"
var hp: float = 30.0
var max_hp: float = 30.0
var speed: float = 240.0
var damage: float = 3.0
var danger: int = 1
var attack_interval: float = 1.0  # 攻击间隔（秒）

# 危险等级锁定相关（由 TargetingSystem 每帧更新）
var current_target = null        # 当前锁定目标（塔或反应炉）
var lock_highest_danger: int = 0 # 历史最高危险等级

var _path_points: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _dead: bool = false
var _attack_cooldown: float = 0.0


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
		attack_interval = float(data.get("atk", 1000)) / 1000.0
	_path_points = path_points
	if _path_points.size() > 0:
		position = _path_points[0]
		_path_index = 1
	_update_visual()


func _process(delta: float) -> void:
	if _dead:
		return
	_attack_cooldown -= delta

	# 判断当前锁定目标类型
	var target_is_tower: bool = false
	if current_target != null and is_instance_valid(current_target):
		# 阻挡塔/无人机核心（有 danger 属性）才是需要停下攻击的目标
		if current_target.has_method("can_be_attacked") and current_target.can_be_attacked():
			target_is_tower = true

	if target_is_tower:
		# 锁定阻挡塔/无人机核心：靠近并攻击
		_attack_target(delta)
	else:
		# 锁定反应炉（兜底）或无目标：沿路径移动（路径终点即反应炉）
		_move_along_path(delta)


func _move_along_path(delta: float) -> void:
	if _path_index >= _path_points.size():
		# 已到达路径终点（反应炉位置），持续攻击当前目标（反应炉）
		if current_target != null and is_instance_valid(current_target):
			var dist: float = position.distance_to(current_target.position)
			if dist <= 80.0 and _attack_cooldown <= 0:
				if current_target.has_method("take_damage"):
					current_target.take_damage(damage)
				_attack_cooldown = attack_interval
		return
	var target: Vector2 = _path_points[_path_index]
	var to_target: Vector2 = target - position
	var step: float = speed * delta
	if to_target.length() <= step:
		position = target
		_path_index += 1
	else:
		position += to_target.normalized() * step


func _attack_target(delta: float) -> void:
	# 近战攻击：需靠近目标
	var dist: float = position.distance_to(current_target.position)
	var attack_range := 80.0  # 近战攻击距离
	if dist > attack_range:
		# 靠近目标
		var dir: Vector2 = (current_target.position - position).normalized()
		position += dir * speed * delta
		return
	# 在攻击距离内，按间隔攻击
	if _attack_cooldown <= 0:
		if current_target.has_method("take_damage"):
			current_target.take_damage(damage)
		_attack_cooldown = attack_interval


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


func is_dead() -> bool:
	return _dead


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
