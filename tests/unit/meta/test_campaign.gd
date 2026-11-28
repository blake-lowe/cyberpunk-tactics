extends TestCase
## M6: the gig loop's campaign state.


func _finish(c: Campaign, won: bool) -> Encounter:
	var gig: Dictionary = c.accept(0)
	var m := SceneGen.generate(int(gig.seed), String(gig.scene), Campaign.scene_opts(gig))
	var e := Encounter.setup(m, c.dice, c.alive_crew())
	e.state = "won" if won else "lost"
	return e


func test_new_game_has_a_crew_cash_and_a_board() -> void:
	var c := Campaign.new_game(5)
	assert_eq(c.crew.size(), 2)
	assert_eq(c.eb, 1000)
	assert_between(float(c.board.size()), 3.0, 4.0)
	for g in c.board:
		assert_true(SceneGen.scene_types().has(g.scene), "board scenes exist: %s" % g.scene)
		assert_true(int(g.pay) > 0 and String(g.title) != "" and not String(g.title).contains("{"))


func test_a_won_gig_pays_and_awards_ip() -> void:
	var c := Campaign.new_game(6)
	var pay: int = int(c.board[0].pay)
	var e := _finish(c, true)
	var at := c.day * Campaign.DAY_MINUTES + c.minutes   # the clock when the crew got there
	var gig := c.active_gig.duplicate()
	var r := c.resolve(e)
	assert_true(r.won)
	assert_eq(c.eb, 1000 + pay)
	assert_eq(c.crew[0].ip, int(Campaign.IP_GROUP.together), "everyone came back: the Group column's 30 (p410)")
	assert_true(c.crew.all(func(m): return m.reputation >= 1), "a won gig is a deed everyone there is known for (p193)")
	assert_eq(c.day * Campaign.DAY_MINUTES + c.minutes - at, Campaign.after_gig_minutes(gig, e.init.round_num),
		"the clock moves on by the job, the drive home and a night's sleep")
	assert_true(c.active_gig.is_empty())


func test_the_dead_stay_dead_and_the_dying_are_stabilized() -> void:
	var c := Campaign.new_game(7)
	var a: Combatant = c.crew[0]
	var b: Combatant = c.crew[1]
	var e := _finish(c, false)
	a.dead = true
	b.hp = -3   # Mortally Wounded at the end
	var r := c.resolve(e)
	assert_eq(c.crew.size(), 1, "permadeath")
	assert_eq(c.fallen.size(), 1)
	assert_true(r.dead.has(a.display_name))
	assert_eq(b.hp, 1, "carried out and stabilized")
	assert_false(b.unconscious)
	assert_eq(c.eb, 1000, "a failed gig pays nothing and costs nothing (no rescue fee: not in the book)")
	assert_eq(b.ip, int(Campaign.IP_GROUP.failed), "tried valiantly: 10 IP (p410)")
	assert_eq(b.reputation, 0, "no deed in a failure")


## Soak finds: after a settled gig (a debrief, the wall, the market) a reloaded campaign's to_dict is
## the saved one's to the digit. The 64-bit dice state lost its low bits as a JSON number (so a
## reload rolled differently from the campaign saved), and offers, the wall, the debrief, the
## market and the crew's Awareness came back as floats.
func test_a_save_reloads_to_the_same_campaign_exactly() -> void:
	var c := Campaign.new_game(31)
	var e := _finish(c, false)
	c.crew[1].dead = true
	c.resolve(e)
	assert_false(c.debrief.is_empty() or c.fallen.is_empty() or c.market.is_empty() or c.board.is_empty())
	var path := "user://test_campaign_exact.json"
	assert_true(c.save(path))
	var d := Campaign.load_from(path)
	DirAccess.remove_absolute(path)
	assert_eq(JSON.stringify(d.to_dict(), "", true), JSON.stringify(c.to_dict(), "", true), "to_dict after a reload")
	assert_eq(d.dice.rng.state, c.dice.rng.state, "the dice state, every bit")
	assert_eq(d.dice.d(1000000), c.dice.d(1000000), "and the next roll")


