extends SceneTree

## Builds resources/cases/case_<n>.tres and the "Case Files" section of
## docs/design.md from the CASES table below.
##
##   godot --headless --script res://tools/build_cases.gd
##
## The .tres files are the runtime source of truth (they can be edited in the
## Godot inspector); this table is the authoring source used to (re)generate
## them in bulk.

const CaseDataScript := preload("res://scripts/CaseData.gd")
const ClueDataScript := preload("res://scripts/ClueData.gd")
const SuspectDataScript := preload("res://scripts/SuspectData.gd")

const DOC_PATH := "res://docs/design.md"
const DOC_BEGIN := "<!-- CASES:BEGIN -->"
const DOC_END := "<!-- CASES:END -->"

# clue:    [id, title, room, spot, icon, description, hidden? (S8 moiré reveal)]
# suspect: [name, archetype, room, spot, contradiction, [lines], confession,
#           pressure_seconds? (S7 timed interrogation; chapter 2 = 30)]
const CASES := [
	{
		"chapter": 1, "title": "The Cigarette Case", "accent": Color(0.85, 0.12, 0.12),
		"summary": "A missing cigarette case leads Dick Noire into the docks.",
		"culprit": "Mara Voss",
		"clues": [
			["cigarette_case", "Cigarette Case", "office", 0, "cigarette_case", "Engraved cigarette case found near the door. The initials read M.V."],
			["ledger", "Dock Ledger", "docks", 0, "ledger", "A water-damaged ledger from the docks. Payments to 'M' every Friday.", true],
			["photo", "Pier Nine Photo", "warehouse", 0, "photo", "A photo of the suspect at the docks, timestamped the night of the theft."],
		],
		"suspects": [
			["Mara Voss", "femme_fatale", "warehouse", 0, "ledger",
				["You shouldn't be here.", "I know nothing about the case.", "Leave before I call the cops."],
				"Fine. The ledger is mine, and so was the case. Somebody owed me."],
			["Eddie Malloy", "dockworker", "docks", 0, "photo",
				["I just load the crates, pal.", "Never seen no dame around here.", "Pier nine? Closed that night."],
				"Okay, okay. I saw her at pier nine. She paid me to forget."],
		],
	},
	{
		"chapter": 2, "title": "The Neon Widow", "accent": Color(0.1, 0.8, 0.45),
		"summary": "A jazz singer vanishes after her final set at the Blue Parrot.",
		"culprit": "Councilman Voss",
		"clues": [
			["setlist_note", "Coded Setlist", "blue_parrot", 0, "letter", "A setlist with a coded message: 'Pier 4 - midnight - bring it all'."],
			["locket", "Silver Locket", "blue_parrot", 1, "locket", "A locket from the club's lost-and-found, engraved 'To V, from A'."],
			["blackmail_letter", "Blackmail Letter", "mansion", 0, "letter", "A letter demanding payment, or the councilman's secrets go to the papers.", true],
			["photo_alibi", "Precinct Photo", "precinct", 0, "photo", "A photo placing the councilman at the docks when he swore he was home."],
		],
		"suspects": [
			["Silk Malone", "mobster", "blue_parrot", 0, "locket",
				["Vivian sang her set and left. End of story.", "I run a clean joint, detective.", "Ask the band, not me."],
				"That locket... the councilman gave it to her. He came looking for her that night.", 30],
			["Councilman Voss", "aristocrat", "mansion", 0, "photo_alibi",
				["I was home all evening, with the doors locked.", "My wife has enemies. Find them.", "I'll have your license for this."],
				"She was going to the papers. I only wanted the letters back. It went wrong.", 30],
			["Mara Voss", "femme_fatale", "precinct", 0, "blackmail_letter",
				["Back again, Noire? I'm on the right side this time.", "The councilman is my cousin. Leave family out of it.", "I didn't write any letters."],
				"Vivian wrote it, not me. I just told her where to send it.", 30],
		],
	},
	{
		"chapter": 3, "title": "Dead Man's Ledger", "accent": Color(0.95, 0.65, 0.15),
		"summary": "A bookkeeper is fished out of the harbor with his pockets turned out.",
		"culprit": "Lou Brannigan",
		"clues": [
			["brass_key", "Locker Key", "office", 0, "key", "A locker key mailed to the office in an unmarked envelope."],
			["ferry_ticket", "Ferry Ticket", "docks", 1, "ticket", "A ferry ticket stamped 11:40 PM the night of the murder."],
			["torn_page", "Torn Ledger Page", "warehouse", 1, "ledger", "A page torn from the dead man's books: the union payroll doesn't add up.", true],
			["payroll_cash", "Payroll Cash", "warehouse", 2, "money", "Banded payroll cash hidden in the foreman's locker."],
		],
		"suspects": [
			["Lou Brannigan", "dockworker", "docks", 0, "payroll_cash",
				["Poor Harvey. Slipped off the pier, they say.", "Payroll's always been square on my docks.", "I was home with the missus."],
				"He found the skim. He was going to the union. I just meant to scare him."],
			["Officer Dan Hale", "cop", "precinct", 0, "ferry_ticket",
				["Accidental drowning. Case closed.", "I walked that pier myself at midnight. Nothing.", "Don't make work for the department, Noire."],
				"I was on the ferry, not the pier. Brannigan pays me to look the other way."],
		],
	},
	{
		"chapter": 4, "title": "Smoke Over Sixth Street", "accent": Color(1.0, 0.45, 0.05),
		"summary": "The Blue Parrot burns down the week its insurance policy doubles.",
		"culprit": "Silk Malone",
		"clues": [
			["matchbook", "Scorched Matchbook", "blue_parrot", 0, "matchbook", "A Blue Parrot matchbook, one match left, found by the back door where the fire started."],
			["insurance_policy", "Insurance Policy", "mansion", 0, "letter", "A fire policy on the club, doubled six days before the blaze."],
			["gas_receipt", "Kerosene Receipt", "docks", 0, "ticket", "A receipt for four cans of kerosene from a dockside chandlery.", true],
			["burned_photo", "Burned Photograph", "precinct", 0, "photo", "Half a photo recovered from the ashes: Silk at the chandlery counter."],
		],
		"suspects": [
			["Silk Malone", "mobster", "blue_parrot", 0, "insurance_policy",
				["My life's work, gone up in smoke.", "Faulty wiring. The fire marshal said so.", "Insurance? Never thought about it."],
				"The club was bleeding money. One match and I'm square with the mob."],
			["Benny Crumb", "bartender", "blue_parrot", 1, "matchbook",
				["I poured drinks till close and went home.", "Never touched the back door.", "Ask Silk about the wiring."],
				"Silk told me to leave the back door open. I didn't know why. I swear."],
		],
	},
	{
		"chapter": 5, "title": "The Glass Heiress", "accent": Color(0.55, 0.3, 0.95),
		"summary": "An heiress collapses at her own engagement party with a glass in her hand.",
		"culprit": "Dr. Adrian Kell",
		"clues": [
			["poison_vial", "Apothecary Vial", "mansion", 0, "bottle", "An empty vial of digitalis in the conservatory planter."],
			["engagement_ring", "Engagement Ring", "mansion", 1, "ring", "The heiress's ring, thrown into the fountain. It's paste."],
			["prescription", "Prescription Slip", "office", 0, "letter", "A prescription for digitalis, signed by Dr. Kell, for a patient who doesn't exist.", true],
			["pharmacy_ledger", "Pharmacy Ledger", "warehouse", 0, "ledger", "A wholesaler's ledger: Dr. Kell bought ten times his usual digitalis."],
		],
		"suspects": [
			["Dr. Adrian Kell", "doctor", "mansion", 0, "pharmacy_ledger",
				["Her heart was always weak. Tragic.", "I prescribe digitalis rarely, and carefully.", "I was at her side within seconds."],
				"She changed her will to cut out the clinic. Years of work, for nothing."],
			["Lady Constance Hale", "socialite", "mansion", 1, "engagement_ring",
				["My niece was the light of this house.", "The ring? A family heirloom, of course.", "I barely spoke to the doctor."],
				"I sold the real diamond to cover my debts. Vulgar, yes. Murder, no."],
		],
	},
	{
		"chapter": 6, "title": "Reel Trouble", "accent": Color(0.95, 0.85, 0.2),
		"summary": "A reel of film that could sink a studio is stolen from a locked vault.",
		"culprit": "Vera Sterling",
		"clues": [
			["film_canister", "Empty Canister", "warehouse", 0, "film", "The vault's film canister, empty, dumped in a warehouse crate."],
			["studio_pass", "Studio Pass", "blue_parrot", 0, "ticket", "An after-hours studio pass dropped in a booth at the Blue Parrot."],
			["vault_key", "Vault Key", "office", 0, "key", "A duplicate vault key, cut last week, left in Dick's mail slot."],
			["negative_strip", "Film Negative", "docks", 0, "photo", "A strip of negative showing Vera Sterling at the vault door.", true],
		],
		"suspects": [
			["Vera Sterling", "femme_fatale", "blue_parrot", 0, "negative_strip",
				["Darling, I was on set all night.", "Film vaults bore me to tears.", "Max is the one with secrets."],
				"That reel was my screen test with a dead man. It would have ended me."],
			["Max Dunmore", "aristocrat", "mansion", 0, "film_canister",
				["The studio is the victim here.", "I haven't seen that canister in years.", "Find my film, Noire, and name your price."],
				"I had the canister moved before the theft. Insurance. I didn't take the reel."],
		],
	},
	{
		"chapter": 7, "title": "Badge of Dishonor", "accent": Color(0.2, 0.45, 1.0),
		"summary": "An honest cop is framed for a robbery he tried to stop.",
		"culprit": "Captain Roy Gaffney",
		"clues": [
			["evidence_tag", "Evidence Tag", "precinct", 0, "letter", "An evidence tag rewritten in a different hand."],
			["duty_roster", "Duty Roster", "precinct", 1, "ledger", "The roster puts the captain off duty, but his car was logged out.", true],
			["service_revolver", "Service Revolver", "warehouse", 0, "revolver", "A police revolver with the serial filed off, stashed with the loot."],
			["bribe_money", "Bribe Money", "docks", 0, "money", "Marked bills from the robbery, paid out on the docks."],
		],
		"suspects": [
			["Captain Roy Gaffney", "cop", "precinct", 0, "duty_roster",
				["Kowalski was dirty. Sad, but true.", "I was home asleep that night.", "Leave the department to the department."],
				"The robbery was my pension plan. Kowalski got in the way."],
			["Eddie Malloy", "dockworker", "docks", 0, "bribe_money",
				["Back again? I keep my nose clean now.", "I don't know no cops.", "Money? On my wages?"],
				"A captain paid me to stash a bag. I didn't ask what was in it."],
		],
	},
	{
		"chapter": 8, "title": "The Switchblade Sonata", "accent": Color(0.9, 0.1, 0.55),
		"summary": "The Blue Parrot's piano man is found stabbed between sets.",
		"culprit": "Benny Crumb",
		"clues": [
			["switchblade", "Switchblade", "blue_parrot", 0, "knife", "A switchblade wiped clean, wedged under the piano."],
			["sheet_music", "Sheet Music", "blue_parrot", 1, "letter", "Sheet music with IOUs scribbled in the margins."],
			["pawn_ticket", "Pawn Ticket", "docks", 0, "ticket", "A pawn ticket for a knife, redeemed the day before the murder.", true],
			["bar_tab", "Bar Tab", "precinct", 0, "ledger", "A bar tab logged into evidence: the bartender owed the pianist $400."],
		],
		"suspects": [
			["Benny Crumb", "bartender", "blue_parrot", 0, "pawn_ticket",
				["Sammy was a pal. Best piano in town.", "I was behind the bar all night.", "I don't own a knife."],
				"He was going to tell Silk about the money. I just wanted him quiet."],
			["Lena Marsh", "femme_fatale", "precinct", 0, "switchblade",
				["Sammy and I were through months ago.", "I sang my set and went home.", "Cops dragged me in for nothing."],
				"The blade isn't mine, but I saw Benny follow him backstage."],
		],
	},
	{
		"chapter": 9, "title": "Diamonds in the Rain", "accent": Color(0.4, 0.85, 1.0),
		"summary": "The Hale diamonds vanish from a locked safe on the stormiest night of the year.",
		"culprit": "Lady Constance Hale",
		"clues": [
			["safe_key", "Safe Key", "mansion", 0, "key", "The safe key, still on Lady Hale's chatelaine."],
			["cargo_manifest", "Cargo Manifest", "docks", 0, "ledger", "A manifest for a crate shipped abroad under Lady Hale's maiden name.", true],
			["diamond_ring", "Diamond Ring", "warehouse", 0, "ring", "A Hale diamond reset in a cheap ring, found in a fence's crate."],
			["insurance_letter", "Insurance Claim", "office", 0, "letter", "A claim for the diamonds, filed an hour before the theft was reported."],
		],
		"suspects": [
			["Lady Constance Hale", "socialite", "mansion", 0, "cargo_manifest",
				["Those stones were my late husband's pride.", "The safe was locked. Only I have the key.", "I've never set foot on the docks."],
				"The insurance pays more than any fence. The debts were drowning me."],
			["Silk Malone", "mobster", "warehouse", 0, "diamond_ring",
				["I'm in the import business now. Legit.", "Diamonds? Not my line.", "That crate came sealed."],
				"The lady sold me the stones herself. I figured, why ask questions?"],
		],
	},
	{
		"chapter": 10, "title": "The Doctor's Alibi", "accent": Color(0.6, 1.0, 0.3),
		"summary": "A body vanishes from the city morgue the night before its autopsy.",
		"culprit": "Officer Dan Hale",
		"clues": [
			["morgue_tag", "Toe Tag", "precinct", 0, "letter", "The missing body's toe tag, initialled by the officer on duty."],
			["surgical_bottle", "Ether Bottle", "warehouse", 0, "bottle", "An ether bottle from the morgue's stores."],
			["night_ferry", "Night Ferry Ticket", "docks", 0, "ticket", "A ferry ticket for a passenger travelling with a 'large trunk'.", true],
			["signet_ring", "Signet Ring", "mansion", 0, "ring", "A police academy signet ring found in the morgue van."],
		],
		"suspects": [
			["Dr. Adrian Kell", "doctor", "warehouse", 0, "surgical_bottle",
				["Paroled and reformed, detective.", "I have no business with the morgue.", "Ether? I haven't touched it in years."],
				"Hale needed the body to disappear before anyone saw the bullet. I sold him ether. That's all."],
			["Officer Dan Hale", "cop", "precinct", 0, "night_ferry",
				["Bodies don't walk, Noire. Clerical error.", "I was on desk duty all night.", "My ring? Lost it years ago."],
				"The autopsy would have found my bullet. I couldn't let it happen."],
		],
	},
	{
		"chapter": 11, "title": "The Last Case of Dick Noire", "accent": Color(1.0, 0.0, 0.0),
		"summary": "Every case was a thread. Tonight Dick Noire pulls them all and finds the hand on the other end.",
		"culprit": "Mara Voss",
		"clues": [
			["master_ledger", "Master Ledger", "office", 0, "ledger", "The master ledger tying every case to one account: 'M.V. Holdings'."],
			["voss_letter", "Voss Letter", "mansion", 0, "letter", "A letter from the councilman: 'Mara runs it all. I only signed.'"],
			["harbor_photo", "Harbor Photo", "docks", 0, "photo", "A photo of Mara Voss paying off Gaffney, Brannigan and Silk on one pier.", true],
			["smoking_gun", "Smoking Gun", "warehouse", 0, "revolver", "A pearl-handled revolver registered to M.V. Holdings."],
		],
		"suspects": [
			["Mara Voss", "femme_fatale", "warehouse", 0, "harbor_photo",
				["You always come back to me, Noire.", "I'm a businesswoman. Nothing more.", "Prove a thing. I dare you."],
				"Every racket in this city paid me. You were the only thing I couldn't buy."],
			["Councilman Voss", "aristocrat", "mansion", 0, "voss_letter",
				["Prison was educational, detective.", "My cousin is a respectable woman.", "I've said all I'll say."],
				"Mara ran it all from the start. I was just the name on the door."],
			["Silk Malone", "mobster", "blue_parrot", 0, "master_ledger",
				["The Parrot's rebuilt. Better than ever.", "Who pays my rent? A holding company.", "I just pour the drinks now."],
				"M.V. Holdings owns the Parrot, the docks, half the force. Mara's the M.V."],
		],
	},
]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://resources/cases"))
	for data in CASES:
		var c = CaseDataScript.new()
		c.chapter = data["chapter"]
		c.title = data["title"]
		c.summary = data["summary"]
		c.culprit = data["culprit"]
		c.accent_color = data["accent"]
		for row in data["clues"]:
			var cl = ClueDataScript.new()
			cl.id = row[0]
			cl.title = row[1]
			cl.room = row[2]
			cl.spot = row[3]
			cl.icon = row[4]
			cl.description = row[5]
			cl.hidden = row.size() > 6 and bool(row[6])
			c.clues.append(cl)
		for row in data["suspects"]:
			var s = SuspectDataScript.new()
			s.name = row[0]
			s.archetype = row[1]
			s.room = row[2]
			s.spot = row[3]
			s.contradiction_clue = row[4]
			s.dialogue = PackedStringArray(row[5])
			s.confession = row[6]
			s.pressure_seconds = int(row[7]) if row.size() > 7 else 0
			c.suspects.append(s)
		var path := "res://resources/cases/case_%d.tres" % c.chapter
		var err := ResourceSaver.save(c, path)
		print("%s -> %s" % [path, error_string(err)])
	_write_docs()
	quit()


