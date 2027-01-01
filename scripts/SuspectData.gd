class_name SuspectData
extends Resource

## A character who can be interrogated in a case.

@export var name: String = ""
## Sprite archetype key, see SpriteLibrary.ARCHETYPES.
@export var archetype: String = "mobster"
@export var room: String = "office"
## Index of the NPCSpots/Spot<n> marker inside the room.
@export var spot: int = 0
@export var dialogue: PackedStringArray = PackedStringArray()
## Presenting this clue breaks the suspect's story.
@export var contradiction_clue: String = ""
@export_multiline var confession: String = ""
## Timed-interrogation allowance in seconds (S7); 0 = untimed. Chapter 2
## suspects are under pressure: run out of composure and they shut down.
@export var pressure_seconds: int = 0
