# Dick Noire — Design Document

## Overview

**Dick Noire** is a 3D detective adventure game built in Godot 4, set in the
"film moiré" detective genre: hardboiled film noir filtered through a moiré
pattern aesthetic — high-contrast black and white, venetian-blind shadows,
rain-slicked streets, and shimmering interference fringes that hint at
hidden truths.

You play as **Dick Noire**, a private eye operating out of a cramped
third-floor office. Each case sends him into the city's underbelly to
uncover conspiracies, interrogate suspects, and piece together clues.

## Protagonist

- **Name:** Dick Noire
- **Role:** Private Investigator
- **Look:** Trench coat, fedora, perpetually lit cigarette, world-weary eyes.
- **Voice:** Dry, sardonic internal monologue (noir narration).
- **Skills:** Observation, interrogation, lockpicking, marksmanship (last resort).

## Core Gameplay Loop

1. **Receive a case** — a client visits the office or leaves a note.
2. **Investigate** — explore 3D environments, collect clues, photograph evidence.
3. **Interrogate** — dialogue trees with suspects; present evidence to break lies.
4. **Deduce** — pin clues on the case board to form conclusions.
5. **Confront** — final accusation; outcomes affect reputation and future cases.

## Setting

- **City:** An unnamed, rain-soaked metropolis of the 1940s–50s.
- **Key Locations:** Dick's office, the docks, a jazz club, a mansion, the
  police precinct, a warehouse district.
- **Time:** Always night or dusk; daylight never breaks.

## Art Direction

- **Palette:** Pure black and white with a single accent color per case
  (e.g. crimson blood, amber lamplight, emerald neon).
- **Lighting:** Low-key, high contrast, long shadows, venetian-blind slats.
- **Moiré Motif:** Interference patterns appear on surfaces hiding secrets;
  aligning the pattern reveals hidden text/objects.
- **Characters:** Stylized silhouettes, exaggerated features, minimal animation
  cycles emphasizing mood.

**Enforcement.** The palette, contrast and moiré rules are machine-checked as
gate **G5** (`tests/ArtStyle.gd`, run from `_test_art_style()` in
`tests/UnitTests.gd`): every PNG under `assets/sprites/**` must be greyscale,
carry luminance std. dev. ≥ 0.25 with hot highlights and crushed blacks, show
fine line work, and correlate ≥ 0.06 with the reference interference grating.
Sprites are re-graded with `tools/apply_art_style.gd`; `tools/art_report.gd`
prints the numbers. Full metric definitions and thresholds are in
`docs/gates.md` §5.

The **accent color per case** is authored — every `resources/cases/case_*.tres`
carries `accent_color` — and is now applied at runtime: `shaders/noir_screen.gdshader`
exposes an `accent_color` uniform (default crimson) and tints hot highlights
toward it, and `Game._ready` pushes `CaseData.accent_color` into the shader
material for the active case. Verified by `_test_game_scene` (case 1 accent
`Color(0.85, 0.12, 0.12)`).

## Main Menu

- Black and white crime-scene backdrop.
- Slow rain, distant neon flicker, a lone streetlamp.
- Title "DICK NOIRE" in noir title card typography.
- Menu options fade in like case-file stamps.

## Audio

- Jazz trio score (piano, upright bass, brushed snare).
- Diegetic rain, footsteps on wet pavement, typewriter clicks.
- Stingers on clue discovery and accusation.

## Technical Notes

- Engine: Godot 4.x (Forward+ renderer).
- Target: PC (Windows/Linux/macOS), 1080p minimum.
- Input: Keyboard + mouse; gamepad supported.
- Save system: Per-case save slots with autosave.

## Milestones

1. **Prototype** — movement, camera, one room, one clue.
2. **Vertical Slice** — full case with interrogation and deduction board.
3. **Alpha** — three cases, all core systems.
4. **Beta** — content complete, polish, bug fixing.
5. **Release** — ship.

## Open Questions

Resolved during development (roadmap S1–S17):

- How forgiving should failed accusations be? — Moderately: −5 reputation
  once per wrongly accused suspect per case, clamped at 0, never repeatable
  by spam-clicking (S9).
- Should cases be linear or branching? — Linear campaign of 11 chapters with
  branching endings: accuse a culprit whose alibi you broke for the
  "confessed" ending (+15), or convict them silent (+10) (S12).
