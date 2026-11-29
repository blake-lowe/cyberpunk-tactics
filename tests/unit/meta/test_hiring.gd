extends TestCase
## The Fixers Call (owner verdict 2026-11-29, hiring concept A): contacts, pitches by fixer trade and
## Rank, expiry with the board, fees, MEET THEM, the Lifepath (src/meta/lifepath.gd, generated
## data/rules/lifepath.json), the Enemy hook on gigs, the HIRE tab, and the v25 save migration.


## A recruit with a Lifepath Enemy of faction `fid` whose home turf is `turf`.
func _with_enemy(c: Combatant, fid: String, turf := "") -> void:
	c.lifepath = Lifepath.roll(Dice.new(3))
	c.lifepath["enemies"] = [{"who": "boss", "cause": "betrayal", "backing": "gang", "name": "Dax Moreno", "faction": fid, "turf": turf}]


# --- Pitches ----------------------------------------------------------------------------------

func test_a_new_crew_knows_its_safehouse_fixers_and_hears_from_them() -> void:
	var c := Campaign.new_game(31)
	assert_eq(c.contacts, Campaign.starting_contacts(Campaign.DEFAULT_SAFEHOUSE))
	assert_true("grease" in c.contacts, "the starting fixer is a contact")
	assert_between(c.pitches.size(), 1, 3, "1-3 contacts send word")
	assert_eq(c.pitches.size(), c.recruits.size(), "a recruit beside each pitch")
	var who := {}
	for p in c.pitches:
		assert_true(String(p.fixer_id) in c.contacts, "from a contact")
		assert_false(who.has(p.fixer_id), "one pitch per fixer")
		who[p.fixer_id] = true
		assert_eq(int(p.turnover), c.turnover)
	for r in c.recruits:
		assert_false(r.lifepath.is_empty(), "every recruit has a Lifepath")
		assert_true(r.role in ["solo", "netrunner", "medtech", "tech"], "only the four played Roles")
	for m in c.crew:
		assert_false(m.lifepath.is_empty(), "the starting crew has Lifepaths too")


func test_pitches_are_deterministic_by_seed() -> void:
	var a := Campaign.new_game(77)
	var b := Campaign.new_game(77)
	assert_eq(JSON.stringify(a.pitches), JSON.stringify(b.pitches), "the same pitches")
	assert_eq(a.recruits.map(func(r): return JSON.stringify(r.to_dict())), b.recruits.map(func(r): return JSON.stringify(r.to_dict())), "the same people")
	var fx := World.fixer("hornet")
	var p1 := Hiring.pitch(Dice.new(9), fx, [], 10, 1)
	var p2 := Hiring.pitch(Dice.new(9), fx, [], 10, 1)
	assert_eq(JSON.stringify(p1[1]), JSON.stringify(p2[1]))
	assert_eq(JSON.stringify(p1[0].to_dict()), JSON.stringify(p2[0].to_dict()))


func test_hiring_does_not_move_the_campaign_s_rolls() -> void:
	var a := Campaign.new_game(12)
	var b := Campaign.new_game(12)
	b.contacts.append("hornet")
	b.refresh_pitches()
	a.refresh_board()
	b.refresh_board()
	assert_eq(a.board.map(func(g): return g.title), b.board.map(func(g): return g.title), "pitches roll on dice of their own")


func test_a_pitch_fits_the_fixer_s_trade_and_rank() -> void:
	var tiers := {}
	for id in World.fixers():
		var fx := World.fixer(String(id))
		var got := Hiring.pitch(Dice.new(hash(String(id)) % 9973 + 1), fx, [], 10, 1)
		var r: Combatant = got[0]
		var p: Dictionary = got[1]
		var t := Hiring.tier(int(fx.rank))
		assert_true(r.role in Hiring.roles_for(fx), "%s pitches from their trade (%s)" % [id, r.role])
		assert_eq(String(p.method), String(t.method), "%s: the method their Rank buys" % id)
		assert_eq(r.role_rank, 4, "every method starts at Rank 4")
		assert_between(r.reputation, int(t.rep[0]), int(t.rep[1]))
		assert_eq(int(p.fee), Hiring.signing_fee(t, r.reputation))
		assert_eq(int(p.cut), int(Hiring.db().fees.per_rank) * int(fx.rank))
		assert_eq((p.known as Array).size(), mini(int(t.known), Lifepath.keys(r.lifepath).size()), "%s knows %d lines" % [id, int(t.known)])
		assert_false(TextCites.has_cite(String(p.pitch)) or TextCites.has_cite(String(p.short)), "no cites: %s" % p.pitch)
		assert_false(String(p.pitch).contains("{"), "every placeholder filled: %s" % p.pitch)
		tiers[String(p.method) + str(p.pool)] = true
	assert_eq(tiers.size(), 4, "all four tiers come up across the fixers")
	assert_eq(Hiring.roles_for(World.fixer("grease")), ["solo", "solo"], "Grease deals in gigs and combat: Solos")
	assert_true("netrunner" in Hiring.roles_for(World.fixer("old_yau")), "information: Netrunners")
	assert_eq(Hiring.roles_for({"deals_in": ["food"]}).size(), 4, "no matching trade: any of the four")
	assert_eq(String(Hiring.tier(2).method), "streetrat")
	assert_eq(String(Hiring.tier(5).method), "edgerunner")
	assert_eq(int(Hiring.tier(8).pool), 62)
	assert_eq(int(Hiring.tier(9).pool), 70)


