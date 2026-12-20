extends CharacterBody2D

enum AIState { APPROACH, WINDUP, RECOVERY, HITSTUN, KNOCKED_DOWN, GETTING_UP }

signal defeated

@export_range(1, 1000, 1) var max_health: int = 100
@export_range(1.0, 500.0, 1.0) var knockback_speed: float = 135.0
@export_range(1.0, 3000.0, 1.0) var knockback_friction: float = 900.0
@export_range(1.0, 300.0, 1.0) var movement_speed: float = 90.0
@export_range(1.0, 200.0, 1.0) var attack_range: float = 58.0
@export_range(1.0, 100.0, 1.0) var attack_lane_tolerance: float = 24.0
@export_range(0.1, 3.0, 0.1) var attack_windup: float = 0.55
@export_range(0.1, 5.0, 0.1) var attack_recovery: float = 0.9
@export_range(1, 100, 1) var attack_damage: int = 12
@export_range(0.0, 2.0, 0.1) var attack_delay_offset: float = 0.0
@export_range(1.0, 200.0, 1.0) var separation_radius: float = 54.0
@export_range(0.0, 3.0, 0.1) var separation_weight: float = 1.5
@export var ai_enabled: bool = true

const HEALTH_FILL_WIDTH: float = 44.0
const HIT_FLASH_COLOR: Color = Color(1.0, 0.45, 0.72, 1.0)
const TELEGRAPH_COLOR: Color = Color(1.0, 0.72, 0.22, 1.0)
const ATTACK_COLOR: Color = Color(1.0, 0.25, 0.3, 1.0)
const HITSTUN_DURATION: float = 0.18
const KNOCKDOWN_DURATION: float = 1.0
const GET_UP_DURATION: float = 0.35
const KNOCKDOWN_ROTATION: float = 1.309
const LANE_MIN_X: float = 40.0
const LANE_MAX_X: float = 1240.0
const LANE_MIN_Y: float = 330.0
const LANE_MAX_Y: float = 620.0

var health: int = 0
var _is_defeated: bool = false
var _hit_tween: Tween
var _player: CharacterBody2D
var _ai_state: AIState = AIState.APPROACH
var _state_timer: float = 0.0
var _opening_attack_delay: float = 0.0
var _knockback_velocity_x: float = 0.0
var _visual_base_position: Vector2
var _pose_tween: Tween

@onready var visual: Node2D = $Visual
@onready var shadow: Polygon2D = $Visual/Shadow
@onready var health_bar: Node2D = $HealthBar
@onready var health_fill: ColorRect = $HealthBar/Fill
@onready var collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	if max_health <= 0:
		push_error("BasicEnemy: max_health must be greater than zero.")
		set_physics_process(false)
		return
	if visual == null or health_bar == null or health_fill == null or collision_shape == null:
		push_error("BasicEnemy: Required visual, health bar, or collision nodes are missing.")
		set_physics_process(false)
		return

	_player = get_tree().get_first_node_in_group("players") as CharacterBody2D
	if _player == null:
		push_error("BasicEnemy: No player was found in the players group.")
		set_physics_process(false)
		return
	if not _player.has_method("take_damage"):
		push_error("BasicEnemy: Player is missing its take_damage method.")
		set_physics_process(false)
		return

	health = max_health
	_opening_attack_delay = attack_delay_offset
	_visual_base_position = visual.position
	_update_health_bar()


func _physics_process(delta: float) -> void:
	if _is_defeated:
		return
	if not is_instance_valid(_player) or bool(_player.get("is_defeated")):
		velocity = Vector2.ZERO
		return

	if not ai_enabled and _ai_state in [AIState.APPROACH, AIState.WINDUP, AIState.RECOVERY]:
		_ai_state = AIState.APPROACH
		_state_timer = 0.0
		velocity = Vector2.ZERO
		visual.modulate = Color.WHITE
		return

	match _ai_state:
		AIState.APPROACH:
			_approach_player()
		AIState.WINDUP:
			_update_windup(delta)
		AIState.RECOVERY:
			_update_recovery(delta)
		AIState.HITSTUN:
			_update_hitstun(delta, ai_enabled)
		AIState.KNOCKED_DOWN:
			_update_knocked_down(delta, ai_enabled)
		AIState.GETTING_UP:
			_update_getting_up(delta)