- Multiplayer interrogation (co-op detectives)? — Local co-op: a second
  detective (arrow keys / gamepad 1) joins in-scene and shares clues,
  dialogue and panels with Player 1 (S15).

<!-- CASES:BEGIN -->

# Case Files

Generated from `tools/build_cases.gd` - edit the table there and re-run it.

## Chapter 1 - "The Cigarette Case"

A missing cigarette case leads Dick Noire into the docks.

- **Culprit:** Mara Voss
- **Accent colour:** `#d91f1f`

### Clues

| Clue | Room | Description |
|------|------|-------------|
| `cigarette_case` Cigarette Case | office | Engraved cigarette case found near the door. The initials read M.V. |
| `ledger` Dock Ledger | docks | A water-damaged ledger from the docks. Payments to 'M' every Friday. |
| `photo` Pier Nine Photo | warehouse | A photo of the suspect at the docks, timestamped the night of the theft. |

### Suspects

| Suspect | Room | Breaks on | Confession |
|---------|------|-----------|------------|
| Mara Voss (femme_fatale) | warehouse | `ledger` | Fine. The ledger is mine, and so was the case. Somebody owed me. |
| Eddie Malloy (dockworker) | docks | `photo` | Okay, okay. I saw her at pier nine. She paid me to forget. |

## Chapter 2 - "The Neon Widow"

A jazz singer vanishes after her final set at the Blue Parrot.

- **Culprit:** Councilman Voss
- **Accent colour:** `#1acc73`

### Clues

| Clue | Room | Description |
|------|------|-------------|
| `setlist_note` Coded Setlist | blue_parrot | A setlist with a coded message: 'Pier 4 - midnight - bring it all'. |
| `locket` Silver Locket | blue_parrot | A locket from the club's lost-and-found, engraved 'To V, from A'. |
| `blackmail_letter` Blackmail Letter | mansion | A letter demanding payment, or the councilman's secrets go to the papers. |
| `photo_alibi` Precinct Photo | precinct | A photo placing the councilman at the docks when he swore he was home. |

### Suspects

| Suspect | Room | Breaks on | Confession |
|---------|------|-----------|------------|
| Silk Malone (mobster) | blue_parrot | `locket` | That locket... the councilman gave it to her. He came looking for her that night. |
| Councilman Voss (aristocrat) | mansion | `photo_alibi` | She was going to the papers. I only wanted the letters back. It went wrong. |
| Mara Voss (femme_fatale) | precinct | `blackmail_letter` | Vivian wrote it, not me. I just told her where to send it. |

## Chapter 3 - "Dead Man's Ledger"

A bookkeeper is fished out of the harbor with his pockets turned out.

- **Culprit:** Lou Brannigan
- **Accent colour:** `#f2a626`

### Clues

| Clue | Room | Description |
|------|------|-------------|
| `brass_key` Locker Key | office | A locker key mailed to the office in an unmarked envelope. |
| `ferry_ticket` Ferry Ticket | docks | A ferry ticket stamped 11:40 PM the night of the murder. |
| `torn_page` Torn Ledger Page | warehouse | A page torn from the dead man's books: the union payroll doesn't add up. |
| `payroll_cash` Payroll Cash | warehouse | Banded payroll cash hidden in the foreman's locker. |

### Suspects

| Suspect | Room | Breaks on | Confession |
|---------|------|-----------|------------|
| Lou Brannigan (dockworker) | docks | `payroll_cash` | He found the skim. He was going to the union. I just meant to scare him. |
| Officer Dan Hale (cop) | precinct | `ferry_ticket` | I was on the ferry, not the pier. Brannigan pays me to look the other way. |

## Chapter 4 - "Smoke Over Sixth Street"

The Blue Parrot burns down the week its insurance policy doubles.

- **Culprit:** Silk Malone
- **Accent colour:** `#ff730d`

### Clues

| Clue | Room | Description |
|------|------|-------------|
| `matchbook` Scorched Matchbook | blue_parrot | A Blue Parrot matchbook, one match left, found by the back door where the fire started. |
| `insurance_policy` Insurance Policy | mansion | A fire policy on the club, doubled six days before the blaze. |
| `gas_receipt` Kerosene Receipt | docks | A receipt for four cans of kerosene from a dockside chandlery. |
| `burned_photo` Burned Photograph | precinct | Half a photo recovered from the ashes: Silk at the chandlery counter. |

