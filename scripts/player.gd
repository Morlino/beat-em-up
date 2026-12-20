extends CharacterBody2D


signal health_changed(current_health: int)
signal defeated

@export var movement_speed: float = 180.0
@export_range(1.0, 1000.0, 1.0) var jump_impulse: float = 520.0
@export_range(1.0, 3000.0, 1.0) var jump_gravity: float = 1400.0
@export_range(1, 1000, 1) var max_health: int = 100
@export_range(0.05, 1.0, 0.05) var block_damage_multiplier: float = 0.25
@export var lane_min_x: float = 40.0
@export var lane_max_x: float = 1240.0
@export var lane_min_y: float = 330.0
@export var lane_max_y: float = 620.0

const LIGHT_ATTACK_DAMAGE: int = 25
const HEAVY_ATTACK_DAMAGE: int = 40
const COMBO_FINISHER_DAMAGE: int = 50
const LIGHT_ATTACK_ACTIVE_FRAME: int = 1
const HEAVY_ATTACK_ACTIVE_FRAME: int = 3
const COMBO_BUFFER_FRAME: int = 1
const PUNCH_AREA_FORWARD_OFFSET: float = 32.0
const MAX_LIGHT_COMBO_STEP: int = 3
const LIGHT_COMBO_FINISHER_KNOCKBACK_MULTIPLIER: float = 2.5
const BLOCK_MOVE_MULTIPLIER: float = 0.4

var _punch_whoosh_sounds: Array[AudioStream] = [
	preload("res://assets/audio/sfx/punch_whoosh_01.mp3"),
	preload("res://assets/audio/sfx/punch_whoosh_02.mp3"),
	preload("res://assets/audio/sfx/punch_whoosh_03.mp3"),
	preload("res://assets/audio/sfx/punch_whoosh_04.mp3"),
]
var _hit_impact_sounds: Array[AudioStream] = [
	preload("res://assets/audio/sfx/hit_impact_01.mp3"),
	preload("res://assets/audio/sfx/hit_impact_02.mp3"),
	preload("res://assets/audio/sfx/hit_impact_03.mp3"),
	preload("res://assets/audio/sfx/hit_impact_04.mp3"),
]
var _guard_block_sounds: Array[AudioStream] = [
	preload("res://assets/audio/sfx/guard_block_01.mp3"),
	preload("res://assets/audio/sfx/guard_block_02.mp3"),
	preload("res://assets/audio/sfx/guard_block_03.mp3"),
	preload("res://assets/audio/sfx/guard_block_04.mp3"),
]
var _jump_land_sounds: Array[AudioStream] = [
	preload("res://assets/audio/sfx/jump_land_01.mp3"),
	preload("res://assets/audio/sfx/jump_land_02.mp3"),
	preload("res://assets/audio/sfx/jump_land_03.mp3"),
	preload("res://assets/audio/sfx/jump_land_04.mp3"),
]

enum AttackType { NONE, LIGHT, HEAVY, FINISHER }

var facing_direction: int = 1
var health: int = 0
var _is_attacking: bool = false
var is_blocking: bool = false
var is_jumping: bool = false
var is_defeated: bool = false
var _current_attack_type: int = AttackType.NONE
var _queued_attack_type: int = AttackType.NONE
var _combo_step: int = 0
var _current_attack_damage: int = 0
var _has_played_hit_sfx: bool = false
var _attack_hit_enemies: Array[CharacterBody2D] = []
var _jump_height: float = 0.0
var _jump_vertical_velocity: float = 0.0
var _visual_base_position: Vector2
var _damage_flash_tween: Tween

@onready var visual: AnimatedSprite2D = $Visual
@onready var attack_area: Area2D = $AttackArea
@onready var punch_whoosh_audio: AudioStreamPlayer = $PunchWhooshAudio
@onready var hit_impact_audio: AudioStreamPlayer = $HitImpactAudio
@onready var guard_block_audio: AudioStreamPlayer = $GuardBlockAudio
@onready var jump_land_audio: AudioStreamPlayer = $JumpLandAudio