func _write_docs() -> void:
	var md := DOC_BEGIN + "\n\n# Case Files\n\n"
	md += "Generated from `tools/build_cases.gd` - edit the table there and re-run it.\n"
	for data in CASES:
		md += "\n## Chapter %d - \"%s\"\n\n" % [data["chapter"], data["title"]]
		md += "%s\n\n" % data["summary"]
		md += "- **Culprit:** %s\n" % data["culprit"]
		md += "- **Accent colour:** `#%s`\n\n" % Color(data["accent"]).to_html(false)
		md += "### Clues\n\n| Clue | Room | Description |\n|------|------|-------------|\n"
		for row in data["clues"]:
			md += "| `%s` %s | %s | %s |\n" % [row[0], row[1], row[2], row[5]]
		md += "\n### Suspects\n\n| Suspect | Room | Breaks on | Confession |\n|---------|------|-----------|------------|\n"
		for row in data["suspects"]:
			md += "| %s (%s) | %s | `%s` | %s |\n" % [row[0], row[1], row[2], row[4], row[6]]
	md += "\n" + DOC_END + "\n"

	var f := FileAccess.open(DOC_PATH, FileAccess.READ)
	var text := f.get_as_text()
	f.close()
	var begin := text.find(DOC_BEGIN)
	var end := text.find(DOC_END)
	if begin >= 0 and end > begin:
		text = text.substr(0, begin) + md + text.substr(end + DOC_END.length() + 1)
	else:
		text = text.strip_edges() + "\n\n" + md
	f = FileAccess.open(DOC_PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print("docs/design.md case files updated")
