extends Node

## Connects RaceManager signals to RaceHUD and ResultsScreen.

@onready var race_manager: RaceManager = get_parent() as RaceManager
@onready var race_hud: RaceHUD = $"../UI/RaceHUD"
@onready var results_screen: ResultsScreen = $"../UI/ResultsScreen"


func _ready() -> void:
	call_deferred("_bind")


func _bind() -> void:
	race_hud.bind_race_manager(race_manager)
	race_manager.race_finished.connect(_on_race_finished)


func _on_race_finished(standings: Array[Dictionary]) -> void:
	results_screen.show_results(standings)
