extends Node

const PlayerScript = preload("res://scripts/player.gd")


func _ready() -> void:
	await _run_combat_smoke_test()


func _run_combat_smoke_test() -> void:
	var main_scene := load("res://main.tscn") as PackedScene
	if main_scene == null:
		_fail("Could not load the main scene.")
		return

	var game := main_scene.instantiate()
	add_child(game)
	var player := game.get_node_or_null("Player") as CharacterBody2D
	var enemy := game.get_node_or_null("Enemy") as CharacterBody2D
	if player == null or enemy == null:
		_fail("The main scene must contain a player and an enemy.")
		return
	var enemy_two := game.get_node_or_null("Enemy2") as CharacterBody2D
	var enemy_three := game.get_node_or_null("Enemy3") as CharacterBody2D
	if enemy_two == null or enemy_three == null:
		_fail("The main scene should spawn a three-enemy group.")
		return
	for group_enemy in get_tree().get_nodes_in_group("enemies"):
		group_enemy.set("ai_enabled", false)
	await get_tree().physics_frame

	var player_visual := player.get_node("Visual") as AnimatedSprite2D
	var punch_whoosh_audio := player.get_node("PunchWhooshAudio") as AudioStreamPlayer
	var hit_impact_audio := player.get_node("HitImpactAudio") as AudioStreamPlayer
	var guard_block_audio := player.get_node("GuardBlockAudio") as AudioStreamPlayer
	var jump_land_audio := player.get_node("JumpLandAudio") as AudioStreamPlayer
	var ground_position := player.position
	var visual_ground_y := player_visual.position.y
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	if not bool(player.get("is_jumping")):
		_fail("Pressing Space should start a jump.")
		return
	if jump_land_audio.stream == null:
		_fail("Jumping should play its SFX.")
		return
	if player_visual.position.y >= visual_ground_y:
		_fail("Jumping should raise the player visual.")
		return
	if not player.position.is_equal_approx(ground_position):
		_fail("Jumping should not change the player's lane position.")
		return

	Input.action_press("light_attack")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("light_attack")
	if bool(player.get("_is_attacking")):
		_fail("Ground attacks should not start while jumping.")
		return

	for _frame in range(120):
		if not bool(player.get("is_jumping")):
			break
		await get_tree().physics_frame
	if bool(player.get("is_jumping")):
		_fail("The player should land after a jump.")
		return
	if not is_equal_approx(player_visual.position.y, visual_ground_y):
		_fail("Landing should restore the player's visual position.")
		return

	enemy.set("knockback_speed", 0.0)
	player.position = enemy.position - Vector2(45.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame

	Input.action_press("block")
	Input.action_press("light_attack")
	await get_tree().physics_frame
	if (
		not bool(player.get("is_blocking"))
		or bool(player.get("_is_attacking"))
		or player_visual.animation != "guard"
	):
		_fail("Holding block should guard and prevent starting an attack.")
		return
	Input.action_release("light_attack")
	Input.action_release("block")
	await get_tree().physics_frame
	if bool(player.get("is_blocking")):
		_fail("Releasing block should leave the guard stance.")
		return

	var initial_health := int(enemy.get("health"))
	await _press_action(&"light_attack")
	if not await _wait_for_attack_to_finish(player):
		_fail("The light attack did not finish.")
		return

	var health_after_hit := int(enemy.get("health"))
	if health_after_hit != initial_health - 25:
		_fail("A light attack should damage one overlapping enemy exactly once.")
		return
	if punch_whoosh_audio.stream == null or hit_impact_audio.stream == null:
		_fail("Attacking and landing a hit should play their SFX.")
		return

	await _press_action(&"heavy_attack")
	if player_visual.animation != "heavy_punch":
		_fail(
			"W should play the heavy-punch animation; got '%s' (attacking=%s, blocking=%s)."
			% [
				player_visual.animation,
				player.get("_is_attacking"),
				player.get("is_blocking")
			]
		)
		return
	if not await _wait_for_attack_to_finish(player):
		_fail("The heavy attack did not finish.")
		return
	if int(enemy.get("health")) != health_after_hit - 40:
		_fail("A standalone heavy attack should deal its distinct damage.")
		return
	if not bool(enemy.call("is_knocked_down")):
		_fail("A heavy attack should knock the enemy down.")
		return

	enemy_two.position = player.position + Vector2(45.0, -2.0)
	enemy_three.position = player.position + Vector2(52.0, 2.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _press_action(&"light_attack")
	if not await _wait_for_attack_to_finish(player):
		_fail("The group-targeting attack did not finish.")
		return
	if (
		int(enemy.get("health")) != health_after_hit - 65
		or int(enemy_two.get("health")) != int(enemy_two.get("max_health")) - 25
		or int(enemy_three.get("health")) != int(enemy_three.get("max_health")) - 25
	):
		_fail("One attack should hit each overlapping enemy once.")
		return
	if not await _wait_for_enemy_to_stand(enemy):
		_fail("The enemy should recover after being knocked down.")
		return

	enemy_two.position = Vector2(1000.0, 500.0)
	enemy_three.position = Vector2(1100.0, 500.0)
	enemy.set("health", initial_health)
	enemy.call("_update_health_bar")
	enemy_two.set("health", int(enemy_two.get("max_health")))
	enemy_two.call("_update_health_bar")
	enemy_three.set("health", int(enemy_three.get("max_health")))
	enemy_three.call("_update_health_bar")

	enemy.set("knockback_speed", 135.0)
	player.call("_start_attack", PlayerScript.AttackType.LIGHT)
	player_visual.frame = 1
	player.call("_request_attack", PlayerScript.AttackType.LIGHT)
	await _wait_frames(24)
	player_visual.frame = 1
	player.call("_request_attack", PlayerScript.AttackType.LIGHT)
	if not await _wait_for_attack_to_finish(player):
		_fail("The light combo did not finish.")
		return
	if int(enemy.get("health")) != initial_health - 75:
		_fail("Three buffered light attacks should complete the light combo.")
		return
	if not is_equal_approx(float(enemy.get("_knockback_velocity_x")), 337.5):
		_fail("The third light attack should apply a stronger knockback.")
		return
	if not bool(enemy.call("is_knocked_down")):
		_fail("The third light attack should knock the enemy down.")
		return

	enemy.set("knockback_speed", 0.0)
	enemy.set("_knockback_velocity_x", 0.0)
	if not await _wait_for_enemy_to_stand(enemy):
		_fail("The enemy should recover from the light combo knockdown.")
		return
	enemy.set("health", initial_health)
	enemy.call("_update_health_bar")
	player.call("_start_attack", PlayerScript.AttackType.LIGHT)
	player_visual.frame = 1
	player.call("_request_attack", PlayerScript.AttackType.HEAVY)
	if not await _wait_for_attack_to_finish(player):
		_fail("The light-heavy finisher did not finish.")
		return
	if int(enemy.get("health")) != initial_health - 75:
		_fail("A buffered heavy after the first light should perform the finisher.")
		return
	if not bool(enemy.call("is_knocked_down")):
		_fail("A light-heavy finisher should knock the enemy down.")
		return

	enemy.position = player.position + Vector2(70.0, 100.0)
	enemy.set("velocity", Vector2.ZERO)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var health_before_miss := int(enemy.get("health"))
	hit_impact_audio.stream = null
	player.call("_start_attack", PlayerScript.AttackType.LIGHT)
	if not await _wait_for_attack_to_finish(player):
		_fail("The lane-miss attack did not finish.")
		return

	if int(enemy.get("health")) != health_before_miss:
		_fail("An attack should miss an enemy outside its lane.")
		return
	if hit_impact_audio.stream != null:
		_fail("A missed swing should not play the hit-impact SFX.")
		return
	if not await _wait_for_enemy_to_stand(enemy):
		_fail("The enemy should recover before the next encounter test.")
		return

	enemy.position = player.position + Vector2(120.0, 0.0)
	enemy.set("velocity", Vector2.ZERO)
	var enemy_start_distance := enemy.position.distance_to(player.position)
	var player_health_before_attack := int(player.get("health"))
	var enemy_approached := false
	enemy.set("ai_enabled", true)
	for _frame in range(180):
		await get_tree().physics_frame
		if enemy.position.distance_to(player.position) < enemy_start_distance - 1.0:
			enemy_approached = true
		if int(player.get("health")) < player_health_before_attack:
			break
	enemy.set("ai_enabled", false)
	if not enemy_approached:
		_fail("The enemy should approach the player.")
		return
	if int(player.get("health")) != player_health_before_attack - 12:
		_fail("The enemy's telegraphed attack should damage the player.")
		return

	Input.action_press("block")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var player_health_before_blocked_hit := int(player.get("health"))
	player.call("take_damage", 12)
	Input.action_release("block")
	if int(player.get("health")) != player_health_before_blocked_hit - 3:
		_fail("Blocking should reduce incoming damage.")
		return
	if guard_block_audio.stream == null:
		_fail("Blocking incoming damage should play its SFX.")
		return
	var hud := game.get_node("HUDLayer/HUD")
	if not is_equal_approx(float(hud.get("hp")), float(player.get("health"))):
		_fail("Player damage should update the HUD health bar.")
		return

	enemy.call("take_hit", int(enemy.get("health")), 1)
	if not bool(enemy.call("is_defeated")):
		_fail("An enemy at zero health should enter the defeated state.")
		return
	for remaining_enemy in get_tree().get_nodes_in_group("enemies"):
		if remaining_enemy == enemy:
			continue
		remaining_enemy.call(
			"take_hit",
			int(remaining_enemy.get("health")),
			1
		)
	if hud.get_node("EncounterLabel").text != "AREA CLEAR":
		_fail("Defeating the whole group should clear the encounter.")
		return
	if not await _wait_for_enemy_to_disappear(enemy_three):
		_fail("A defeated enemy should disappear after its death animation.")
		return

	print("Combat smoke test passed.")
	get_tree().quit(0)


func _wait_frames(frame_count: int) -> void:
	for _frame in range(frame_count):
		await get_tree().physics_frame


func _wait_for_attack_to_finish(player: Node) -> bool:
	for _frame in range(120):
		if not bool(player.get("_is_attacking")):
			return true
		await get_tree().physics_frame
	return not bool(player.get("_is_attacking"))


func _wait_for_enemy_to_stand(enemy: Node) -> bool:
	for _frame in range(120):
		if not bool(enemy.call("is_knocked_down")):
			return true
		await get_tree().physics_frame
	return not bool(enemy.call("is_knocked_down"))


func _wait_for_enemy_to_disappear(enemy: Node) -> bool:
	for _frame in range(120):
		if not is_instance_valid(enemy):
			return true
		await get_tree().physics_frame
	return not is_instance_valid(enemy)


func _press_action(action_name: StringName) -> void:
	Input.action_press(action_name)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action_name)


func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
