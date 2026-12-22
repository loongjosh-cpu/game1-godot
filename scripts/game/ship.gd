extends Node2D

## Ship — 玩家飞船
## WASD 移动 + 鼠标右键点击目标自动移动。操作范围 1200 码。

signal ship_moved(new_pos: Vector2)

var speed: float = 500.0
var move_target: Vector2 = Vector2.ZERO
var auto_moving: bool = false

var _velocity: Vector2 = Vector2.ZERO


func _ready() -> void:
	var dt := get_node("/root/DataTable")
	speed = float(dt.get_config("ship.speed"))


func _process(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W):
		dir.y -= 1
	if Input.is_key_pressed(KEY_S):
		dir.y += 1
	if Input.is_key_pressed(KEY_A):
		dir.x -= 1
	if Input.is_key_pressed(KEY_D):
		dir.x += 1

	if dir != Vector2.ZERO:
		auto_moving = false
		dir = dir.normalized()
		position += dir * speed * delta
		ship_moved.emit(position)
	elif auto_moving:
		var to_target := move_target - position
		if to_target.length() < 8.0:
			auto_moving = false
		else:
			position += to_target.normalized() * speed * delta
			ship_moved.emit(position)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		move_target = get_global_mouse_position()
		auto_moving = true
