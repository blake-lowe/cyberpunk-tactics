extends TestCase
## The owner-approved fixes from the 2026-11-29 bot playtest, campaign side: a dead campaign ends
## (and its save says so), a job nobody on the crew can do says so on its card, the day a job
## starts, a quit-and-retaken gig costs no second drive, pay that follows the Security Code, the
## therapy buttons' odds, a treated Critical Injury off the Therapy card.


func _texts(n: Node) -> String:
	var out := ""
	for ch in n.find_children("*", "", true, false):
		if ch is Label:
			out += (ch as Label).text + "\n"
		elif ch is Button:
			out += (ch as Button).text + "\n"
		elif ch is RichTextLabel:
			out += (ch as RichTextLabel).get_parsed_text() + "\n"
	return out


func _wipe(c: Campaign) -> void:
	for m in c.crew:
		m.dead = true
	c.crew = c.alive_crew()


# --- 1. The dead campaign -----------------------------------------------------------------------

func test_a_wiped_crew_with_no_money_ends_the_campaign() -> void:
	var c := Campaign.new_game(202)
	assert_false(c.check_over(), "a crew: it runs")
	_wipe(c)
	c.eb = 100000
	assert_false(c.check_over(), "nobody left but the eb to sign someone: not over")
	c.eb = 0
	assert_true(c.check_over(), "nobody left and nothing to hire with: over")
	assert_eq(int(c.over.day), c.day)
	assert_true(c.log.any(func(l): return String(l).contains("The campaign is over")))
	var back := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_false(back.over.is_empty(), "the save keeps it")
	assert_eq(String(SaveSlots.meta_for(back).where), "over")
	assert_eq(String(SaveSlots.describe(SaveSlots.meta_for(back)).where), "Campaign over", "the slot listing says so")
	assert_true(GameOverScreen.summary(back).begins_with("Day %d." % c.day))


func test_least_cost_reads_the_contacts() -> void:
	var c := Campaign.new_game(3)
	var least := Hiring.least_cost(c.contacts)
	assert_true(least > 0, "a contact's cheapest pitch costs something")
	assert_eq(Hiring.least_cost([]), -1, "no contacts: nobody will call")
	_wipe(c)
	c.pitches.clear()
	c.recruits.clear()
	c.eb = least
	assert_false(c.check_over(), "exactly enough (the word was passed on): not over, the next turnover sends more")
	c.eb = least - 1
	assert_true(c.check_over())


func test_an_old_save_of_a_dead_campaign_loads_ended() -> void:
	var c := Campaign.new_game(9)
	_wipe(c)
	c.eb = 0
	var d := c.to_dict()
	d["version"] = 25
	d.erase("over")
	var back := Campaign.from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_false(back.over.is_empty(), "v25 → v26: checked on load, so it doesn't open on a dead safehouse")


# --- 1b. After a wipe, the chance to hire (owner request 2026-11-29) ------------------------------

## A wiped campaign whose contacts are `n` fixers drawn on `seed` (so their ranks, and the tiers
## they pitch from, vary), with `eb`, after the post-gig turnover.
func _wiped_after_turnover(seed: int, n: int, eb: int) -> Campaign:
	var c := Campaign.new_game(seed)
	var ids: Array = World.fixers().keys()
	ids.sort()
	var d := Dice.new(seed * 7 + 1)
	c.contacts.clear()
	for i in n:
		var id: String = ids[d.d(ids.size()) - 1]
		if not id in c.contacts:
			c.contacts.append(id)
	_wipe(c)
	c.eb = eb
	c.refresh_board()   # as resolve does after the gig
	return c


func test_a_wiped_crew_with_the_eb_always_has_word_it_can_afford() -> void:
	var checked := 0
	for seed in range(1, 41):
		for n in [1, 2, 4, 7]:
			var probe := _wiped_after_turnover(seed, n, 0)
			var least := Hiring.least_cost(probe.contacts)
			assert_true(least > 0)
			for eb in [0, least - 1, least, least + 1, least + 175, least * 3, 100000]:
				var c := _wiped_after_turnover(seed, n, eb)
				if eb >= least:
					var i := c.cheapest_pitch()
					assert_true(i >= 0, "seed %d, %d contacts, %d eb (least %d): a pitch the crew can sign" % [seed, n, eb, least])
					assert_false(c.check_over(), "seed %d, %d eb: not over" % [seed, eb])
					assert_true(c.wiped())
					var fixers := {}
					for p in c.pitches:
						assert_false(fixers.has(String(p.fixer_id)), "a contact pitches once a turnover")
						fixers[String(p.fixer_id)] = true
						assert_eq(int(p.turnover), c.turnover)
					assert_eq(c.pitches.size(), c.recruits.size())
					assert_true(c.sign(i), "and can sign it")
					assert_false(c.wiped())
				else:
					assert_true(c.check_over(), "seed %d, %d eb (least %d): nothing to hire with, over" % [seed, eb, least])
				checked += 1
	assert_true(checked > 1000)