func test_an_older_saves_numeric_dice_state_still_loads() -> void:
	var d := Campaign.new_game(4).to_dict()
	d["rng_state"] = 123456789   # a save from before the state was a string
	var back := Campaign.from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_eq(back.dice.rng.state, 123456789)
	assert_eq(back.to_dict().rng_state, "123456789", "saved as a string from now on")


## Soak find: a flashbang's or teargas's injuries last "for the next minute" (p.346-347) and count
## down on the victim's own turns, so one taken late in a fight came home and stayed for good.
func test_a_minutes_injuries_are_gone_after_the_gig() -> void:
	var c := Campaign.new_game(32)
	var e := _finish(c, true)
	var a: Combatant = c.crew[0]
	var brief := a.add_injury({"id": "damaged_eye", "name": "Damaged Eye", "fx": {}}, "head", false)
	brief["expires_in"] = 12
	a.add_injury({"id": "broken_ribs", "name": "Broken Ribs", "fx": {}}, "body", false)
	var r := c.resolve(e)
	assert_eq(a.injuries.map(func(i): return String(i.id)), ["broken_ribs"], "the minute's injury is gone, the real one stays")
	var mine: Dictionary = (r.members as Array).filter(func(m): return m.name == a.display_name)[0]
	assert_eq(mine.injuries, ["Broken Ribs"], "the debrief lists only what lasts")


func test_rest_heals_body_per_day() -> void:
	var c := Campaign.new_game(8)
	var a: Combatant = c.crew[0]
	a.hp = 5
	c.rest(2)
	assert_eq(a.hp, mini(a.max_hp(), 5 + a.raw_stat("BODY") * 2), "BODY HP per day of rest (p223)")


func test_item_repair_dv_and_time_by_price_category() -> void:
	assert_eq(ArmorPiece.repair_hours(20), 1, "Everyday: 1 hour (p140)")
	assert_eq(ArmorPiece.repair_hours(50), 6, "Costly: 6 hours")
	assert_eq(ArmorPiece.repair_hours(100), 24, "Premium: 1 day")
	assert_eq(ArmorPiece.repair_hours(500), 24 * 7, "Expensive: 1 week")
	assert_eq(ArmorPiece.maker_dv(50), 13)


func test_a_skilled_hand_repairs_ablated_armor_in_downtime() -> void:
	var c := Campaign.new_game(8)
	var a: Combatant = c.crew[0]
	var t: Combatant = c.crew[1]
	t.stats["TECH"] = 8
	t.skills["basic_tech"] = 10   # 18 + 1d10 beats Kevlar's DV13 unless it fumbles
	assert_eq(c.best_repairer(), t)
	a.armor["body"] = ArmorPiece.from_id("kevlar")   # Costly: DV13, 6 hours (p140)
	a.armor.body.sp = 2
	var done := c.repair_armor_work(2)
	assert_true(done.is_empty() and a.armor.body.sp == 2, "not done after 2 of 6 hours")
	assert_eq(a.armor.body.repair_work, 2, "the work carries over")
	var d := Combatant.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	assert_eq(d.armor.body.repair_work, 2, "and survives a save")
	for k in 3:   # a day is four tries' worth; a fumble just starts it over
		if a.armor.body.sp == a.armor.body.max_sp:
			break
		c.rest(1)
	assert_eq(a.armor.body.sp, a.armor.body.max_sp, "repaired")
	assert_eq(a.armor.body.repair_work, 0)


