extends Node

## TowerAttack — 塔的攻击逻辑（挂在塔节点上）
## 塔攻击范围内距离最近的敌人。M2 支持伤害型塔与治疗型塔（B5）。

var tower


func setup(t) -> void:
	tower = t


func _process(delta: float) -> void:
	if tower == null or tower.is_dead():
		return
	tower._cooldown -= delta
	if tower._cooldown > 0:
		return
	# 治疗型塔（B5）走治疗逻辑
	if tower.tower_id == "B5":
		_heal_tick()
		return
	# 伤害型塔
	var target = _find_target()
	if target == null:
		return
	_attack(target)
	tower._cooldown = tower.interval


func _find_target():
	var enemies := get_tree().get_nodes_in_group("enemies")
	var best = null
	var best_dist: float = INF
	for e in enemies:
		if e.is_dead():
			continue
		var d: float = tower.position.distance_to(e.position)
		if d <= tower.range and d < best_dist:
			best = e
			best_dist = d
	return best


func _attack(target) -> void:
	target.take_damage(tower.damage)
	# 攻击特效：一条瞬时线
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = Color(0.3, 1.0, 0.4)
	line.points = PackedVector2Array([Vector2.ZERO, tower.to_local(target.position)])
	tower.add_child(line)
	var tween: Tween = tower.create_tween()
	tween.tween_property(line, "modulate:a", 0.0, 0.15)
	tween.tween_callback(line.queue_free)


func _heal_tick() -> void:
	# B5 量子治疗塔：治疗范围内友方阻挡单位
	var towers := get_tree().get_nodes_in_group("towers")
	var best = null
	var best_ratio: float = 1.0
	for t in towers:
		if t == tower or t.is_dead() or t.tower_id == "B5":
			continue
		if not t.can_be_attacked():
			continue
		var d: float = tower.position.distance_to(t.position)
		if d > tower.range:
			continue
		var ratio: float = t.hp / t.max_hp
		if ratio < best_ratio:
			best = t
			best_ratio = ratio
	if best != null:
		best.hp = min(best.max_hp, best.hp + tower.damage)
	tower._cooldown = tower.interval
