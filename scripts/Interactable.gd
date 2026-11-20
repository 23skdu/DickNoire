class_name Interactable
extends Area3D

@export var prompt_text: String = "Press E to interact"

func interact(_player: Node3D) -> void:
	pass

func get_prompt() -> String:
	return prompt_text