### Suspects

| Suspect | Room | Breaks on | Confession |
|---------|------|-----------|------------|
| Silk Malone (mobster) | blue_parrot | `insurance_policy` | The club was bleeding money. One match and I'm square with the mob. |
| Benny Crumb (bartender) | blue_parrot | `matchbook` | Silk told me to leave the back door open. I didn't know why. I swear. |

## Chapter 5 - "The Glass Heiress"

An heiress collapses at her own engagement party with a glass in her hand.

- **Culprit:** Dr. Adrian Kell
- **Accent colour:** `#8c4df2`

### Clues

| Clue | Room | Description |
|------|------|-------------|
| `poison_vial` Apothecary Vial | mansion | An empty vial of digitalis in the conservatory planter. |
| `engagement_ring` Engagement Ring | mansion | The heiress's ring, thrown into the fountain. It's paste. |
| `prescription` Prescription Slip | office | A prescription for digitalis, signed by Dr. Kell, for a patient who doesn't exist. |
| `pharmacy_ledger` Pharmacy Ledger | warehouse | A wholesaler's ledger: Dr. Kell bought ten times his usual digitalis. |

### Suspects

| Suspect | Room | Breaks on | Confession |
|---------|------|-----------|------------|
| Dr. Adrian Kell (doctor) | mansion | `pharmacy_ledger` | She changed her will to cut out the clinic. Years of work, for nothing. |
| Lady Constance Hale (socialite) | mansion | `engagement_ring` | I sold the real diamond to cover my debts. Vulgar, yes. Murder, no. |

## Chapter 6 - "Reel Trouble"

A reel of film that could sink a studio is stolen from a locked vault.

- **Culprit:** Vera Sterling
- **Accent colour:** `#f2d933`

### Clues

| Clue | Room | Description |
|------|------|-------------|
| `film_canister` Empty Canister | warehouse | The vault's film canister, empty, dumped in a warehouse crate. |
| `studio_pass` Studio Pass | blue_parrot | An after-hours studio pass dropped in a booth at the Blue Parrot. |
| `vault_key` Vault Key | office | A duplicate vault key, cut last week, left in Dick's mail slot. |
| `negative_strip` Film Negative | docks | A strip of negative showing Vera Sterling at the vault door. |

### Suspects

| Suspect | Room | Breaks on | Confession |
|---------|------|-----------|------------|
| Vera Sterling (femme_fatale) | blue_parrot | `negative_strip` | That reel was my screen test with a dead man. It would have ended me. |
| Max Dunmore (aristocrat) | mansion | `film_canister` | I had the canister moved before the theft. Insurance. I didn't take the reel. |

## Chapter 7 - "Badge of Dishonor"

An honest cop is framed for a robbery he tried to stop.

- **Culprit:** Captain Roy Gaffney
- **Accent colour:** `#3373ff`

### Clues

| Clue | Room | Description |
|------|------|-------------|
| `evidence_tag` Evidence Tag | precinct | An evidence tag rewritten in a different hand. |
| `duty_roster` Duty Roster | precinct | The roster puts the captain off duty, but his car was logged out. |
| `service_revolver` Service Revolver | warehouse | A police revolver with the serial filed off, stashed with the loot. |
| `bribe_money` Bribe Money | docks | Marked bills from the robbery, paid out on the docks. |

### Suspects

| Suspect | Room | Breaks on | Confession |
|---------|------|-----------|------------|
| Captain Roy Gaffney (cop) | precinct | `duty_roster` | The robbery was my pension plan. Kowalski got in the way. |
| Eddie Malloy (dockworker) | docks | `bribe_money` | A captain paid me to stash a bag. I didn't ask what was in it. |

## Chapter 8 - "The Switchblade Sonata"

The Blue Parrot's piano man is found stabbed between sets.

- **Culprit:** Benny Crumb
- **Accent colour:** `#e61a8c`

### Clues

