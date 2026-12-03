extends CharacterBody2D


@export var movement_speed: float = 180.0
@export var lane_min_x: float = 40.0
@export var lane_max_x: float = 1240.0
@export var lane_min_y: float = 330.0
@export var lane_max_y: float = 620.0
@export var jump_height: float = 72.0
@export var jump_duration: float = 0.55
@export var combo_attack_duration: float = 0.28
@export var combo_chain_window: float = 0.55
@export var combo_lunge_distance: float = 28.0
@export var finisher_lunge_distance: float = 54.0
@export var finisher_knockup_height: float = 48.0

var facing_direction: int = 1

var _jump_elapsed: float = 0.0
var _is_jumping: bool = false
var _visual_rest_position: Vector2
var _combo_step: int = 0
var _combo_elapsed: float = 0.0
var _combo_chain_elapsed: float = 0.0

@onready var visual: Sprite2D = $Visual
@onready var punch_trail: Sprite2D = $ComboEffects/PunchTrail
@onready var finisher_effect: Sprite2D = $ComboEffects/KnockupEffect


func _ready() -> void:
	_register_hand_attack_action()
	if punch_trail != null:
		punch_trail.visible = false
	if finisher_effect != null:
		finisher_effect.visible = false
	if visual == null:
		push_error("Player: Visual child is missing.")
	else:
		_visual_rest_position = visual.position


func _physics_process(delta: float) -> void:
	_process_lane_movement()
	_process_jump(delta)
	_process_hand_combo(delta)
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


func _register_hand_attack_action() -> void:
	if InputMap.has_action("hand_attack"):
		return

	InputMap.add_action("hand_attack")
	var q_event := InputEventKey.new()
	q_event.physical_keycode = KEY_Q
	InputMap.action_add_event("hand_attack", q_event)


func _process_hand_combo(delta: float) -> void:
	if Input.is_action_just_pressed("hand_attack"):
		if _combo_step == 0 or _combo_chain_elapsed >= combo_chain_window:
			_combo_step = 1
		elif _combo_step < 3:
			_combo_step += 1
		else:
			_combo_step = 1

		_combo_elapsed = 0.0
		_combo_chain_elapsed = 0.0

	if _combo_step == 0:
		return

	_combo_elapsed += delta
	_combo_chain_elapsed += delta

	var attack_progress := clampf(_combo_elapsed / combo_attack_duration, 0.0, 1.0)
	var punch_curve := sin(attack_progress * PI)
	var lunge_distance := combo_lunge_distance
	if _combo_step == 3:
		lunge_distance = finisher_lunge_distance

	if visual != null:
		visual.position.x = _visual_rest_position.x + punch_curve * lunge_distance * facing_direction
		visual.rotation = punch_curve * 0.08 * facing_direction * _combo_step

	if punch_trail != null:
		punch_trail.visible = _combo_step < 3
		punch_trail.position = Vector2(punch_curve * 52.0 * facing_direction, -24.0)
		punch_trail.scale = Vector2(0.7 + punch_curve * 0.35, 0.7 + punch_curve * 0.35) * facing_direction
		punch_trail.modulate.a = 1.0 - attack_progress * 0.25

	if finisher_effect != null:
		finisher_effect.visible = _combo_step == 3
		finisher_effect.position = Vector2(punch_curve * 74.0 * facing_direction, -finisher_knockup_height * punch_curve)
		finisher_effect.scale = Vector2.ONE * (0.65 + punch_curve * 0.85)
		finisher_effect.modulate.a = punch_curve

	if _combo_elapsed >= combo_attack_duration:
		if visual != null:
			visual.position = _visual_rest_position
			visual.rotation = 0.0
		if punch_trail != null:
			punch_trail.visible = false
		if finisher_effect != null:
			finisher_effect.visible = false
		_combo_elapsed = 0.0

	if _combo_chain_elapsed >= combo_chain_window:
		_combo_step = 0
		_combo_elapsed = 0.0
		if visual != null:
			visual.position = _visual_rest_position
			visual.rotation = 0.0
		if punch_trail != null:
			punch_trail.visible = false
		if finisher_effect != null:
			finisher_effect.visible = false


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
