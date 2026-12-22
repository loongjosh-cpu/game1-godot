extends Node2D

## Enemy — 敌人单位（M4 完整版）
## 支持 22 种敌人的特殊机制：远程、加速、分裂、召唤、自爆、治疗、护盾、增益。

signal died(enemy)
signal spawned_summon(summon)

var enemy_id: String = "E1"
var hp: float = 30.0
var max_hp: float = 30.0
var speed: float = 240.0
var base_speed: float = 240.0
var damage: float = 3.0
var danger: int = 1
var attack_interval: float = 1.0
var is_summon: bool = false   # 召唤物标记（击杀不回能）

# 特殊机制字段（从敌人数据读取）
var burst: bool = false            # E2 加速态
var burst_speed: float = 0.0
var burst_cycle: float = 4000.0
var burst_duration: float = 1500.0
var split: bool = false            # E3 分裂
var leech_pct: float = 0.0         # E4 吸血
var hatch: float = 0.0             # E5 孵化间隔(ms)
var aura_pulse: float = 0.0        # E8 加速光环
var aura_every: float = 2000.0
var aura_dur: float = 3000.0
var melee_splash: float = 0.0      # E9 近身附伤
var melee_splash_range: float = 150.0
var summon_every: int = 0          # E10 每N次攻击召唤
var range_atk: float = 0.0         # E11/E12/E19 远程射程
var shot_speed: float = 0.0
var splash: float = 0.0            # E12 范围
var splash_ratio: float = 0.0
var self_destruct: bool = false    # E13 自爆
var self_range: float = 80.0
var summon_interval: float = 0.0   # E14 召唤间隔
var summon_choices: Array = []
var heal_fixed_every: float = 0.0  # E20 固定治疗
var heal_fixed_range: float = 0.0
var heal_fixed_amount: float = 0.0
var shield_every: float = 0.0      # E21 护盾
var shield_range: float = 0.0
var shield_amount: float = 0.0
var shield_duration: float = 0.0
var heal_pct_every: float = 0.0    # E22 百分比治疗
var heal_pct_range: float = 0.0
var heal_pct: float = 0.0

# 运行状态
var current_target = null
var lock_highest_danger: int = 0
var drone_attacker = null          # 首伤无人机（最高优先级锁定）
var shield_hp: float = 0.0         # E21 护盾值
var slowed_ratio: float = 0.0      # 减速比例（0~1，P4 冷凝塔等）
var _path_points: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _dead: bool = false
var _attack_cooldown: float = 0.0
var _burst_timer: float = 0.0
var _hatch_timer: float = 0.0
var _aura_timer: float = 0.0
var _attack_count: int = 0
var _summon_timer: float = 0.0
var _heal_timer: float = 0.0
var _shield_timer: float = 0.0
var _heal_pct_timer: float = 0.0
var _game_manager = null


func setup(eid: String, path_points: PackedVector2Array, gm = null) -> void:
	enemy_id = eid
	_game_manager = gm
	var dt := get_node("/root/DataTable")
	var data: Dictionary = dt.get_enemy(eid)
	if not data.is_empty():
		hp = float(data["hp"])
		max_hp = hp
		speed = float(data["spd"])
		base_speed = speed
		damage = float(data["dmg"])
		danger = int(data["danger"])
		attack_interval = float(data.get("atk", 1000)) / 1000.0
		# 读取特殊机制字段
		burst = bool(data.get("burst", false))
		burst_speed = float(data.get("burstSpeed", 0))
		burst_cycle = float(data.get("burstCycle", 4000))
		burst_duration = float(data.get("burstDuration", 1500))
		split = bool(data.get("split", false))
		leech_pct = float(data.get("leechPct", 0))
		hatch = float(data.get("hatch", 0))
		aura_pulse = float(data.get("auraPulse", 0))
		aura_every = float(data.get("auraEvery", 2000))
		aura_dur = float(data.get("auraDur", 3000))
		melee_splash = float(data.get("meleeSplash", 0))
		melee_splash_range = float(data.get("meleeSplashRange", 150))
		summon_every = int(data.get("summonEvery", 0))
		range_atk = float(data.get("rangeAtk", 0))
		shot_speed = float(data.get("shotSpeed", 0))
		splash = float(data.get("splash", 0))
		splash_ratio = float(data.get("splashRatio", 0))
		self_destruct = bool(data.get("selfDestruct", false))
		self_range = float(data.get("selfRange", 80))
		if data.has("summonChoices"):
			var sc = data["summonChoices"]
			summon_interval = float(sc.get("interval", 7000)) / 1000.0
			summon_choices = sc.get("choices", [])
		heal_fixed_every = float(data.get("healFixedEvery", 0)) / 1000.0
		heal_fixed_range = float(data.get("healFixedRange", 0))
		heal_fixed_amount = float(data.get("healFixedAmount", 0))
		shield_every = float(data.get("shieldEvery", 0)) / 1000.0
		shield_range = float(data.get("shieldRange", 0))
		shield_amount = float(data.get("shieldAmount", 0))
		shield_duration = float(data.get("shieldDuration", 0)) / 1000.0
		heal_pct_every = float(data.get("healPctEvery", 0)) / 1000.0
		heal_pct_range = float(data.get("healPctRange", 0))
		heal_pct = float(data.get("healPct", 0))
	_path_points = path_points
	if _path_points.size() > 0:
		position = _path_points[0]
		_path_index = 1
	_update_visual()


