extends Node


func _ready() -> void:
	await _run_combat_smoke_test()


func _run_combat_smoke_test() -> void:
	var main_scene := load("res://main.tscn") as PackedScene
	if main_scene == null:
		_fail("Could not load the main scene.")
		return

	var game := main_scene.instantiate()
	add_child(game)
	await get_tree().physics_frame

	var player := game.get_node_or_null("Player") as CharacterBody2D
	var enemy := game.get_node_or_null("Enemy") as CharacterBody2D
	if player == null or enemy == null:
		_fail("The main scene must contain a player and an enemy.")
		return

	player.position = enemy.position - Vector2(70.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame

	var initial_health := int(enemy.get("health"))
	player.call("_start_hand_attack")
	for _frame in range(24):
		await get_tree().physics_frame

	var health_after_hit := int(enemy.get("health"))
	if health_after_hit != initial_health - 25:
		_fail("A punch should damage one overlapping enemy exactly once.")
		return

	enemy.position = player.position + Vector2(70.0, 100.0)
	enemy.set("velocity", Vector2.ZERO)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.call("_start_hand_attack")
	for _frame in range(24):
		await get_tree().physics_frame

	if int(enemy.get("health")) != health_after_hit:
		_fail("A punch should miss an enemy outside its lane.")
		return

	enemy.call("take_hit", health_after_hit, 1)
	if not bool(enemy.call("is_defeated")):
		_fail("An enemy at zero health should enter the defeated state.")
		return

	print("Combat smoke test passed.")
	get_tree().quit(0)


func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
