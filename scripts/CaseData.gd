class_name CaseData
extends Resource

const ClueDataScript := preload("res://scripts/ClueData.gd")
const SuspectDataScript := preload("res://scripts/SuspectData.gd")

@export var chapter: int = 1
@export var title: String = ""
@export_multiline var summary: String = ""
## Name of the guilty suspect (must match one SuspectData.name).
@export var culprit: String = ""
## The single accent colour the noir post-process keeps for this case.
@export var accent_color: Color = Color(0.85, 0.1, 0.1)
@export var clues: Array[ClueDataScript] = []
@export var suspects: Array[SuspectDataScript] = []


func get_clue_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for c in clues:
		ids.append(c.id)
	return ids


func get_clue(id: String) -> ClueDataScript:
	for c in clues:
		if c.id == id:
			return c
	return null


func get_suspect(suspect_name: String) -> SuspectDataScript:
	for s in suspects:
		if s.name == suspect_name:
			return s
	return null


func clues_in_room(room: String) -> Array[ClueDataScript]:
	var out: Array[ClueDataScript] = []
	for c in clues:
		if c.room == room:
			out.append(c)
	return out


func suspects_in_room(room: String) -> Array[SuspectDataScript]:
	var out: Array[SuspectDataScript] = []
	for s in suspects:
		if s.room == room:
			out.append(s)
	return out
