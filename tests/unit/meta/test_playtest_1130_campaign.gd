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