func test_with_exactly_the_least_cost_a_wiped_crew_can_still_sign() -> void:
	for seed in range(1, 60):
		var c := _wiped_after_turnover(seed, 5, 0)
		var least := Hiring.least_cost(c.contacts)
		c = _wiped_after_turnover(seed, 5, least)   # exactly enough: only a lowest-Reputation pitch fits
		var i := c.cheapest_pitch()
		assert_true(i >= 0)
		assert_eq(Hiring.cost(c.pitches[i]), least, "seed %d" % seed)
		assert_eq(Hiring.least_cost([String(c.pitches[i].fixer_id)]), least, "from a contact whose word is the cheapest")


func test_the_guarantee_leaves_the_other_rolls_alone() -> void:
	for seed in [4, 17, 88]:
		var a := Campaign.new_game(seed)
		var b := Campaign.new_game(seed)
		_wipe(b)
		b.eb = a.eb
		a.refresh_board()
		b.refresh_board()
		assert_eq(JSON.stringify(a.board), JSON.stringify(b.board), "the board rolls the same")
		var c := Campaign.new_game(seed)
		c.eb = 100000
		var before := JSON.stringify(c.pitches)
		c.ensure_hire()
		assert_eq(JSON.stringify(c.pitches), before, "a crew with someone alive: the word is untouched")


func test_a_wiped_save_with_the_eb_loads_with_word_it_can_afford() -> void:
	var c := Campaign.new_game(12)
	_wipe(c)
	c.pitches.clear()
	c.recruits.clear()
	c.eb = Hiring.least_cost(c.contacts) + 10
	var back := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_true(back.over.is_empty())
	assert_true(back.cheapest_pitch() >= 0, "loaded: someone to sign")
	assert_true(back.wiped())


func test_after_a_wipe_the_debrief_goes_to_hire() -> void:
	Hud._fonts()
	var c := _wiped_after_turnover(21, 3, 5000)
	var rep := {"gig": {"title": "Test"}, "won": false, "members": []}
	assert_true(DebriefScreen.to_hire(c, rep))
	var d := DebriefScreen.new()
	d.camp = c
	d.report = rep
	var body := VBoxContainer.new()
	d.build_body(body)
	var t := _texts(body)
	assert_true(t.contains(FixerScreen.WIPED_LINE), "the debrief says the crew is gone")
	assert_true(t.contains("HIRE"), "and its button goes to HIRE")
	body.free()
	d.free()
	var s := FixerScreen.new()
	s.camp = c
	s.tab = "hire"
	body = VBoxContainer.new()
	s.build_body(body)
	assert_true(_texts(body).contains(FixerScreen.WIPED_LINE), "HIRE says it too")
	assert_eq(s.pitch_sel, c.cheapest_pitch(), "and opens on the word the crew can afford")
	body.free()
	s.free()
	assert_true(FixerScreen.unfit_note(c).contains("HIRE"), "JOBS points there")
	var alive := Campaign.new_game(21)
	assert_false(DebriefScreen.to_hire(alive, rep), "a crew still standing: CONTINUE")
	var broke := _wiped_after_turnover(21, 3, 0)
	broke.check_over()
	assert_false(DebriefScreen.to_hire(broke, rep), "a game over: its own screen")


# --- 2. A job nobody on the crew can do --------------------------------------------------------

func test_a_data_job_with_no_netrunner_says_so() -> void:
	Hud._fonts()
	var c := Campaign.new_game(31)
	c.set_meta("demo", true)
	var g: Dictionary = c.board[0].duplicate(true)
	g["kind"] = "data_theft"
	c.board[0] = g
	assert_eq(c.missing_role(g), "", "the starting crew has its Netrunner")
	for m in c.crew:
		if m.role == "netrunner":
			m.dead = true
	c.crew = c.alive_crew()
	assert_eq(c.missing_role(g), "Netrunner")
	var plant := g.duplicate()
	plant["kind"] = "plant"
	assert_eq(c.missing_role(plant), "", "a plant can be done by hand")
	var s := FixerScreen.new()
	s.camp = c
	s.tab = "jobs"
	var body := VBoxContainer.new()
	s.build_body(body)
	assert_true(_texts(body).contains("NEEDS A NETRUNNER"), "the card warns")
	body.free()
	s.free()
	assert_false(c.accept(0).is_empty(), "and it can still be taken")
	assert_true(c.log.any(func(l): return String(l).contains("Nobody on the crew is a Netrunner")))


# --- 5. The day a job starts; a retake costs no second drive ---------------------------------