func take_hit(
	damage: int,
	attack_direction: int,
	knockback_multiplier: float = 1.0,
	causes_knockdown: bool = false
) -> void:
	if _is_defeated:
		return
	if _ai_state == AIState.GETTING_UP:
		return
	if damage <= 0:
		push_error("BasicEnemy: damage must be greater than zero.")
		return
	if attack_direction == 0:
		push_error("BasicEnemy: attack_direction must be -1 or 1.")
		return
	if knockback_multiplier <= 0.0:
		push_error("BasicEnemy: knockback_multiplier must be greater than zero.")
		return

	var was_knocked_down := _ai_state == AIState.KNOCKED_DOWN
	health = maxi(health - damage, 0)
	_update_health_bar()

	if health == 0:
		_defeat(attack_direction)
	elif was_knocked_down:
		_play_hit_flash()
	elif causes_knockdown:
		_enter_knockdown(attack_direction, knockback_multiplier)
	else:
		_enter_hitstun(attack_direction, knockback_multiplier)


func is_defeated() -> bool:
	return _is_defeated


func is_knocked_down() -> bool:
	return _ai_state in [AIState.KNOCKED_DOWN, AIState.GETTING_UP]


func _enter_hitstun(attack_direction: int, knockback_multiplier: float) -> void:
	_ai_state = AIState.HITSTUN
	_state_timer = HITSTUN_DURATION
	_knockback_velocity_x = (
		knockback_speed * knockback_multiplier * signf(float(attack_direction))
	)
	_play_hit_flash()


func _enter_knockdown(attack_direction: int, knockback_multiplier: float) -> void:
	_ai_state = AIState.KNOCKED_DOWN
	_state_timer = KNOCKDOWN_DURATION
	_knockback_velocity_x = (
		knockback_speed * knockback_multiplier * signf(float(attack_direction))
	)
	if _hit_tween != null and _hit_tween.is_running():
		_hit_tween.kill()

	visual.modulate = Color.WHITE
	_start_fall_pose(attack_direction)