func test_complete_package_spends_its_pool() -> void:
	for pool in [62, 70]:
		for s in range(1, 15):
			var r := Recruit.generate(Dice.new(s), "solo", "complete_package", "", [], -1, pool)
			var sum := 0
			for k in r.stats:
				assert_between(int(r.stats[k]), 2, 8, "each STAT 2-8")
				sum += int(r.stats[k])
			assert_eq(sum, pool, "the whole pool spent")
			assert_eq(r.weapons[0].quality, "excellent", "a Complete Package's primary is Excellent")
			assert_eq(r.skills.size(), 20)


func test_pitches_expire_when_the_board_turns_over_and_the_pool_refills() -> void:
	var c := Campaign.new_game(41)
	c.eb = 99999
	var first: Array = c.pitches.duplicate(true)
	var t0 := c.turnover
	while not c.pitches.is_empty() and c.crew.size() < Campaign.CREW_MAX:
		assert_true(c.sign(0))
	c.rest(1)
	assert_eq(c.turnover, t0 + 1, "a rest turns the board over")
	assert_false(c.pitches.is_empty() and c.recruits.is_empty() and c.contacts.is_empty(), "the pool refills")
	assert_between(c.pitches.size(), 1, 3)
	for p in c.pitches:
		assert_eq(int(p.turnover), c.turnover, "nothing from the last turnover is still open")
	assert_ne_json(first, c.pitches)


func assert_ne_json(a: Variant, b: Variant) -> void:
	assert_true(JSON.stringify(a) != JSON.stringify(b), "the word is new")


func test_a_gig_makes_its_fixer_a_contact() -> void:
	var c := Campaign.new_game(8)
	c.contacts.clear()
	var fid := String(c.board[0].get("fixer_id", ""))
	assert_true(fid != "")
	c.accept(0)
	assert_eq(c.contacts, [fid] as Array[String], "the fixer who gave the gig")
	c.add_contact(fid)
	assert_eq(c.contacts.size(), 1, "once")
	c.add_contact("nobody_at_all")
	assert_eq(c.contacts.size(), 1, "only real fixers")


# --- Fees -------------------------------------------------------------------------------------

func test_signing_pays_the_fee_and_the_cut_once() -> void:
	var c := Campaign.new_game(5)
	var p: Dictionary = c.pitches[0]
	var r: Combatant = c.recruits[0]
	var cost := int(p.fee) + int(p.cut)
	assert_eq(Hiring.cost(p), cost)
	c.eb = cost - 1
	assert_eq(c.sign_block(0), "Not enough eb")
	assert_false(c.sign(0), "can't sign short")
	c.eb = cost + 10
	assert_true(c.sign(0))
	assert_eq(c.eb, 10, "fee and cut paid together")
	assert_true(r in c.crew)
	assert_false(r in c.recruits, "the pitch is gone")
	assert_eq(c.pitches.size(), c.recruits.size())
	assert_false(Campaign.ECON.has("hire"), "the old flat fee is gone")


func test_the_crew_cap_still_holds() -> void:
	var c := Campaign.new_game(6)
	c.eb = 999999
	while c.crew.size() < Campaign.CREW_MAX:
		c.crew.append(Recruit.generate(Dice.new(c.crew.size() + 3), "tech"))
	assert_eq(c.sign_block(0), "The crew is full")
	assert_false(c.sign(0))
	assert_eq(c.crew.size(), Campaign.CREW_MAX)
	assert_eq(c.cheapest_pitch(), -1)


func test_passing_drops_the_pitch() -> void:
	var c := Campaign.new_game(5)
	var n := c.pitches.size()
	var eb := c.eb
	assert_true(c.pass_on(0))
	assert_eq(c.pitches.size(), n - 1)
	assert_eq(c.recruits.size(), n - 1)
	assert_eq(c.eb, eb, "passing costs nothing")