| Clue | Room | Description |
|------|------|-------------|
| `switchblade` Switchblade | blue_parrot | A switchblade wiped clean, wedged under the piano. |
| `sheet_music` Sheet Music | blue_parrot | Sheet music with IOUs scribbled in the margins. |
| `pawn_ticket` Pawn Ticket | docks | A pawn ticket for a knife, redeemed the day before the murder. |
| `bar_tab` Bar Tab | precinct | A bar tab logged into evidence: the bartender owed the pianist $400. |

### Suspects

| Suspect | Room | Breaks on | Confession |
|---------|------|-----------|------------|
| Benny Crumb (bartender) | blue_parrot | `pawn_ticket` | He was going to tell Silk about the money. I just wanted him quiet. |
| Lena Marsh (femme_fatale) | precinct | `switchblade` | The blade isn't mine, but I saw Benny follow him backstage. |

## Chapter 9 - "Diamonds in the Rain"

The Hale diamonds vanish from a locked safe on the stormiest night of the year.

- **Culprit:** Lady Constance Hale
- **Accent colour:** `#66d9ff`

### Clues

| Clue | Room | Description |
|------|------|-------------|
| `safe_key` Safe Key | mansion | The safe key, still on Lady Hale's chatelaine. |
| `cargo_manifest` Cargo Manifest | docks | A manifest for a crate shipped abroad under Lady Hale's maiden name. |
| `diamond_ring` Diamond Ring | warehouse | A Hale diamond reset in a cheap ring, found in a fence's crate. |
| `insurance_letter` Insurance Claim | office | A claim for the diamonds, filed an hour before the theft was reported. |

### Suspects

| Suspect | Room | Breaks on | Confession |
|---------|------|-----------|------------|
| Lady Constance Hale (socialite) | mansion | `cargo_manifest` | The insurance pays more than any fence. The debts were drowning me. |
| Silk Malone (mobster) | warehouse | `diamond_ring` | The lady sold me the stones herself. I figured, why ask questions? |

## Chapter 10 - "The Doctor's Alibi"

A body vanishes from the city morgue the night before its autopsy.

- **Culprit:** Officer Dan Hale
- **Accent colour:** `#99ff4d`

### Clues

| Clue | Room | Description |
|------|------|-------------|
| `morgue_tag` Toe Tag | precinct | The missing body's toe tag, initialled by the officer on duty. |
| `surgical_bottle` Ether Bottle | warehouse | An ether bottle from the morgue's stores. |
| `night_ferry` Night Ferry Ticket | docks | A ferry ticket for a passenger travelling with a 'large trunk'. |
| `signet_ring` Signet Ring | mansion | A police academy signet ring found in the morgue van. |

### Suspects

| Suspect | Room | Breaks on | Confession |
|---------|------|-----------|------------|
| Dr. Adrian Kell (doctor) | warehouse | `surgical_bottle` | Hale needed the body to disappear before anyone saw the bullet. I sold him ether. That's all. |
| Officer Dan Hale (cop) | precinct | `night_ferry` | The autopsy would have found my bullet. I couldn't let it happen. |

## Chapter 11 - "The Last Case of Dick Noire"

Every case was a thread. Tonight Dick Noire pulls them all and finds the hand on the other end.

- **Culprit:** Mara Voss
- **Accent colour:** `#ff0000`

### Clues

| Clue | Room | Description |
|------|------|-------------|
| `master_ledger` Master Ledger | office | The master ledger tying every case to one account: 'M.V. Holdings'. |
| `voss_letter` Voss Letter | mansion | A letter from the councilman: 'Mara runs it all. I only signed.' |
| `harbor_photo` Harbor Photo | docks | A photo of Mara Voss paying off Gaffney, Brannigan and Silk on one pier. |
| `smoking_gun` Smoking Gun | warehouse | A pearl-handled revolver registered to M.V. Holdings. |

### Suspects

| Suspect | Room | Breaks on | Confession |
|---------|------|-----------|------------|
| Mara Voss (femme_fatale) | warehouse | `harbor_photo` | Every racket in this city paid me. You were the only thing I couldn't buy. |
| Councilman Voss (aristocrat) | mansion | `voss_letter` | Mara ran it all from the start. I was just the name on the door. |
| Silk Malone (mobster) | blue_parrot | `master_ledger` | M.V. Holdings owns the Parrot, the docks, half the force. Mara's the M.V. |

<!-- CASES:END -->