func _start_fall_pose(attack_direction: int) -> void:
	if _pose_tween != null and _pose_tween.is_running():
		_pose_tween.kill()

	health_bar.visible = false
	shadow.visible = false
	_pose_tween = create_tween().set_parallel(true)
	_pose_tween.tween_property(
		visual,
		"rotation",
		KNOCKDOWN_ROTATION * signf(float(attack_direction)),
		0.16
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_pose_tween.tween_property(
		visual,
		"position",
		Vector2(_visual_base_position.x, 0.0),
		0.16
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _update_hitstun(delta: float, apply_knockback: bool) -> void:
	if apply_knockback:
		_apply_knockback_motion(delta)
	else:
		velocity = Vector2.ZERO

	_state_timer -= delta
	if _state_timer <= 0.0:
		_knockback_velocity_x = 0.0
		_ai_state = AIState.APPROACH


func _update_knocked_down(delta: float, apply_knockback: bool) -> void:
	if apply_knockback:
		_apply_knockback_motion(delta)
	else:
		velocity = Vector2.ZERO

	_state_timer -= delta
	if _state_timer <= 0.0:
		_start_getting_up()


func _start_getting_up() -> void:
	_ai_state = AIState.GETTING_UP
	_state_timer = GET_UP_DURATION
	shadow.visible = true
	if _pose_tween != null and _pose_tween.is_running():
		_pose_tween.kill()
	_pose_tween = create_tween().set_parallel(true)
	_pose_tween.tween_property(visual, "rotation", 0.0, GET_UP_DURATION)
	_pose_tween.tween_property(visual, "position", _visual_base_position, GET_UP_DURATION)


func _update_getting_up(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer > 0.0:
		return

	_ai_state = AIState.APPROACH
	_knockback_velocity_x = 0.0
	visual.rotation = 0.0
	visual.position = _visual_base_position
	visual.modulate = Color.WHITE
	health_bar.visible = true


func _apply_knockback_motion(delta: float) -> void:
	_knockback_velocity_x = move_toward(
		_knockback_velocity_x,
		0.0,
		knockback_friction * delta
	)
	velocity = Vector2(_knockback_velocity_x, 0.0)
	if not is_zero_approx(_knockback_velocity_x):
		move_and_slide()
		_clamp_to_lane()


func _approach_player() -> void:
	var to_player := _player.global_position - global_position
	if not is_zero_approx(to_player.x):
		visual.scale.x = absf(visual.scale.x) * signf(to_player.x)

	if _is_player_in_attack_range():
		if _opening_attack_delay > 0.0:
			_ai_state = AIState.RECOVERY
			_state_timer = _opening_attack_delay
			_opening_attack_delay = 0.0
			velocity = Vector2.ZERO
			return

		_ai_state = AIState.WINDUP
		_state_timer = attack_windup
		velocity = Vector2.ZERO
		visual.modulate = TELEGRAPH_COLOR
		return

	var approach_direction := to_player.normalized()
	var separation_direction := Vector2.ZERO
	for enemy_candidate in get_tree().get_nodes_in_group("enemies"):
		var other_enemy := enemy_candidate as CharacterBody2D
		if (
			other_enemy == null
			or other_enemy == self
			or not other_enemy.has_method("is_defeated")
			or bool(other_enemy.call("is_defeated"))
		):
			continue

		var offset := global_position - other_enemy.global_position
		var distance := offset.length()
		if distance > 0.0 and distance < separation_radius:
			separation_direction += (
				offset.normalized() * (1.0 - distance / separation_radius)
			)

	if separation_direction.length_squared() > 0.0:
		approach_direction = (
			approach_direction + separation_direction * separation_weight
		).normalized()

	if approach_direction.length_squared() > 0.0:
		velocity = approach_direction * movement_speed
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	_clamp_to_lane()


func _update_windup(delta: float) -> void:
	var to_player := _player.global_position - global_position
	if (
		absf(to_player.x) > attack_range + 32.0
		or absf(to_player.y) > attack_lane_tolerance + 12.0
	):
		_ai_state = AIState.APPROACH
		visual.modulate = Color.WHITE
		return

	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer > 0.0:
		return

	if _is_player_in_attack_range() and not bool(_player.get("is_jumping")):
		_player.call("take_damage", attack_damage)
	visual.modulate = ATTACK_COLOR
	_ai_state = AIState.RECOVERY
	_state_timer = attack_recovery


func _update_recovery(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	if _state_timer > 0.0:
		return

	_ai_state = AIState.APPROACH
	visual.modulate = Color.WHITE


func _is_player_in_attack_range() -> bool:
	var to_player := _player.global_position - global_position
	return (
		absf(to_player.x) <= attack_range
		and absf(to_player.y) <= attack_lane_tolerance
	)


func _clamp_to_lane() -> void:
	position.x = clampf(position.x, LANE_MIN_X, LANE_MAX_X)
	position.y = clampf(position.y, LANE_MIN_Y, LANE_MAX_Y)


func _update_health_bar() -> void:
	if health_fill == null:
		return

	var health_ratio := clampf(float(health) / float(max_health), 0.0, 1.0)
	health_fill.size.x = HEALTH_FILL_WIDTH * health_ratio


func _play_hit_flash() -> void:
	if _hit_tween != null and _hit_tween.is_running():
		_hit_tween.kill()

	visual.modulate = HIT_FLASH_COLOR
	_hit_tween = create_tween()
	_hit_tween.tween_property(visual, "modulate", Color.WHITE, 0.12)


func _defeat(attack_direction: int) -> void:
	_is_defeated = true
	velocity = Vector2.ZERO
	_knockback_velocity_x = 0.0
	collision_layer = 0
	collision_shape.set_deferred("disabled", true)
	if _hit_tween != null and _hit_tween.is_running():
		_hit_tween.kill()
	visual.modulate = Color.WHITE
	_start_fall_pose(attack_direction)

	var defeat_tween := create_tween()
	defeat_tween.tween_interval(0.16)
	for _blink in range(2):
		defeat_tween.tween_property(visual, "modulate:a", 0.0, 0.08)
		defeat_tween.tween_property(visual, "modulate:a", 1.0, 0.08)
	defeat_tween.tween_property(visual, "modulate:a", 0.0, 0.16)
	defeat_tween.tween_callback(queue_free)
	defeated.emit()
