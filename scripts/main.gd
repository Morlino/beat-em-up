extends Node2D


@onready var test_level: Node2D = $TestLevel
@onready var player: CharacterBody2D = $Player
@onready var hud: Control = $HUDLayer/HUD


func _ready() -> void:
	if test_level == null:
		push_error("Main: TestLevel child is missing.")
	if player == null:
		push_error("Main: Player child is missing.")
	if hud == null:
		push_error("Main: HUD child is missing.")
