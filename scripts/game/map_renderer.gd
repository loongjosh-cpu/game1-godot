extends Node2D

## MapRenderer — 地图加载与渲染
## 读取 assets/maps 下的地图 JSON，绘制墙体、出生点、反应炉位置和路径。
## 坐标单位：直接使用地图 JSON 的逻辑坐标（worldSize 内），由 Camera2D 缩放适配屏幕。

var map_data: Dictionary = {}
var world_size: Vector2 = Vector2(7356, 4144)
var unit_scale: float = 1.0

const WALL_COLOR := Color(0.35, 0.38, 0.45)
const PATH_COLOR := Color(0.5, 0.7, 0.9, 0.25)
const SPAWN_COLOR := Color(1.0, 0.5, 0.3)
const REACTOR_COLOR := Color(1.0, 0.35, 0.35)


func load_map(path: String) -> void:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("MapRenderer: 无法打开地图 " + path)
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed == null:
		push_error("MapRenderer: 地图 JSON 解析失败 " + path)
		return
	map_data = parsed
	world_size = Vector2(parsed["worldSize"]["w"], parsed["worldSize"]["h"])
	unit_scale = parsed.get("unitScale", 1.0)
	_render()


func _render() -> void:
	# 清空旧内容
	for c in get_children():
		c.queue_free()
	await get_tree().process_frame
	_draw_walls()
	_draw_paths()
	_draw_spawns()
	_draw_reactor()


func _draw_walls() -> void:
	var walls_node := Node2D.new()
	walls_node.name = "Walls"
	add_child(walls_node)
	for w in map_data.get("walls", []):
		var rect := _make_rect(WALL_COLOR, Vector2(w[0], w[1]), Vector2(w[2], w[3]))
		rect.name = "wall_%d_%d" % [w[0], w[1]]
		walls_node.add_child(rect)


func _draw_paths() -> void:
	var paths_node := Node2D.new()
	paths_node.name = "Paths"
	add_child(paths_node)
	for pi in range(map_data.get("paths", []).size()):
		var pts = map_data["paths"][pi]
		if pts.size() < 2:
			continue
		var line := Line2D.new()
		line.name = "path_%d" % pi
		line.width = 30.0
		line.default_color = PATH_COLOR
		var arr := PackedVector2Array()
		for p in pts:
			arr.append(Vector2(p[0], p[1]))
		line.points = arr
		paths_node.add_child(line)


func _draw_spawns() -> void:
	var spawns_node := Node2D.new()
	spawns_node.name = "Spawns"
	add_child(spawns_node)
	for s in map_data.get("spawns", []):
		var dot := _make_circle(SPAWN_COLOR, Vector2(s[0], s[1]), 40.0)
		spawns_node.add_child(dot)


func _draw_reactor() -> void:
	var r = map_data.get("reactor", {})
	if r.is_empty():
		return
	var reactor_node := Node2D.new()
	reactor_node.name = "ReactorMarker"
	add_child(reactor_node)
	var dot := _make_circle(REACTOR_COLOR, Vector2(r["x"], r["y"]), 60.0)
	reactor_node.add_child(dot)


func _make_rect(color: Color, pos: Vector2, size: Vector2) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.position = pos
	rect.size = size
	return rect


func _make_circle(color: Color, pos: Vector2, radius: float) -> Node2D:
	var n := Node2D.new()
	n.position = pos
	var poly := _circle_polygon(radius)
	var p2d := Polygon2D.new()
	p2d.polygon = poly
	p2d.color = color
	n.add_child(p2d)
	return n


func _circle_polygon(radius: float, segments: int = 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts


# ---- 查询接口 ----

func get_spawns() -> Array:
	return map_data.get("spawns", [])


func get_paths() -> Array:
	return map_data.get("paths", [])


func get_reactor_pos() -> Vector2:
	var r = map_data.get("reactor", {})
	if r.is_empty():
		return Vector2.ZERO
	return Vector2(r["x"], r["y"])


func get_walls() -> Array:
	return map_data.get("walls", [])
