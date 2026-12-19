extends CharacterBody2D


@export var movement_speed: float = 180.0
@export var lane_min_x: float = 40.0
@export var lane_max_x: float = 1240.0
@export var lane_min_y: float = 330.0
@export var lane_max_y: float = 620.0

var facing_direction: int = 1
var _is_attacking: bool = false

@onready var visual: AnimatedSprite2D = $Visual


func _ready() -> void:
	_register_hand_attack_action()
	if visual == null:
		push_error("Player: Visual child is missing.")
		return

	if visual.sprite_frames == null:
		push_error("Player: Visual has no SpriteFrames resource.")
		return
	for animation_name in ["idle", "walk", "punch"]:
		if not visual.sprite_frames.has_animation(animation_name):
			push_error("Player: Required animation '%s' is missing." % animation_name)
			return

	visual.animation_finished.connect(_on_animation_finished)
	visual.play("idle")


func _physics_process(_delta: float) -> void:
	if visual == null or visual.sprite_frames == null:
		return

	_process_lane_movement()
	move_and_slide()
	position.x = clampf(position.x, lane_min_x, lane_max_x)
	position.y = clampf(position.y, lane_min_y, lane_max_y)

	if Input.is_action_just_pressed("hand_attack") and not _is_attacking:
		_start_hand_attack()

	_update_animation()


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


func _register_hand_attack_action() -> void:
	if InputMap.has_action("hand_attack"):
		return

	InputMap.add_action("hand_attack")
	var q_event := InputEventKey.new()
	q_event.physical_keycode = KEY_Q
	InputMap.action_add_event("hand_attack", q_event)


func _start_hand_attack() -> void:
	if not visual.sprite_frames.has_animation("punch"):
		push_error("Player: Generated punch animation is missing.")
		return

	_is_attacking = true
	visual.play("punch")


func _update_animation() -> void:
	if visual == null:
		return

	visual.flip_h = facing_direction < 0
	if _is_attacking:
		return

	var next_animation := "walk" if velocity.length_squared() > 0.01 else "idle"
	if visual.sprite_frames.has_animation(next_animation) and visual.animation != next_animation:
		visual.play(next_animation)


func _on_animation_finished() -> void:
	if visual.animation != "punch":
		return

	_is_attacking = false
	_update_animation()