func _ready() -> void:
	_register_player_actions()
	if max_health <= 0:
		push_error("Player: max_health must be greater than zero.")
		set_physics_process(false)
		return
	if visual == null:
		push_error("Player: Visual child is missing.")
		return

	if visual.sprite_frames == null:
		push_error("Player: Visual has no SpriteFrames resource.")
		return
	if attack_area == null:
		push_error("Player: AttackArea child is missing.")
		return
	if (
		punch_whoosh_audio == null
		or hit_impact_audio == null
		or guard_block_audio == null
		or jump_land_audio == null
	):
		push_error("Player: Required SFX audio players are missing.")
		return
	health = max_health
	_visual_base_position = visual.position
	for animation_name in ["idle", "walk", "punch", "heavy_punch", "guard"]:
		if not visual.sprite_frames.has_animation(animation_name):
			push_error("Player: Required animation '%s' is missing." % animation_name)
			return

	visual.animation_finished.connect(_on_animation_finished)
	visual.play("idle")


func _physics_process(delta: float) -> void:
	if is_defeated or visual == null or visual.sprite_frames == null or attack_area == null:
		return

	_update_blocking_state()
	_process_lane_movement()
	_process_jump_input()
	_update_jump(delta)
	move_and_slide()
	position.x = clampf(position.x, lane_min_x, lane_max_x)
	position.y = clampf(position.y, lane_min_y, lane_max_y)

	_process_combat_input()

	_update_animation()
	var active_frame := (
		HEAVY_ATTACK_ACTIVE_FRAME
		if _current_attack_type in [AttackType.HEAVY, AttackType.FINISHER]
		else LIGHT_ATTACK_ACTIVE_FRAME
	)
	if (
		_is_attacking
		and visual.animation in ["punch", "heavy_punch"]
		and visual.frame == active_frame
	):
		_try_hit_enemy()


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
	attack_area.position.x = PUNCH_AREA_FORWARD_OFFSET * facing_direction
	var current_speed := movement_speed * BLOCK_MOVE_MULTIPLIER if is_blocking else movement_speed
	velocity = lane_direction * current_speed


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


func _register_player_actions() -> void:
	_register_key_action(&"light_attack", KEY_Q)
	_register_key_action(&"heavy_attack", KEY_W)
	_register_key_action(&"block", KEY_R)
	_register_key_action(&"jump", KEY_SPACE)


func _register_key_action(action_name: StringName, key_code: Key) -> void:
	if InputMap.has_action(action_name):
		return

	InputMap.add_action(action_name)
	var key_event := InputEventKey.new()
	key_event.physical_keycode = key_code
	InputMap.action_add_event(action_name, key_event)


func take_damage(damage: int) -> void:
	if is_defeated:
		return
	if damage <= 0:
		push_error("Player: damage must be greater than zero.")
		return

	var applied_damage := damage
	if is_blocking:
		_play_random_sfx(guard_block_audio, _guard_block_sounds)
		applied_damage = maxi(
			ceili(float(damage) * block_damage_multiplier),
			1
		)
	health = maxi(health - applied_damage, 0)
	health_changed.emit(health)

	if health == 0:
		is_defeated = true
		is_blocking = false
		_is_attacking = false
		velocity = Vector2.ZERO
		visual.stop()
		visual.modulate = Color(0.5, 0.35, 0.5, 1.0)
		set_physics_process(false)
		defeated.emit()
		return

	if _damage_flash_tween != null and _damage_flash_tween.is_running():
		_damage_flash_tween.kill()
	visual.modulate = Color(1.0, 0.45, 0.72, 1.0)
	_damage_flash_tween = create_tween()
	_damage_flash_tween.tween_property(visual, "modulate", Color.WHITE, 0.12)


func _process_combat_input() -> void:
	if is_blocking or is_jumping:
		return

	if Input.is_action_just_pressed("light_attack"):
		_request_attack(AttackType.LIGHT)
	elif Input.is_action_just_pressed("heavy_attack"):
		_request_attack(AttackType.HEAVY)


func _process_jump_input() -> void:
	if (
		not Input.is_action_just_pressed("jump")
		or is_jumping
		or is_blocking
		or _is_attacking
	):
		return

	is_jumping = true
	_jump_vertical_velocity = jump_impulse
	_play_random_sfx(jump_land_audio, _jump_land_sounds)


func _update_jump(delta: float) -> void:
	if not is_jumping:
		return

	_jump_vertical_velocity -= jump_gravity * delta
	_jump_height = maxf(_jump_height + _jump_vertical_velocity * delta, 0.0)
	visual.position.y = _visual_base_position.y - _jump_height

	if is_zero_approx(_jump_height):
		is_jumping = false
		_jump_vertical_velocity = 0.0
		visual.position = _visual_base_position


