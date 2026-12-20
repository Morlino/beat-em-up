extends Control


@export_range(0.0, 100.0, 1.0) var max_hp: float = 100.0
@export_range(0.0, 100.0, 1.0) var hp: float = 84.0
@export_range(0.0, 100.0, 1.0) var max_energy: float = 100.0
@export_range(0.0, 100.0, 1.0) var energy: float = 72.0
@export_range(1, 99, 1) var level: int = 3

@onready var level_label: Label = $Stats/LevelLabel
@onready var hp_fill: ColorRect = $Stats/Bars/HPTrack/HPFill
@onready var energy_fill: ColorRect = $Stats/Bars/EnergyTrack/EnergyFill
@onready var encounter_label: Label = $EncounterLabel


func _ready() -> void:
	update_stats()


func update_stats() -> void:
	level_label.text = "Lv. %d" % level
	_set_bar_fill(hp_fill, hp, max_hp)
	_set_bar_fill(energy_fill, energy, max_energy)


func set_hp(value: float) -> void:
	hp = clampf(value, 0.0, max_hp)
	_set_bar_fill(hp_fill, hp, max_hp)


func set_energy(value: float) -> void:
	energy = clampf(value, 0.0, max_energy)
	_set_bar_fill(energy_fill, energy, max_energy)


func set_level(value: int) -> void:
	level = maxi(value, 1)
	level_label.text = "Lv. %d" % level


func set_enemies_remaining(count: int) -> void:
	encounter_label.text = "ENEMIES %02d" % maxi(count, 0)
	encounter_label.visible = true


func show_encounter_clear() -> void:
	encounter_label.text = "AREA CLEAR"
	encounter_label.visible = true


func _set_bar_fill(fill: ColorRect, value: float, maximum: float) -> void:
	if fill == null:
		return
	var ratio: float = 0.0
	if maximum > 0.0:
		ratio = clampf(value / maximum, 0.0, 1.0)
	fill.anchor_right = ratio
