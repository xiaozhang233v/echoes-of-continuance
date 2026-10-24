extends "res://tests/laboratory_render_checks.gd"

func _initialize() -> void:
    folder = ProjectSettings.globalize_path("res://../production/qa/evidence/art-v026/laboratory")
    call_deferred("run")
