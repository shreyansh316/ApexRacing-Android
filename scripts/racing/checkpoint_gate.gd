class_name CheckpointGate
extends Area3D

## Ordered checkpoint gate that detects vehicles passing through.

signal vehicle_passed(checkpoint_index: int, vehicle: RigidBody3D)

@export var checkpoint_index: int = 0


func _ready() -> void:
	collision_layer = GameConstants.LAYER_CHECKPOINTS
	collision_mask = GameConstants.LAYER_PLAYER | GameConstants.LAYER_AI
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is RigidBody3D and body.has_method("get_speed_kmh"):
		vehicle_passed.emit(checkpoint_index, body)