# --- MEET THEM --------------------------------------------------------------------------------

func test_meet_them_takes_an_hour_and_reads_them() -> void:
	var reads := 0
	var misses := 0
	for s in range(1, 60):
		var c := Campaign.new_game(s)
		var i := -1
		for k in c.pitches.size():
			if Lifepath.keys(c.recruits[k].lifepath).size() > (c.pitches[k].known as Array).size():
				i = k
		if i < 0:
			continue
		var before: Array = (c.pitches[i].known as Array).duplicate()
		var all := Lifepath.keys(c.recruits[i].lifepath)
		var t0 := c.day * Campaign.DAY_MINUTES + c.minutes
		var res := c.meet(i)
		assert_true(bool(res.ok))
		assert_eq(c.day * Campaign.DAY_MINUTES + c.minutes - t0, int(Hiring.db().meet.minutes), "an hour")
		var known: Array = c.pitches[i].known
		if bool(res.success):
			reads += 1
			assert_eq(known.size(), all.size(), "a good read shows every line")
		else:
			misses += 1
			assert_eq(known.size(), before.size() + int(Hiring.db().meet.fail_reveals), "a poor read shows one more")
		for k in before:
			assert_true(k in known, "nothing known is forgotten")
		assert_true(bool(c.pitches[i].met))
		assert_false(bool(c.meet(i).ok), "once per pitch")
	assert_true(reads > 0 and misses > 0, "both happen (%d read, %d missed)" % [reads, misses])


func test_the_best_reader_goes_to_the_meeting() -> void:
	var a := Fixtures.unarmored("Dull", {"EMP": 2})
	var b := Fixtures.unarmored("Sharp", {"EMP": 8})
	b.skills["human_perception"] = 6
	assert_eq(Hiring.reader([a, b]).display_name, "Sharp")
	b.dead = true
	assert_eq(Hiring.reader([a, b]).display_name, "Dull", "the dead don't go")


# --- Lifepath ---------------------------------------------------------------------------------

func test_the_lifepath_data_is_whole() -> void:
	var tables: Dictionary = Lifepath.db().tables
	for tid in ["origin", "personality", "values", "feelings", "family", "childhood", "crisis", "goal", "friends", "enemies", "enemy_cause", "enemy_backing", "loves"]:
		assert_true(tables.has(tid), "table %s" % tid)
		var t: Dictionary = tables[tid]
		assert_true(String(t.get("cite", "")).begins_with("CPR core"), "%s is cited" % tid)
		assert_false(TextCites.has_cite(String(t.label)), "%s's label has no cite" % tid)
		for r in t.rows:
			assert_true(String(r.text) != "" and not TextCites.has_cite(String(r.text)), "%s/%s" % [tid, r.id])
	for c in Names.cultures():
		assert_true(Lifepath.origin_for(c) != "", "the name culture %s has an origin" % c)
	for r in tables.enemy_backing.rows:
		assert_true(int(r.people) >= 1 and String(r.backed) in ["none", "gang", "corp"])


func test_lifepaths_roll_by_seed_from_their_tables() -> void:
	var counts := {"friends": 0, "enemies": 0, "loves": 0}
	for s in range(1, 200):
		var lp := Lifepath.roll(Dice.new(s), "japanese")
		assert_eq(lp, Lifepath.roll(Dice.new(s), "japanese"), "deterministic")
		assert_eq(String(lp.origin), "east_asian", "the origin follows the name")
		for tid in ["childhood", "family", "crisis"] + Lifepath.TRAITS:
			assert_false(Lifepath.row(tid, String(lp[tid])).is_empty(), "%s rolled a row" % tid)
		for k in counts:
			assert_between((lp[k] as Array).size(), 0, 3, "%s: 1d10-7" % k)
			counts[k] += (lp[k] as Array).size()
		for en in Lifepath.enemies(lp):
			assert_false(Lifepath.row("enemies", String(en.who)).is_empty())
			assert_true(String(en.turf) in World.districts(), "an Enemy has turf")
			assert_true(String(en.faction) == "" or World.has_faction(String(en.faction)))
			if String(Lifepath.row("enemy_backing", String(en.backing)).backed) == "gang":
				assert_eq(World.kind(String(en.faction)), "gang", "a gang behind them is a gang")
		var lines := Lifepath.lines(lp)
		assert_eq(lines.size(), 6 + lp.friends.size() + lp.enemies.size() + lp.loves.size())
		for l in lines:
			assert_true(String(l.text) != "" and not TextCites.has_cite(String(l.text)))
		assert_eq(JSON.parse_string(JSON.stringify(lp)), lp, "a Lifepath is all strings: it saves as it is")
	for k in counts:   # 1d10-7 has a mean of 0.6
		assert_between(counts[k] / 199.0, 0.4, 0.8, "%s per character" % k)


