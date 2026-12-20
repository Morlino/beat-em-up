extends CharacterBody2D

@export_range(1, 1000, 1) var max_health: int = 100
@export_range(1.0, 500.0, 1.0) var knockback_speed: float = 135.0
@export_range(1.0, 3000.0, 1.0) var knockback_friction: float = 900.0

const HEALTH_FILL_WIDTH: float = 44.0
const HIT_FLASH_COLOR: Color = Color(1.0, 0.45, 0.72, 1.0)

var health: int = 0
var _is_defeated: bool = false
var _hit_tween: Tween

@onready var visual: Node2D = $Visual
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

	health = max_health
	_update_health_bar()


func _physics_process(delta: float) -> void:
	if _is_defeated:
		return

	velocity.x = move_toward(velocity.x, 0.0, knockback_friction * delta)
	if not is_zero_approx(velocity.x):
		move_and_slide()


func take_hit(damage: int, attack_direction: int) -> void:
	if _is_defeated:
		return
	if damage <= 0:
		push_error("BasicEnemy: damage must be greater than zero.")
		return
	if attack_direction == 0:
		push_error("BasicEnemy: attack_direction must be -1 or 1.")
		return

	health = maxi(health - damage, 0)
	_update_health_bar()
	velocity.x = knockback_speed * signf(float(attack_direction))

	if health == 0:
		_defeat()
	else:
		_play_hit_flash()


func is_defeated() -> bool:
	return _is_defeated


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


func _defeat() -> void:
	_is_defeated = true
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_shape.set_deferred("disabled", true)
	health_bar.visible = false

	var defeat_tween := create_tween().set_parallel(true)
	defeat_tween.tween_property(visual, "modulate:a", 0.0, 0.2)
	defeat_tween.tween_property(visual, "scale", Vector2(0.75, 0.75), 0.2)
	defeat_tween.chain().tween_callback(queue_free)