func test_an_unskilled_crew_cant_fix_expensive_armor() -> void:
	var c := Campaign.new_game(8)
	for m in c.crew:
		m.stats["TECH"] = 2
		m.skills["basic_tech"] = 0
	var a: Combatant = c.crew[0]
	a.armor["body"] = ArmorPiece.from_id("metalgear")   # Luxury: DV29, a month; TECH 2 + 1d10 can't beat it
	a.armor.body.sp = 3
	assert_true(c.repair_armor_work(24 * 30).is_empty())
	assert_eq(a.armor.body.sp, 3, "both tries fail at the halfway mark")
	assert_eq(a.armor.body.repair_work, 0, "and each failure starts the repair from scratch (p140)")


func test_save_and_load_round_trip() -> void:
	var c := Campaign.new_game(9)
	c.crew[0].hp = 7
	c.crew[0].add_injury({"id": "broken_ribs", "name": "Broken Ribs", "fx": {"move_bleed": true}}, "body")
	c.crew[0].weapons[0].ammo = 3
	c.crew[0].ip = 55
	var path := "user://test_campaign.json"
	assert_true(c.save(path))
	var d := Campaign.load_from(path)
	assert_eq(d.eb, c.eb)
	assert_eq(d.crew[0].display_name, c.crew[0].display_name)
	assert_eq(d.crew[0].hp, c.crew[0].hp, "HP (after the injury's bonus damage)")
	assert_eq(d.crew[0].injuries.size(), 1)
	assert_eq(d.crew[0].weapons[0].ammo, 3)
	assert_eq(d.crew[0].ip, 55)
	assert_eq(d.crew[0].sp("body"), c.crew[0].sp("body"))
	assert_eq(d.board.size(), c.board.size())


func test_ip_raises_skills_at_book_cost() -> void:
	var a := Fixtures.shooter("A")
	a.ip = 200
	var lvl: int = int(a.skills.handgun)
	assert_eq(a.skill_raise_cost("handgun"), (lvl + 1) * 20, "20 x the new level (p411)")
	assert_true(a.raise_skill("handgun"))
	assert_eq(int(a.skills.handgun), lvl + 1)
	a.skills["autofire"] = 1
	assert_eq(a.skill_raise_cost("autofire"), 80, "(x2) skills cost 40 x the new level")


## A Night Market with these keys on sale for the rest of the test.
func _market_with(c: Campaign, keys: Array) -> void:
	c.market = NightMarket.stocked(keys, c.day)


func test_ripperdoc_foundations_humanity_and_therapy() -> void:
	var c := Campaign.new_game(5)
	c.eb = 10000
	_market_with(c, ["cyberware/neural_link", "cyberware/kerenzikov", "cyberware/cyberarm", "cyberware/wolvers"])
	var solo: Combatant = c.crew[0]
	solo.implants.clear()   # a clean slate (Role starting cyberware varies)
	solo.weapons = solo.weapons.filter(func(w): return not w.is_melee())
	assert_eq(c.install_block(solo, "neural_link"), "Not in storage", "chrome is installed from storage")
	assert_false(c.buy("cyberware/pain_editor"), "not at this market (p338)")
	for id in ["neural_link", "kerenzikov", "cyberarm", "wolvers"]:
		assert_true(c.buy("cyberware/" + id), "bought like any other gear")
	assert_eq(c.eb, 10000 - 500 - 500 - 500 - 500, "list price into storage")
	assert_eq(c.stored("cyberware/kerenzikov"), 1)
	assert_eq(c.install_block(solo, "kerenzikov"), "Needs a Neural Link", "speedware needs the foundation (p111)")
	var hum0 := solo.humanity
	var eb0 := c.eb
	assert_true(c.install(solo, "neural_link") > 0)
	assert_true(solo.humanity < hum0, "Humanity Loss rolled (p110)")
	assert_eq(c.eb, eb0, "installing a Night Market piece costs nothing more (p338)")
	assert_eq(c.stored("cyberware/neural_link"), 0, "out of storage, into them")
	assert_true(c.install(solo, "kerenzikov") > 0)
	assert_eq(Cyber.block_any(solo.implants, "kerenzikov"), "Only one speedware", "a second wouldn't go in (p.359)")
	c.install(solo, "cyberarm")
	c.install(solo, "wolvers")
	assert_eq(solo.weapons.filter(func(w): return w.is_melee()).map(func(w): return w.id()), ["heavy_melee"])