func _update_blocking_state() -> void:
	var should_block := (
		Input.is_action_pressed("block")
		and not _is_attacking
		and not is_jumping
	)
	if should_block == is_blocking:
		return

	is_blocking = should_block
	if is_blocking:
		visual.play("guard")
	else:
		_update_animation()


func _request_attack(attack_type: int) -> void:
	if not _is_attacking:
		_start_attack(attack_type)
		return
	if visual.animation != "punch" or visual.frame < COMBO_BUFFER_FRAME:
		return
	if _queued_attack_type != AttackType.NONE:
		return

	if (
		attack_type == AttackType.LIGHT
		and _current_attack_type == AttackType.LIGHT
		and _combo_step < MAX_LIGHT_COMBO_STEP
	):
		_queued_attack_type = AttackType.LIGHT
	elif (
		attack_type == AttackType.HEAVY
		and _current_attack_type == AttackType.LIGHT
		and _combo_step == 1
	):
		_queued_attack_type = AttackType.FINISHER


func _start_attack(attack_type: int) -> void:
	var animation_name := "punch" if attack_type == AttackType.LIGHT else "heavy_punch"
	if not visual.sprite_frames.has_animation(animation_name):
		push_error("Player: Required attack animation '%s' is missing." % animation_name)
		return

	match attack_type:
		AttackType.LIGHT:
			_combo_step = _combo_step + 1 if _current_attack_type == AttackType.LIGHT else 1
			_current_attack_damage = LIGHT_ATTACK_DAMAGE
		AttackType.HEAVY:
			_combo_step = 0
			_current_attack_damage = HEAVY_ATTACK_DAMAGE
		AttackType.FINISHER:
			_combo_step = 0
			_current_attack_damage = COMBO_FINISHER_DAMAGE
		_:
			push_error("Player: Unsupported attack type.")
			return

	_is_attacking = true
	is_blocking = false
	_current_attack_type = attack_type
	_attack_hit_enemies.clear()
	_has_played_hit_sfx = false
	_play_random_sfx(punch_whoosh_audio, _punch_whoosh_sounds)
	visual.play(animation_name)


func _try_hit_enemy() -> void:
	for overlapping_body in attack_area.get_overlapping_bodies():
		var enemy := overlapping_body as CharacterBody2D
		if enemy == null or not enemy.is_in_group("enemies"):
			continue
		if _attack_hit_enemies.has(enemy):
			continue
		if not enemy.has_method("is_defeated") or not enemy.has_method("take_hit"):
			push_error("Player: Enemy in the enemies group is missing combat methods.")
			continue
		if bool(enemy.call("is_defeated")):
			continue

		var knockback_multiplier := 1.0
		var causes_knockdown := false
		if (
			_current_attack_type == AttackType.LIGHT
			and _combo_step == MAX_LIGHT_COMBO_STEP
		):
			knockback_multiplier = LIGHT_COMBO_FINISHER_KNOCKBACK_MULTIPLIER
			causes_knockdown = true
		elif _current_attack_type in [AttackType.HEAVY, AttackType.FINISHER]:
			knockback_multiplier = 2.0
			causes_knockdown = true

		enemy.call(
			"take_hit",
			_current_attack_damage,
			facing_direction,
			knockback_multiplier,
			causes_knockdown
		)
		_attack_hit_enemies.append(enemy)
		if not _has_played_hit_sfx:
			_play_random_sfx(hit_impact_audio, _hit_impact_sounds)
			_has_played_hit_sfx = true


func _update_animation() -> void:
	if visual == null:
		return

	visual.flip_h = facing_direction < 0
	if _is_attacking or is_blocking:
		return

	var next_animation := "walk" if velocity.length_squared() > 0.01 else "idle"
	if visual.sprite_frames.has_animation(next_animation) and visual.animation != next_animation:
		visual.play(next_animation)


func _on_animation_finished() -> void:
	if visual.animation not in ["punch", "heavy_punch"]:
		return

	if _queued_attack_type != AttackType.NONE:
		var next_attack_type := _queued_attack_type
		_queued_attack_type = AttackType.NONE
		_start_attack(next_attack_type)
		return

	_is_attacking = false
	_current_attack_type = AttackType.NONE
	_combo_step = 0
	_update_animation()


func _play_random_sfx(
	audio_player: AudioStreamPlayer,
	sound_variants: Array[AudioStream]
) -> void:
	if audio_player == null:
		push_error("Player: SFX audio player is missing.")
		return
	if sound_variants.is_empty():
		push_error("Player: No SFX variants are configured.")
		return

	audio_player.stream = sound_variants.pick_random()
	audio_player.play()
