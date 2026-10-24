extends "res://tests/laboratory_render_checks.gd"

func _initialize() -> void:
    folder = ProjectSettings.globalize_path("res://../production/qa/evidence/environment-v023/laboratory")
    call_deferred("run")