func test_a_lifepath_and_reputation_are_saved() -> void:
	var c := Campaign.new_game(21)
	c.crew[0].reputation = 4
	var back := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_eq(back.crew[0].lifepath, c.crew[0].lifepath)
	assert_eq(back.crew[0].reputation, 4)
	assert_eq(JSON.stringify(back.pitches), JSON.stringify(c.pitches), "the pitches survive a save")
	assert_eq(back.contacts, c.contacts)
	assert_eq(back.turnover, c.turnover)
	assert_eq(JSON.stringify(back.to_dict()), JSON.stringify(c.to_dict()))


# --- The Enemy hook ---------------------------------------------------------------------------

func test_an_enemy_turns_up_on_a_gig_against_their_faction() -> void:
	var hooked := 0
	var tries := 0
	for s in range(1, 80):
		var c := Campaign.new_game(s)
		var g: Dictionary = c.board[0]
		var fid := String(g.get("faction", ""))
		if fid == "" or g.get("twist") is Dictionary:
			continue
		for m in c.crew:   # only the Enemy this test gives
			m.lifepath["enemies"] = []
		_with_enemy(c.crew[0], fid)
		tries += 1
		c.accept(0)
		var t: Variant = c.active_gig.get("twist")
		if t is Dictionary and String(t.id) == "lifepath_complication":
			hooked += 1
			assert_eq(String(t.enemy.name), "Dax Moreno")
			assert_eq(String(t.enemy.of), c.crew[0].display_name)
			assert_eq(String(t.enemy.faction), fid)
			assert_eq(int(t.enemy.people), 4, "a whole gang: the Enemy and three more")
			assert_true(Twist.valid({"row": t.row, "id": t.id, "trigger": t.trigger}), "a twist the encounter plays")
	assert_true(tries > 20)
	assert_between(float(hooked) / tries, 0.1, 0.6, "now and then (3 in 10): %d of %d" % [hooked, tries])


func test_no_enemy_no_hook_and_never_over_another_twist() -> void:
	for s in range(1, 40):
		var c := Campaign.new_game(s)
		for m in c.crew:
			m.lifepath["enemies"] = []
		c.accept(0)
		var t: Variant = c.active_gig.get("twist")
		assert_false(t is Dictionary and String(t.id) == "lifepath_complication", "nobody's Enemy, no ghost")
	var c2 := Campaign.new_game(3)
	for m in c2.crew:
		m.lifepath["enemies"] = []
	_with_enemy(c2.crew[0], String(c2.board[0].get("faction", "")))
	c2.board[0]["twist"] = Twist.make(c2.dice, Twist.row("hired_muscle"), 41)
	c2.accept(0)
	assert_eq(String(c2.active_gig.twist.id), "hired_muscle", "the offer's own twist stays")
	assert_false(Twist.enabled_rows().any(func(r): return String(r.id) == "lifepath_complication"), "the board never rolls it")


func test_enemy_matches_faction_and_turf() -> void:
	var en := {"faction": "maelstrom", "turf": "heywood_docks"}
	assert_true(Lifepath.enemy_matches(en, ["maelstrom"], ""))
	assert_true(Lifepath.enemy_matches(en, ["arasaka"], "hot_zone"), "Maelstrom's territory")
	assert_false(Lifepath.enemy_matches(en, ["arasaka"], "the_glen"))
	var personal := {"faction": "", "turf": "kabuki"}
	assert_true(Lifepath.enemy_matches(personal, ["arasaka"], "kabuki"), "their own patch")
	assert_false(Lifepath.enemy_matches(personal, [""], "the_glen"), "no faction never matches an empty one")


func _enemy_enc(fid: String, gig_faction: String) -> Encounter:
	var dice := Dice.new(5)
	var t := Twist.make(Dice.new(1), Twist.row("lifepath_complication"), -1, "round99")
	t["enemy"] = {"name": "Dax Moreno", "of": "Vex", "faction": fid, "who": "boss", "people": 3}
	var crew: Array[Combatant] = [Recruit.generate(dice, "solo", "edgerunner", "Vex"), Recruit.generate(dice, "netrunner", "edgerunner", "Patch")]
	var m := SceneGen.generate(11, "lone_building", {"site": "corp_office", "security": 2})
	var e := Encounter.setup(m, dice, crew, "data", {"twist": t, "faction": gig_faction,
		"security_code": {"n": 11, "faction": "", "intensity": "medium", "hardened": false}})
	e.next_turn()
	return e


