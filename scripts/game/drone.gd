extends Node2D

## Drone — 无人机个体（D1/D2 战斗型 + D3 维修型）
## 行为：范围内巡逻 → 检测敌人主动迎击/维修阻挡塔 → 无目标返回核心回血。

signal drone_died(drone)

var core                    # 所属核心
var hp: float = 10.0
var max_hp: float = 10.0
var damage: float = 2.0
var heal: float = 0.0
var is_healer: bool = false
var chase_speed: float = 320.0
var attack_range: float = 60.0  # 近战攻击距离

var _dead: bool = false
var _state: String = "patrol"   # patrol / engage / heal / return
var _target = null
var _patrol_point: Vector2 = Vector2.ZERO
var _attack_cooldown: float = 0.0
var _patrol_timer: float = 0.0


func setup(c) -> void:
	core = c
	hp = core.drone_hp
	max_hp = hp
	damage = core.drone_damage
	heal = core.drone_heal
	is_healer = core.is_healer
	position = core.position
	_pick_new_patrol_point()
	_update_visual()


func _process(delta: float) -> void:
	if _dead or core == null or core.is_dead():
		return
	_attack_cooldown -= delta

	match _state:
		"patrol":
			_patrol(delta)
		"engage":
			_engage(delta)
		"heal":
			_heal_target(delta)
		"return":
			_return_to_core(delta)


func _patrol(delta: float) -> void:
	# 巡逻移动
	var to_point: Vector2 = _patrol_point - position
	if to_point.length() < 10.0:
		_pick_new_patrol_point()
		return
	position += to_point.normalized() * (chase_speed * 0.4) * delta

	# 检测目标
	if is_healer:
		# D3 维修：检测未满血阻挡塔
		var t = _find_damaged_tower()
		if t != null:
			_target = t
			_state = "heal"
	else:
		# D1/D2 迎击：检测核心范围内敌人
		var e = _find_enemy_in_range()
		if e != null:
			_target = e
			_state = "engage"

	# 无目标且 HP 不满 → 返回核心回血
	if hp < max_hp and _state == "patrol":
		if position.distance_to(core.position) > 30.0:
			_state = "return"


func _pick_new_patrol_point() -> void:
	# 在核心范围内随机取巡逻点（简化：随机方向 + 随机距离）
	var angle: float = randf() * TAU
	var dist: float = randf() * (core.core_range * 0.6)
	_patrol_point = core.position + Vector2(cos(angle), sin(angle)) * dist


func _engage(delta: float) -> void:
	if _target == null or not is_instance_valid(_target) or _target.is_dead():
		_target = null
		_state = "patrol"
		return
	var dist: float = position.distance_to(_target.position)
	if dist > attack_range:
		position += (_target.position - position).normalized() * chase_speed * delta
		return
	# 近战攻击
	if _attack_cooldown <= 0:
		if _target.has_method("take_damage"):
			_target.take_damage(damage)
			# 无人机首伤强制锁定：通知目标切换到本无人机
			if _target.has_method("on_drone_first_hit"):
				_target.on_drone_first_hit(self)
		_attack_cooldown = 0.7  # 攻击间隔
	# 战斗后 HP 不满可返回（简化：战斗中不回血）


func _heal_target(delta: float) -> void:
	if _target == null or not is_instance_valid(_target) or _target.is_dead():
		_target = null
		_state = "patrol"
		return
	# 目标已满血则停止
	if _target.hp >= _target.max_hp:
		_target = null
		_state = "patrol"
		return
	var dist: float = position.distance_to(_target.position)
	if dist > attack_range:
		position += (_target.position - position).normalized() * chase_speed * delta
		return
	# 维修：治疗目标，消耗自身 HP
	if _attack_cooldown <= 0:
		if _target.has_method("take_damage"):
			_target.hp = min(_target.max_hp, _target.hp + heal)
		hp -= heal  # 维修消耗自身 HP
		if hp <= 0:
			_die()
			return
		_attack_cooldown = 1.0


func _return_to_core(delta: float) -> void:
	var to_core: Vector2 = core.position - position
	if to_core.length() < 15.0:
		# 停靠核心，回血
		hp = min(max_hp, hp + 2.0 * delta)  # 2HP/s
		if hp >= max_hp:
			_state = "patrol"
			_pick_new_patrol_point()
		return
	position += to_core.normalized() * chase_speed * delta


func _find_enemy_in_range():
	var enemies := get_tree().get_nodes_in_group("enemies")
	var best = null
	var best_dist := INF
	for e in enemies:
		if e.is_dead():
			continue
		var d: float = core.position.distance_to(e.position)
		if d <= core.core_range and d < best_dist:
			best = e
			best_dist = d
	return best


func _find_damaged_tower():
	var towers := get_tree().get_nodes_in_group("towers")
	var best = null
	var best_ratio := 1.0
	for t in towers:
		if t.is_dead() or not t.can_be_attacked():
			continue
		if t.position.distance_to(core.position) > core.core_range:
			continue
		var ratio: float = t.hp / t.max_hp
		if ratio < best_ratio and ratio < 1.0:
			best = t
			best_ratio = ratio
	return best


func take_damage(amount: float) -> void:
	if _dead:
		return
	hp -= amount
	if hp <= 0:
		hp = 0
		_die()


func _die() -> void:
	_dead = true
	if core != null:
		core.on_drone_died(self)
	drone_died.emit(self)
	queue_free()


func is_dead() -> bool:
	return _dead


func _update_visual() -> void:
	var col := Color(0.8, 0.8, 0.2) if not is_healer else Color(0.3, 0.9, 0.5)
	var poly := Polygon2D.new()
	poly.polygon = _circle_polygon(8.0)
	poly.color = col
	add_child(poly)


func _circle_polygon(radius: float, segments: int = 12) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts
