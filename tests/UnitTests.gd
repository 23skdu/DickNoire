extends Node

func _ready() -> void:
	var gm = get_node("/root/GameManager")
	# clean state
	gm.clues.clear()
	gm.reputation = 0
	# collect clue
	gm.collect_clue("test_clue", "desc")
	assert(gm.has_clue("test_clue"), "collect failed")
	assert(gm.clues.size() == 1, "clue count wrong")
	# duplicate
	gm.collect_clue("test_clue", "desc")
	assert(gm.clues.size() == 1, "duplicate added")
	# save/load
	gm.save_game()
	var ok = gm.load_game()
	assert(ok, "load failed")
	assert(gm.has_clue("test_clue"), "loaded clue missing")
	print("Unit tests passed.")
	get_tree().quit(0)