class_name ClueData
extends Resource

## One piece of evidence in a case.

@export var id: String = ""
@export var title: String = ""
@export_multiline var description: String = ""
## Room scene name (res://scenes/rooms/<room>.tscn) the clue is placed in.
@export var room: String = "office"
## Index of the ClueSpots/Spot<n> marker inside the room.
@export var spot: int = 0
## Icon key, see SpriteLibrary.ICONS.
@export var icon: String = "letter"
## Hidden in a moiré interference pattern (S8): revealed only by holding the
## crosshair on it to align the fringes; E alone will not collect it.
@export var hidden: bool = false