func test_cyberware_bought_into_storage_installs_on_anyone_once() -> void:
	var c := Campaign.new_game(5)
	c.eb = 10000
	_market_with(c, ["cyberware/cybereye", "cyberware/targeting_scope"])
	var a: Combatant = c.crew[0]
	var b: Combatant = c.crew[1]
	a.implants.clear()
	b.implants.clear()
	assert_true(c.buy("cyberware/cybereye"))
	assert_true(c.buy("cyberware/cybereye"), "owning one doesn't stop a second")
	assert_eq(c.cyberware_options(), ["cyberware/cybereye"])
	assert_true(c.install(b, "cybereye") >= 0, "whoever needs it gets it")
	assert_true(c.install(a, "cybereye") >= 0)
	assert_eq(c.install(a, "cybereye"), -1, "nothing left in storage, and a second wouldn't stack (p111)")
	assert_true(c.cyberware_options().is_empty())
	assert_true(c.market_stock().any(func(x): return x.key == "cyberware/targeting_scope" and x.kind == "cyberware"))


func test_removing_cyberware_destroys_it_and_keeps_the_humanity_lost() -> void:
	var c := Campaign.new_game(5)
	c.eb = 10000
	_market_with(c, ["cyberware/cyberarm", "cyberware/wolvers", "cyberware/big_knucks", "cyberware/subdermal_armor", "cyberware/grafted_muscle_and_bone_lace"])
	var solo: Combatant = c.crew[0]
	solo.implants.clear()
	solo.subdermal.clear()
	solo.weapons = solo.weapons.filter(func(w): return not w.is_melee())
	for id in ["cyberarm", "wolvers", "big_knucks", "subdermal_armor", "grafted_muscle_and_bone_lace"]:
		c.buy("cyberware/" + id)
		c.install(solo, id)
	assert_eq(c.remove_block(solo, "cyberarm"), "Wolvers needs it", "options come out before their foundation (p111)")
	assert_false(c.remove(solo, "cyberarm"))
	var hum := solo.humanity
	var cap := solo.max_humanity
	assert_true(c.remove(solo, "wolvers"))
	assert_false(solo.has_cyberware("wolvers"))
	assert_eq(c.stored("cyberware/wolvers"), 0, "destroyed, not stored: never moved to someone else")
	assert_eq(solo.humanity, hum, "Humanity lost to it isn't given back (p229-230: only therapy does)")
	assert_eq(solo.max_humanity, cap + 2, "the cap it took comes back (p230)")
	var melee := solo.weapons.filter(func(w): return w.is_melee())
	assert_eq(melee.map(func(w): return w.id()), ["medium_melee"], "the Big Knucks take over")
	assert_true(melee[0].builtin)
	assert_true(c.remove(solo, "big_knucks"))
	assert_true(solo.weapons.filter(func(w): return w.builtin).is_empty())
	assert_true(c.remove(solo, "cyberarm"), "free once the options are out")
	assert_eq(solo.sp("body"), maxi(11, solo.armor.body.sp if solo.armor.body else 0))
	assert_true(c.remove(solo, "subdermal_armor"))
	assert_true(solo.subdermal.is_empty(), "the armour under the skin goes with it")
	solo.hp = solo.max_hp()
	var hp0 := solo.max_hp()
	assert_true(c.remove(solo, "grafted_muscle_and_bone_lace"))
	assert_true(solo.max_hp() < hp0 and solo.hp == solo.max_hp(), "BODY drops, and HP over the new maximum with it")
	assert_false(c.remove(solo, "grafted_muscle_and_bone_lace"), "not installed any more")
	var back := Combatant.from_dict(JSON.parse_string(JSON.stringify(solo.to_dict())))
	assert_true(back.implants.is_empty())