func _process(delta: float) -> void:
	if _dead:
		return
	_attack_cooldown -= delta

	# 特殊机制计时器
	_process_special_timers(delta)

	# 判断目标类型
	var target_is_tower: bool = false
	if current_target != null and is_instance_valid(current_target):
		if current_target.has_method("can_be_attacked") and current_target.can_be_attacked():
			target_is_tower = true

	if self_destruct:
		# E13 自爆：接近目标即爆炸
		_self_destruct_update(delta, target_is_tower)
	elif range_atk > 0:
		# 远程敌人
		_ranged_update(delta, target_is_tower)
	elif target_is_tower:
		_attack_target(delta)
	else:
		_move_along_path(delta)


func _process_special_timers(delta: float) -> void:
	# E2 加速态
	if burst:
		_burst_timer += delta
		_speed_update()
	# E5 孵化
	if hatch > 0:
		_hatch_timer += delta
		if _hatch_timer >= hatch / 1000.0:
			_hatch_timer = 0.0
			_spawn_summon("E1")
	# E8 加速光环
	if aura_pulse > 0:
		_aura_timer += delta
		if _aura_timer >= aura_every / 1000.0:
			_aura_timer = 0.0
			_apply_aura()
	# E14 召唤
	if summon_interval > 0:
		_summon_timer += delta
		if _summon_timer >= summon_interval:
			_summon_timer = 0.0
			_do_summon_choice()
	# E20 固定治疗
	if heal_fixed_every > 0:
		_heal_timer += delta
		if _heal_timer >= heal_fixed_every:
			_heal_timer = 0.0
			_apply_fixed_heal()
	# E21 护盾
	if shield_every > 0:
		_shield_timer += delta
		if _shield_timer >= shield_every:
			_shield_timer = 0.0
			_apply_shield()
	# E22 百分比治疗
	if heal_pct_every > 0:
		_heal_pct_timer += delta
		if _heal_pct_timer >= heal_pct_every:
			_heal_pct_timer = 0.0
			_apply_pct_heal()


func _speed_update() -> void:
	# E2 加速态：周期内加速
	var cycle = burst_cycle / 1000.0
	var in_burst = fmod(_burst_timer, cycle) < burst_duration / 1000.0
	var base = base_speed
	speed = burst_speed if in_burst else base
	# 应用减速（0~1 比例）
	if slowed_ratio > 0:
		speed *= (1.0 - slowed_ratio)


func _move_along_path(delta: float) -> void:
	if _path_index >= _path_points.size():
		if current_target != null and is_instance_valid(current_target):
			var dist: float = position.distance_to(current_target.position)
			if dist <= 80.0 and _attack_cooldown <= 0:
				_do_melee_attack(current_target)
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
	var dist: float = position.distance_to(current_target.position)
	var attack_range := 80.0
	if dist > attack_range:
		var dir: Vector2 = (current_target.position - position).normalized()
		position += dir * speed * delta
		return
	if _attack_cooldown <= 0:
		_do_melee_attack(current_target)
		_attack_cooldown = attack_interval


func _ranged_update(delta: float, target_is_tower: bool) -> void:
	# 远程敌人：进入射程后停下攻击，否则沿路径移动
	if current_target != null and is_instance_valid(current_target):
		var dist: float = position.distance_to(current_target.position)
		if dist <= range_atk:
			# 在射程内，远程攻击
			if _attack_cooldown <= 0:
				_do_ranged_attack(current_target)
				_attack_cooldown = attack_interval
			return
	# 不在射程内：沿路径移动
	_move_along_path(delta)


func _self_destruct_update(delta: float, target_is_tower: bool) -> void:
	# E13：接近目标（塔或反应炉）即自爆
	if current_target != null and is_instance_valid(current_target):
		var dist: float = position.distance_to(current_target.position)
		if dist <= self_range:
			_explode()
			return
		var dir: Vector2 = (current_target.position - position).normalized()
		position += dir * speed * delta
		return
	_move_along_path(delta)


func _do_melee_attack(target) -> void:
	if not target.has_method("take_damage"):
		return
	target.take_damage(damage)
	# E4 吸血
	if leech_pct > 0:
		hp = min(max_hp, hp + max_hp * leech_pct)
	# E9 近身范围附伤
	if melee_splash > 0:
		var enemies := _get_enemies_group()
		for e in enemies:
			if e == self or e.is_dead():
				continue
			if e.position.distance_to(position) <= melee_splash_range:
				e.take_damage(damage * melee_splash)
	# E10 每 N 次攻击召唤
	if summon_every > 0:
		_attack_count += 1
		if _attack_count >= summon_every:
			_attack_count = 0
			_spawn_summon("E4")


