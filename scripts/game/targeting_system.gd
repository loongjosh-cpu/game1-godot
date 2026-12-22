extends Node

## TargetingSystem — 危险等级锁定系统 v2
## 严格按 GDD 5.2 实现敌人锁定逻辑：
##   优先级：无人机首伤强制锁定 ＞ 范围内合格阻挡塔 ＞ 最近的存活反应炉
## 阻挡塔内部：危险等级降序 → 同级距离升序
## 含历史最高危险锁定、层级切换、目标摧毁重判。

var game_manager


func setup(gm) -> void:
	game_manager = gm


func _process(delta: float) -> void:
	if game_manager == null:
		return
	for e in game_manager.get_enemies():
		if e.is_dead():
			continue
		_update_enemy_target(e)


func _update_enemy_target(e) -> void:
	# 1. 无人机首伤强制锁定（M4 实现，M2 预留：无人机组）
	var drone = _find_drone_attacker(e)
	if drone != null:
		e.current_target = drone
		return

	# 2. 范围内合格阻挡塔
	var candidates := _find_block_towers(e)
	if candidates.size() > 0:
		# 危险等级降序，同级距离升序
		candidates.sort_custom(func(a, b):
			if a.danger != b.danger:
				return a.danger > b.danger
			return e.position.distance_to(a.position) < e.position.distance_to(b.position)
		)
		var best = candidates[0]
		# 历史最高危险锁定：只允许更高危险塔切换，同级/低级不改
		if best.danger > e.lock_highest_danger:
			e.lock_highest_danger = best.danger
			e.current_target = best
		elif e.current_target == null or not is_instance_valid(e.current_target):
			# 没有当前目标，或目标已失效 → 锁定
			e.lock_highest_danger = best.danger
			e.current_target = best
		# 否则：保持当前锁定（同级/低级不抢）
		return

	# 3. 没有合格阻挡塔 → 最近的存活反应炉兜底
	var reactor = _find_nearest_reactor(e)
	e.current_target = reactor


func _find_drone_attacker(e):
	# 无人机首伤强制锁定：返回敌人当前被首伤的无人机（若仍存活）
	if e.drone_attacker != null and is_instance_valid(e.drone_attacker) and not e.drone_attacker.is_dead():
		return e.drone_attacker
	# 无人机死亡/失效 → 清空，重新扫描
	e.drone_attacker = null
	return null


func _find_block_towers(e) -> Array:
	var result: Array = []
	var towers: Array = game_manager.get_towers()
	for t in towers:
		if t.is_dead():
			continue
		if t.tower_type != "block" and t.tower_type != "drone":
			continue
		if t.danger <= 0:
			continue
		# 敌人危险 ≤ 塔危险 才可拦截
		if e.danger <= t.danger:
			# 敌人需进入塔的攻击/仇恨范围
			if e.position.distance_to(t.position) <= t.range:
				result.append(t)
	return result


func _find_nearest_reactor(e):
	var reactors: Array = game_manager.get_reactors()
	var best = null
	var best_dist: float = INF
	for r in reactors:
		if r.has_method("is_dead") and r.is_dead():
			continue
		var d: float = e.position.distance_to(r.position)
		if d < best_dist:
			best = r
			best_dist = d
	return best
