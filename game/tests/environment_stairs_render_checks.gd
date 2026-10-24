extends "res://tests/service_stairs_render_checks.gd"

func _initialize() -> void:
    folder = ProjectSettings.globalize_path("res://../production/qa/evidence/environment-v023/stairs")
    call_deferred("run")
