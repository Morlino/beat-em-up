extends Node2D


@onready var test_level: Node2D = $TestLevel
@onready var player: CharacterBody2D = $Player
@onready var hud: Control = $HUDLayer/HUD

var _enemies_remaining: int = 0


func _ready() -> void:
	if test_level == null:
		push_error("Main: TestLevel child is missing.")
	if player == null:
		push_error("Main: Player child is missing.")
	if hud == null:
		push_error("Main: HUD child is missing.")
	if player == null or hud == null:
		return
	if not player.has_signal("health_changed"):
		push_error("Main: Player is missing its health_changed signal.")
		return
	if not hud.has_method("set_hp"):
		push_error("Main: HUD is missing its set_hp method.")
		return

	hud.set("max_hp", float(player.get("max_health")))
	hud.call("set_hp", float(player.get("health")))
	player.connect("health_changed", _on_player_health_changed)

	var enemies := get_tree().get_nodes_in_group("enemies")
	_enemies_remaining = enemies.size()
	for enemy in enemies:
		if not enemy.has_signal("defeated"):
			push_error("Main: Enemy is missing its defeated signal.")
			continue
		enemy.connect("defeated", _on_enemy_defeated)
	hud.call("set_enemies_remaining", _enemies_remaining)
	if _enemies_remaining == 0:
		hud.call("show_encounter_clear")


func _on_player_health_changed(current_health: int) -> void:
	if hud != null:
		hud.call("set_hp", float(current_health))


func _on_enemy_defeated() -> void:
	_enemies_remaining = maxi(_enemies_remaining - 1, 0)
	hud.call("set_enemies_remaining", _enemies_remaining)
	if _enemies_remaining == 0:
		hud.call("show_encounter_clear")