func test_cyber_claws_stay_put_beside_the_knife_and_each_piece_is_a_weapon() -> void:
	var c := Campaign.new_game(5)
	c.eb = 10000
	_market_with(c, ["cyberware/cyberarm", "cyberware/wolvers", "cyberware/big_knucks"])
	var solo: Combatant = c.crew[0]
	solo.implants.clear()
	solo.weapons = solo.weapons.filter(func(w): return not w.is_melee())
	solo.weapons.append(Weapon.from_id("light_melee", "poor"))
	for id in ["cyberarm", "wolvers", "big_knucks"]:
		c.buy("cyberware/" + id)
	c.install(solo, "cyberarm")
	c.install(solo, "wolvers")
	assert_eq(c.stored("weapon/light_melee@poor"), 0, "the knife stays carried: claws don't replace it")
	assert_true(solo.weapons.any(func(w): return w.id() == "light_melee" and not w.builtin))
	var claws := solo.weapons.find(solo.weapons.filter(func(w): return w.builtin)[0])
	assert_false(c.unequip_weapon(solo, claws), "built-in claws can't be put away")
	c.install(solo, "big_knucks")
	var chrome := solo.weapons.filter(func(w): return w.builtin)
	assert_eq(chrome.map(func(w): return w.display_name()), ["Wolvers", "Big Knucks"], "every piece is its own weapon, by its name")
	var d := Combatant.from_dict(JSON.parse_string(JSON.stringify(solo.to_dict())))
	assert_eq(d.weapons.map(func(w): return w.display_name()), solo.weapons.map(func(w): return w.display_name()), "saved and loaded in place")


func test_reputation_is_the_best_deed_of_those_who_were_there() -> void:
	var c := Campaign.new_game(6)
	var home: Combatant = c.crew[1]
	c.board[0]["security"] = 2
	var gig: Dictionary = c.accept(0)
	var m := SceneGen.generate(int(gig.seed), String(gig.scene), Campaign.scene_opts(gig))
	var went: Array[Combatant] = [c.crew[0]]
	var e := Encounter.setup(m, c.dice, went)
	e.state = "won"
	e.alarm = 2
	var r := c.resolve(e)
	assert_eq(c.crew[0].reputation, 4, "a loud security-2 job: stories all over the local area (p193)")
	assert_eq(home.reputation, 0, "only those who were there")
	assert_eq(r.reputation, {c.crew[0].display_name: 4})
	assert_eq(c.best_reputation(), 4)
	c.crew[0].reputation = 6
	c.board[0]["security"] = 1
	gig = c.accept(0)
	e = Encounter.setup(m, c.dice, went)
	e.state = "won"
	c.resolve(e)
	assert_eq(c.crew[0].reputation, 6, "a lesser deed doesn't replace a greater one")
	var d := Campaign.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_eq(d.crew[0].reputation, 6, "saved per character")


func test_downtime_episodes_for_low_humanity() -> void:
	var c := Campaign.new_game(6)
	var solo: Combatant = c.crew[0]
	solo.humanity = -1   # past the edge: an episode every time
	var other: Combatant = c.crew[1]
	var hp0 := other.hp
	var e := _finish(c, true)
	var r := c.resolve(e)
	assert_true(solo.display_name in r.episodes)
	assert_true(other.hp < hp0 or hp0 == 1, "a crewmate got hurt")
	assert_true(other.hp >= 1)


func test_a_known_crew_gets_personal_jobs() -> void:
	var c := Campaign.new_game(8)
	c.crew[0].reputation = 5
	var seen := false
	for k in 12:
		c.refresh_board()
		if c.board.any(func(b): return b.get("unique", false)):
			seen = true
			var u: Dictionary = c.board.filter(func(b): return b.get("unique", false))[0]
			assert_eq(int(u.security), 3)
			break
	assert_true(seen, "a personal job shows up")


