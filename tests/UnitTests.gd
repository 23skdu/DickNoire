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
	# helpers for missing/unknown clues
	assert(gm.has_clue("missing_clue") == false, "missing clue reported")
	assert(gm.get_clue_description("missing_clue") == "", "missing clue should have empty description")
	assert(gm.get_clue_description("test_clue") == "desc", "description not returned")
	# save/load
	gm.save_game()
	var ok = gm.load_game()
	assert(ok, "load failed")
	assert(gm.has_clue("test_clue"), "loaded clue missing")
	# reputation survives save/load
	gm.reputation = 25
	gm.save_game()
	assert(gm.load_game(), "reputation save/load failed")
	assert(gm.reputation == 25, "reputation not saved/loaded")
	# case data integrity
	_test_case_data()
	# NPC dialogue logic
	_test_npc_dialogue()
	# game scene logic: inventory, deduction board, dialogue, accusation
	_test_game_scene()
	print("Unit tests passed.")
	get_tree().quit(0)


func _test_case_data() -> void:
	var gm = GameManager
	var chapters := []
	for i in range(1, 12):
		var path := "res://resources/cases/case_%d.tres" % i
		var c = load(path)
		assert(c != null, "case file missing: " + path)
		assert(c.get("title") != "", "case %d missing title" % i)
		assert(c.get("summary") != "", "case %d missing summary" % i)
		assert(c.get("clue_ids").size() >= 1, "case %d has no clue ids" % i)
		chapters.append(int(c.get("chapter")))
	for a in range(chapters.size()):
		for b in range(a + 1, chapters.size()):
			assert(chapters[a] != chapters[b], "duplicate case chapter numbers")
	# _load_case resolves the right file
	gm._load_case(2)
	assert(gm.current_case != null, "_load_case failed")
	assert(gm.current_case.get("chapter") == 2, "_load_case loaded wrong chapter")


func _test_npc_dialogue() -> void:
	var npc = load("res://scenes/NPC.tscn").instantiate()
	npc.npc_name = "Detective"
	npc.dialogue = PackedStringArray(["Line one.", "Line two."])
	assert(npc.current_line() == "Line one.", "NPC first line wrong")
	assert(npc.advance(), "NPC should have a second line")
	assert(npc.current_line() == "Line two.", "NPC second line wrong")
	assert(not npc.advance(), "NPC should end after the last line")
	npc.reset_dialogue()
	assert(npc.current_line() == "Line one.", "NPC should restart after reset")
	assert(npc.advance(), "NPC advance after reset failed")
	npc.free()


func _test_game_scene() -> void:
	var game = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	var gm = GameManager
	gm.reputation = 0
	gm.clues.clear()
	game._process(0.0)
	assert(game.hud_label.text == "Chapter 1 | Clues: 0", "game HUD label wrong: " + game.hud_label.text)
	gm.collect_clue("inv_a", "Clue A")
	gm.collect_clue("inv_b", "Clue B")
	game._refresh_inventory()
	assert(game.inventory_vbox != null, "inventory missing")
	assert(game.inventory_vbox.get_child_count() == 2, "inventory not refreshed")
	assert(game.inventory_vbox.get_child(0).text == "- inv_a: Clue A", "inventory label wrong: " + game.inventory_vbox.get_child(0).text)
	assert(game.inventory_vbox.get_child(1).text == "- inv_b: Clue B", "inventory label wrong")
	game._refresh_deduction()
	assert(game.deduction_clues.get_child_count() == 2, "deduction board not refreshed")
	assert(game.deduction_clues.get_child(0).text == "• inv_a", "deduction label wrong")
	# dialogue through the game
	var npc = load("res://scenes/NPC.tscn").instantiate()
	npc.npc_name = "Detective"
	npc.dialogue = PackedStringArray(["Suspect says hi."])
	game.open_dialogue(npc)
	assert(game.dialogue_text.text == "Detective: Suspect says hi.", "dialogue text wrong")
	game._on_dialogue_next()
	assert(game.current_npc == null, "dialogue should close after the last line")
	assert(not game.dialogue_panel.visible, "dialogue panel should be hidden")
	# accusation with enough evidence
	gm.collect_clue("acc_c", "Clue C")
	game._on_accuse("Mara Voss")
	assert(gm.reputation == 10, "correct accusation should add reputation")
	assert(game.accusation_outcome.text == "Correct! Mara Voss is guilty. Reputation +10.", "accusation outcome wrong")
	npc.free()
	game.free()
