extends CharacterBody2D


@export var movement_speed: float = 180.0
@export var lane_min_x: float = 40.0
@export var lane_max_x: float = 1240.0
@export var lane_min_y: float = 330.0
@export var lane_max_y: float = 620.0
@export var jump_height: float = 72.0
@export var jump_duration: float = 0.55

var facing_direction: int = 1

var _jump_elapsed: float = 0.0
var _is_jumping: bool = false
var _visual_rest_position: Vector2

@onready var visual: Sprite2D = $Visual


func _ready() -> void:
	if visual == null:
		push_error("Player: Visual child is missing.")
	else:
		_visual_rest_position = visual.position


func _physics_process(delta: float) -> void:
	_process_lane_movement()
	_process_jump(delta)
	move_and_slide()
	position.x = clampf(position.x, lane_min_x, lane_max_x)
	position.y = clampf(position.y, lane_min_y, lane_max_y)


func _process_lane_movement() -> void:
	var lane_direction := Vector2(
		_get_action_axis("move_left", "move_right", "ui_left", "ui_right"),
		_get_action_axis("move_up", "move_down", "ui_up", "ui_down")
	)

	if lane_direction.length_squared() > 1.0:
		lane_direction = lane_direction.normalized()

	if lane_direction.x < 0.0:
		facing_direction = -1
	elif lane_direction.x > 0.0:
		facing_direction = 1

	if visual != null:
		visual.flip_h = facing_direction < 0

	velocity = lane_direction * movement_speed


func _get_action_axis(
	negative_action: StringName,
	positive_action: StringName,
	fallback_negative_action: StringName,
	fallback_positive_action: StringName
) -> float:
	var negative: bool = false
	var positive: bool = false

	if InputMap.has_action(negative_action):
		negative = Input.is_action_pressed(negative_action)
	if InputMap.has_action(positive_action):
		positive = Input.is_action_pressed(positive_action)

	if not negative and not positive:
		negative = Input.is_action_pressed(fallback_negative_action)
		positive = Input.is_action_pressed(fallback_positive_action)

	return float(positive) - float(negative)


func _process_jump(delta: float) -> void:
	var jump_pressed := Input.is_action_just_pressed("ui_accept")
	if InputMap.has_action("jump"):
		jump_pressed = jump_pressed or Input.is_action_just_pressed("jump")

	if not _is_jumping and jump_pressed:
		_is_jumping = true
		_jump_elapsed = 0.0

	if not _is_jumping:
		if visual != null:
			visual.position = _visual_rest_position
		return

	_jump_elapsed += delta
	var jump_progress := clampf(_jump_elapsed / jump_duration, 0.0, 1.0)
	if visual != null:
		visual.position.y = _visual_rest_position.y - 4.0 * jump_height * jump_progress * (1.0 - jump_progress)

	if jump_progress >= 1.0:
		_is_jumping = false
		_jump_elapsed = 0.0
		if visual != null:
			visual.position = _visual_rest_position
