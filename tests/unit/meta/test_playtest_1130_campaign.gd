extends TestCase
## The owner-approved fixes from the 2026-11-30 bot playtest (playtest 2), campaign side: a new
## game's crew never starts at cyberpsychosis risk, an empty Night Market restocks the next day,
## and the safehouse wording fixes.


# --- 1. Starting crew at EMP 3 or better (HOUSE-RULE) ---------------------------------------------

func test_new_game_crew_never_starts_at_risk() -> void:
	for s in 120:
		var c := Campaign.new_game(s * 37 + 11)
		for m in c.crew:
			assert_eq(m.psychosis_tier(), 0, "seed %d: %s starts at EMP %d" % [s * 37 + 11, m.display_name, m.raw_stat("EMP")])
			assert_true(m.raw_stat("EMP") >= 3)


func test_new_game_crew_stays_seeded() -> void:
	var a := Campaign.new_game(303)
	var b := Campaign.new_game(303)
	for i in a.crew.size():
		assert_eq(a.crew[i].display_name, b.crew[i].display_name)
		assert_eq(a.crew[i].humanity, b.crew[i].humanity)
	assert_eq(a.crew.size(), 2)
	assert_eq(a.crew[0].role, "solo")
	assert_eq(a.crew[1].role, "netrunner")
	assert_eq(a.dice.rng.state, b.dice.rng.state)


func test_fixers_recruits_keep_their_spread() -> void:
	# Recruit.generate itself is untouched: across many rolls some come at risk.
	var d := Dice.new(5)
	var risky := 0
	for i in 200:
		if Recruit.generate(d, "netrunner").psychosis_tier() > 0:
			risky += 1
	assert_true(risky > 10, "recruits keep the book's spread (%d of 200 at risk)" % risky)


# --- 6. An empty Night Market restocks the next day ---------------------------------------------

func test_a_market_with_nothing_we_sell_moves_on_the_next_day() -> void:
	var c := Campaign.new_game(303)
	c.market = {"opened": c.day, "closes": c.day + 7, "sold": c.day, "categories": ["clothing", "food"], "listings": [], "stock": {}}
	assert_true(NightMarket.spent(c.market))
	assert_false(NightMarket.sold_out(c.market), "it never had stock")
	var note := Shop.market_note(c)
	assert_false(note.to_lower().contains("sold out"), "the fixer's staples are on sale: not SOLD OUT (%s)" % note)
	assert_true(note.contains("nothing we can use"), note)
	var day0 := c.day
	c.rest(1)
	assert_true(int(c.market.opened) > day0, "a new market the next day")


func test_market_note_counts_stock() -> void:
	var c := Campaign.new_game(303)
	c.market = NightMarket.stocked(["weapon/assault_rifle"], c.day, 3)
	c.market.categories = ["test"]
	assert_eq(Shop.market_note(c), "Night Market here · 3 pieces in stock")
	NightMarket.take(c.market, "weapon/assault_rifle", 3)
	assert_true(Shop.market_note(c).contains("picked clean"), Shop.market_note(c))


# --- Minor fixes ------------------------------------------------------------------------------------

func test_pay_figures_round_to_fifty() -> void:
	assert_eq(Campaign.round_pay(1762.5), 1750)
	assert_eq(Campaign.round_pay(660.0), 650)
	assert_eq(Campaign.round_pay(0.0), 0)
	for s in 40:
		var p := MissionBuilder.roll_payment(Dice.new(s), 2350)
		assert_eq(int(p.eb) % 50, 0, "seed %d: %s" % [s, p])
		if p.has("cap"):
			assert_eq(int(p.cap) % 50, 0)
	for s in 6:
		var c := Campaign.new_game(s + 900)
		for g in c.board:
			assert_eq(int(g.pay) % 50, 0, "%s pays %d" % [g.get("title", ""), int(g.pay)])
			if g.has("deadline"):
				assert_eq(int(g.deadline.bonus) % 50, 0, "window bonus %d" % int(g.deadline.bonus))


func test_hire_footer_on_day_one_names_the_district_fixers() -> void:
	var c := Campaign.new_game(303)
	assert_true(FixerScreen.hire_footer(c).begins_with("The fixers who work your district"), FixerScreen.hire_footer(c))
	assert_false(FixerScreen.hire_footer(c).contains("worked for"))
	for fid in World.fixers():
		if not String(fid) in c.contacts:
			c.add_contact(String(fid))
			break
	assert_true(FixerScreen.hire_footer(c).contains("worked for"), "a fixer from a gig: now it does")


func test_no_pitch_opener_claims_a_reputation() -> void:
	var opens: Dictionary = RulesDB.gen("hiring.json").voice.open
	for band in opens:
		for line in opens[band]:
			assert_false(String(line).contains("You've earned"), String(line))


func test_location_names_read_as_names() -> void:
	var locs := World.locations()
	assert_false(locs.is_empty())
	for id in locs:
		var n := String(locs[id].get("name", ""))
		if n.contains("/"):
			assert_eq(n, "Smash/Cut", "a raw slash: %s" % n)


func test_debrief_lines_keep_to_the_objective() -> void:
	var gig := {"kind": "gang_hit", "focus": {"label": "a fixer's notebook", "short": "fixer's notebook", "marker": "NOTEBOOK", "as": "object"}}
	assert_eq(Campaign.objective_for(gig), "eliminate")
	for won in [true, false]:
		assert_false(MissionBuilder.debrief_line(gig, won).contains("notebook"), MissionBuilder.debrief_line(gig, won))
	assert_eq(DebriefScreen.broke_text({"fled": 8, "hid": 0}), "8 FLED")
	assert_eq(DebriefScreen.broke_text({"fled": 3, "hid": 2}), "3 FLED · 2 HID")


func test_med_bay_treatment_shows_no_dv() -> void:
	var t := {"skill": "surgery", "dv": 15}
	assert_false(MedBayScreen.treatment_text(t).contains("DV"), MedBayScreen.treatment_text(t))


func test_kit_picker_opens_on_a_free_item() -> void:
	var c := Campaign.new_game(303)
	var a: Combatant = c.crew[0]
	var b: Combatant = c.crew[1]
	var kits: Array = Items.all().filter(func(k): return Items.is_item(String(k)) and Loadout.fits("k0", String(k)))
	assert_true(kits.size() >= 2, "two kinds of kit")
	if kits.size() < 2:
		return
	var first := String(kits[0])
	var second := String(kits[1])
	a.kit[0] = ""
	b.kit[0] = first   # the only `first` is on someone else
	c.stash[first] = 1
	c.stash[second] = 1
	assert_eq(Loadout.equip_block(c, a, "k0", first), "all assigned")
	assert_eq(StorageScreen.first_pick(c, a, "k0", [first, second]), second, "the first one free, not the all-assigned one")