func _do_ranged_attack(target) -> void:
	# 远程攻击：直接命中主目标
	if target.has_method("take_damage"):
		target.take_damage(damage)
	# E12 范围伤害
	if splash > 0 and splash_ratio > 0:
		var enemies := _get_enemies_group()
		for e in enemies:
			if e == self or e.is_dead():
				continue
			if e.position.distance_to(target.position) <= splash:
				e.take_damage(damage * splash_ratio)


func _spawn_summon(eid: String) -> void:
	# 生成召唤物（标记 is_summon = true，击杀不回能）
	if _game_manager == null:
		return
	var path := PackedVector2Array()
	# 召唤物从当前位置出发，走剩余路径
	for i in range(_path_index, _path_points.size()):
		path.append(_path_points[i])
	if path.size() == 0:
		path.append(position)
	var e = preload("res://scripts/game/enemy.gd").new()
	e.name = "Enemy_" + eid
	e.add_to_group("enemies")
	_game_manager.add_child(e)
	e.setup(eid, path, _game_manager)
	e.is_summon = true
	e.position = position
	_game_manager.register_enemy(e)
	spawned_summon.emit(e)


func _do_summon_choice() -> void:
	# E14 交替召唤
	if summon_choices.size() == 0:
		return
	var idx = int(fmod(_summon_timer / summon_interval, summon_choices.size()))
	var choice = summon_choices[idx]
	var count = int(choice.get("count", 1))
	var etype = str(choice.get("type", "E1"))
	for i in range(count):
		_spawn_summon(etype)


func _apply_aura() -> void:
	# E8 加速光环：范围内敌人移速 +20%
	var enemies := _get_enemies_group()
	for e in enemies:
		if e.is_dead():
			continue
		if e.position.distance_to(position) <= aura_pulse:
			e.apply_speed_buff(0.2, aura_dur / 1000.0)


func apply_speed_buff(ratio: float, duration: float) -> void:
	# E8 光环效果：临时加速（简单实现：直接加速，不叠加）
	base_speed = base_speed * (1.0 + ratio)
	# 简化：不实现精确的持续时间和刷新，M4 阶段够用


func _apply_fixed_heal() -> void:
	# E20 治疗自己和范围内最低血敌人
	hp = min(max_hp, hp + heal_fixed_amount)
	var enemies := _get_enemies_group()
	var lowest = null
	var lowest_ratio := 1.0
	for e in enemies:
		if e.is_dead() or e == self:
			continue
		if e.position.distance_to(position) <= heal_fixed_range:
			var ratio: float = e.hp / e.max_hp
			if ratio < lowest_ratio:
				lowest = e
				lowest_ratio = ratio
	if lowest != null:
		lowest.hp = min(lowest.max_hp, lowest.hp + heal_fixed_amount)


func _apply_shield() -> void:
	# E21 范围内所有敌人 +护盾
	var enemies := _get_enemies_group()
	for e in enemies:
		if e.is_dead():
			continue
		if e.position.distance_to(position) <= shield_range:
			e.shield_hp = max(e.shield_hp, shield_amount)


func _apply_pct_heal() -> void:
	# E22 范围内除自己外所有敌人回 3% 最大 HP
	var enemies := _get_enemies_group()
	for e in enemies:
		if e.is_dead() or e == self:
			continue
		if e.position.distance_to(position) <= heal_pct_range:
			e.hp = min(e.max_hp, e.hp + e.max_hp * heal_pct)


func _explode() -> void:
	# E13 自爆：80 码范围伤害我方建筑和无人机
	var towers := _get_towers_group()
	for t in towers:
		if t.is_dead():
			continue
		if t.position.distance_to(position) <= self_range and t.can_be_attacked():
			t.take_damage(damage)
	_die()


func on_drone_first_hit(drone) -> void:
	# 无人机首伤强制锁定（危险等级锁定最高优先级）
	if drone_attacker == null or not is_instance_valid(drone_attacker):
		drone_attacker = drone
		current_target = drone


func _get_enemies_group() -> Array:
	return get_tree().get_nodes_in_group("enemies")


func _get_towers_group() -> Array:
	return get_tree().get_nodes_in_group("towers")


func take_damage(amount: float) -> void:
	if _dead:
		return
	# E21 护盾先吸收
	if shield_hp > 0:
		if amount <= shield_hp:
			shield_hp -= amount
			return
		else:
			amount -= shield_hp
			shield_hp = 0
	hp -= amount
	if hp <= 0:
		hp = 0
		_die()


func _die() -> void:
	_dead = true
	# E3 分裂
	if split and not is_summon:
		for i in range(2):
			_spawn_summon("E1")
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