func test_the_card_says_tomorrow_when_the_drive_misses_the_hour() -> void:
	var c := Campaign.new_game(101)
	var g: Dictionary = c.board[0]
	c.minutes = 0
	var drive := maxi(0, c.travel_minutes(g))
	g["hour"] = 0   # midnight: the drive gets there after it, so the next one
	g.erase("rescheduled")
	if drive > 0:
		assert_eq(c.start_in_days(g), 1)
		assert_true(c.when_label(g).begins_with("TOMORROW 00:00"), c.when_label(g))
	g["hour"] = 23
	assert_eq(c.start_in_days(g), 0, "later today")
	assert_false(c.when_label(g).contains("TOMORROW"))
	c.minutes = 23 * 60 + 30
	g["hour"] = 2
	assert_eq(c.start_in_days(g), 1, "after midnight is tomorrow")


func test_quitting_and_retaking_an_offer_costs_no_second_drive() -> void:
	var c := Campaign.new_game(101)
	c.minutes = 0
	var id := String(c.board[0].get("id", ""))
	c.accept(0)
	var at := [c.day, c.minutes]
	assert_true(c.still_there(c.board[0]))
	c.active_gig = {}   # quit mid-gig: nothing settled (the save is from after the accept)
	var back := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_eq(String(back.board[0].get("id", "")), id)
	back.accept(0)
	assert_eq([back.day, back.minutes], at, "no second drive, no second wait")
	assert_true(back.log.any(func(l): return String(l).begins_with("The crew is still at")))
	assert_eq(back.start_in_days(back.board[0]), 0)
	back.active_gig = {}
	back.rest(1)
	assert_false(back.still_there(back.board[0]), "a day gone: they went home")


# --- 7. Pay follows the Security Code ------------------------------------------------------------

func test_pay_follows_the_security_code() -> void:
	for inten in SecurityCode.INTENSITIES:
		var last := 0
		for n in range(1, 12):
			var p := Campaign.rate({"security_code": {"n": n, "intensity": inten, "faction": "ncpd"}})
			assert_true(p >= last, "%s: Security %d pays no less than %d" % [inten, n, n - 1])
			last = p
	for n in range(1, 12):
		var lo := Campaign.rate({"security_code": {"n": n, "intensity": "light"}})
		var mid := Campaign.rate({"security_code": {"n": n, "intensity": "medium"}})
		var hi := Campaign.rate({"security_code": {"n": n, "intensity": "heavy"}})
		assert_true(lo < mid and mid < hi, "Security %d: heavier pays more" % n)
	assert_eq(Campaign.rate({"security_code": {"n": 5, "intensity": "light"}}), 1000, "the pivot: the old Easy rate")
	assert_eq(Campaign.rate({"security_code": {"n": 9, "intensity": "light"}}), 2000, "four points up: double")
	assert_eq(Campaign.rate({"security_code": {"n": 5, "intensity": "light"}}, 2.0), 2000, "a personal job doubles it")


func test_board_pay_stays_near_the_old_rates() -> void:
	var by := {1: [], 2: [], 3: []}
	for s in range(1, 25):
		var c := Campaign.new_game(s * 7)
		for g in c.board:
			if not g.get("unique", false) and not g.get("famous", false) and String(g.get("tower", "")) == "":
				(by[clampi(int(g.security), 1, 3)] as Array).append(int((g.payment as Dictionary).get("base", g.pay)) if g.get("payment") is Dictionary else int(g.pay))
	var old: Dictionary = RulesDB.gen("gigs.json").pay
	for lv in by:
		var xs: Array = by[lv]
		if xs.size() < 5:
			continue
		var mean := 0.0
		for x in xs:
			mean += float(x)
		mean /= xs.size()
		assert_between(mean, float(old[str(lv)]) * 0.75, float(old[str(lv)]) * 1.35, "level %d's average stays near its old rate" % lv)


# --- Minor: therapy odds, a treated injury off the card --------------------------------------

func test_therapy_buttons_show_the_odds() -> void:
	var c := Campaign.new_game(41)
	var doc := Recruit.generate(c.dice, "medtech", "edgerunner", "Grey Blade", c.names_taken(), 3)
	c.crew.append(doc)
	var pt: Combatant = c.crew[0]
	var ch := c.therapy_chance(pt, "standard_humanity_therapy")
	assert_between(ch, 0.0, 1.0)
	assert_eq(MedBayScreen.odds_text(ch), " · %d%%" % roundi(ch * 100.0))
	assert_eq(MedBayScreen.odds_text(-1.0), "", "nobody to give it: no odds")
	assert_eq(c.therapy_chance(doc, "standard_humanity_therapy"), -1.0, "a Medtech can't treat themselves")


func test_a_treated_injury_is_off_the_therapy_card() -> void:
	var c := Campaign.new_game(41)
	c.set_meta("demo", true)
	var pt: Combatant = c.crew[0]
	c.debrief.assign([{"name": pt.display_name, "injuries": ["Spinal Injury"]}])
	pt.injuries.append({"name": "Spinal Injury", "fx": {}})
	var s := MedBayScreen.new()
	s.camp = c
	assert_true(s._health_marks(pt).has("Spinal Injury"), "untreated: marked")
	pt.injuries.clear()   # treated at the Med Bay
	assert_false(s._health_marks(pt).has("Spinal Injury"), "treated: gone from the card")
	s.free()