func test_no_invented_twists_or_setups_on_the_board() -> void:
	var c := Campaign.new_game(6)
	for k in 5:
		c.refresh_board()
		for g in c.board:
			assert_false(g.has("setup"), "the book's complications replaced our fixer setups (M9)")
			assert_true(Twist.valid(g.get("twist")), "a twist is the book's (Plot Twists, SPM p.75-76) or none")
			if g.get("twist") is Dictionary:
				assert_false(String(g.blurb).contains(String(g.twist.label)) or String(g.title).contains(String(g.twist.label)), "hidden from the board")
	assert_false(RulesDB.gen("gigs.json").has("twists"))
	assert_true(Campaign.encounter_opts(c.board[0]).get("complications", false), "complications are rolled in the gig, not shown on the board")


func test_downtime_is_only_what_the_book_has() -> void:
	assert_eq(Campaign.DOWNTIME.keys(), ["recover"], "natural healing (p223); no Train/Hustle rule in the book")
	var c := Campaign.new_game(9)
	assert_true(c.crew.all(func(m): return m.reputation == 0), "most characters start at Reputation 0 (p193)")
	assert_false(c.to_dict().has("heat") or c.to_dict().has("rep"), "no campaign heat or crew-wide rep")


## Owner: Playland by the Sea is descoped. Its district and 52 canon locations stay in the world data
## (book facts, shown on the city map), but no gig is offered there by any route an offer takes.
func test_no_gig_is_offered_in_playland() -> void:
	var all := World.locations()
	var park: Array = all.keys().filter(func(id): return String(all[id].get("district", "")) == "playland")
	assert_eq(park.size(), 52, "the park's canon locations are kept")
	assert_false(World.district("playland").is_empty(), "and the district itself")
	assert_true(park.any(func(id): return not (all[id].get("gigs", []) as Array).is_empty()), "some carry the book's job hooks")
	var c := Campaign.new_game(5)
	var g := RulesDB.gen("gigs.json")
	var kinds := {}
	for t in g.templates:
		kinds[String(t.kind)] = true
	for kind in kinds:   # every place a city offer could pick, at any level, until none is left
		var used := {}
		while true:
			var lid := c._pick_location(String(kind), 3, 10, used)
			if lid == "":
				break
			assert_false(lid in park, "%s offered at %s" % [kind, lid])
			used[lid] = true
	c.crew[0].reputation = 9
	for k in 60:   # a personal job (the target's own places first) never goes to the park either
		c.board.clear()
		c._unique_offer(g, {})
		for b in c.board:
			assert_false(String(b.get("location", "")) in park, "unique offer at %s" % b.get("location", ""))
	c.crew[0].reputation = 9
	for d in 20:
		c.refresh_board()
		for b in c.board:
			assert_false(String(b.get("district", "")) == "playland", "board gig %s in Playland" % b.get("title", ""))
			assert_false(String(b.get("location", "")) in park, "board gig %s at a Playland location" % b.get("title", ""))


func test_no_data_theft_where_the_site_has_no_net() -> void:
	var netless := []
	for id in World.locations():
		var site := String(World.location(String(id)).get("site", ""))
		if site != "" and not bool((RulesDB.gen("sites.json").get(site, {}) as Dictionary).get("networked", true)):
			netless.append(String(id))
	assert_false(netless.is_empty(), "the city has shacks or squats")
	for id in netless:
		assert_false(Campaign.place_fits(id, "data_theft"), "%s has no NET: no data job" % id)
		assert_true(Campaign.place_fits(id, "gang_hit"), "%s still takes other jobs" % id)
	var c := Campaign.new_game(5)
	var used := {}
	while true:   # every place a data job could go, until none is left
		var lid := c._pick_location("data_theft", 3, 10, used)
		if lid == "":
			break
		assert_false(lid in netless, "data theft offered at %s" % lid)
		used[lid] = true