func test_the_enemy_arrives_with_their_people() -> void:
	var e := _enemy_enc("maelstrom", "arasaka")
	Twist.spring(e)
	var came: Array = e.units.filter(func(u): return u.get("twist", false))
	assert_eq(came.size(), 3, "the Enemy and the two they bring")
	assert_eq(String(came[0].c.display_name), "Dax Moreno", "the Enemy by name")
	assert_eq(String(came[0].c.faction), "maelstrom")
	var t := int(came[0].team)
	assert_true(e.hostile(t, Encounter.CREW) and e.hostile(t, Encounter.OPFOR), "a side of their own, against everyone")
	assert_true(String(e.twist.text).begins_with("Dax Moreno turns up, Vex's enemy"), String(e.twist.text))
	var own := _enemy_enc("arasaka", "arasaka")
	Twist.spring(own)
	var with_guards: Array = own.units.filter(func(u): return u.get("twist", false))
	assert_true(with_guards.all(func(u): return int(u.team) == Encounter.OPFOR), "their own faction's gig: they join the guards")


# --- The HIRE tab -----------------------------------------------------------------------------

func test_the_hire_tab_shows_the_inbox_and_the_dossier() -> void:
	Hud._fonts()
	var c := Campaign.new_game(77)
	c.set_meta("demo", true)
	c.contacts.append("hornet")
	c.refresh_pitches(3)
	var s := FixerScreen.new()
	s.camp = c
	s.tab = "hire"
	var body := VBoxContainer.new()
	s.build_body(body)
	var text := _texts(body)
	assert_true(text.contains("WORD FROM YOUR FIXERS · %d" % c.pitches.size()), "the inbox")
	assert_true(text.contains(String(c.pitches[0].short)), "the fixer's line")
	assert_true(text.contains("????????") or (c.pitches[0].known as Array).size() == Lifepath.keys(c.recruits[0].lifepath).size(), "hidden lines show as ????????")
	assert_true(text.contains("SIGN · %s eb" % UiKit.money(Hiring.cost(c.pitches[0]))), "the price on SIGN")
	assert_true(text.contains("MEET"), "MEET THEM")
	assert_false(TextCites.has_cite(text), "no cites on the HIRE tab")
	body.free()
	c.pitches.clear()
	c.recruits.clear()
	var empty := VBoxContainer.new()
	s.build_body(empty)
	assert_true(_texts(empty).contains("NOBODY ON OFFER"), "the empty state")
	empty.free()
	s.free()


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


# --- The save migration -----------------------------------------------------------------------

func test_a_v24_save_gets_pitches_contacts_and_lifepaths() -> void:
	var c := Campaign.new_game(19)
	var d: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	d["version"] = 24
	for k in ["pitches", "contacts", "turnover"]:
		d.erase(k)
	for m in d.crew:
		m.erase("lifepath")
	d["recruits"] = d.crew.duplicate(true)   # the old flat-fee pool
	for r in d.recruits:
		r["name"] = String(r.name) + " Old"
	var mig := SaveMigrations.migrate(JSON.parse_string(JSON.stringify(d)))
	assert_eq(int(mig.version), SaveMigrations.CURRENT)
	assert_eq(mig.recruits, [], "the old pool is dropped")
	assert_true(bool(mig.refill_pitches) and bool(mig.roll_lifepaths))
	for m in mig.crew:
		assert_eq(m.lifepath, {})
	var board_fixers: Array = []
	for g in d.board:
		if String(g.get("fixer_id", "")) != "" and not String(g.fixer_id) in board_fixers:
			board_fixers.append(String(g.fixer_id))
	assert_eq(mig.contacts, board_fixers, "the fixers on the board")
	var back := Campaign.from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_true(back != null, "a v24 save loads")
	for m in back.crew:
		assert_false(m.lifepath.is_empty(), "%s rolled a Lifepath" % m.display_name)
	assert_between(back.pitches.size(), 1, 3, "the fixers send word")
	assert_eq(back.pitches.size(), back.recruits.size())
	for r in back.recruits:
		assert_false(r.display_name.ends_with(" Old"), "no old flat-fee recruit")
	var again := Campaign.from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_eq(again.crew.map(func(m): return m.lifepath), back.crew.map(func(m): return m.lifepath), "rolled the same each load")
