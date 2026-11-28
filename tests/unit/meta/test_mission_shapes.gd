extends TestCase
## Mission shapes (owner, Wave 2; gigs.json shapes, HOUSE-RULE): stealth-only offers blown by the
## alarm, offers the crew may take on the clock (a window and its bonus, never a loss), more escorts
## and escorts across the streets, and the save's new offer fields.


func _offer(seed := 1, kind := "data_theft", scene := "lone_building", pay := 2000) -> Dictionary:
	return {"kind": kind, "seed": seed, "scene": scene, "pay": pay, "security": 2}


func _crew(dice: Dice) -> Array[Combatant]:
	var crew: Array[Combatant] = [Recruit.generate(dice, "solo", "edgerunner", "Vex"), Recruit.generate(dice, "netrunner", "edgerunner", "Patch")]
	return crew


static var _map: TacMap


func _enc(opts: Dictionary, kind := "data") -> Encounter:
	if _map == null:
		_map = SceneGen.generate(11, "lone_building", {"site": "corp_office", "security": 2})
	var dice := Dice.new(5)
	var o := {"security_code": {"n": 11, "faction": "", "intensity": "medium", "hardened": false}}
	o.merge(opts, true)
	var e := Encounter.setup(_map, dice, _crew(dice), kind, o)
	e.next_turn()
	return e


# --- The offer --------------------------------------------------------------------------------

func test_a_shape_is_the_offers_own_and_never_both() -> void:
	var so := 0
	var dl := 0
	for sd in range(1, 400):
		var g := _offer(sd)
		Campaign.shape(g)
		var again := _offer(sd)
		Campaign.shape(again)
		assert_eq(g, again, "decided by the offer's seed alone")
		assert_false(bool(g.get("stealth_only", false)) and g.get("deadline") is Dictionary, "never both: the window would blow it")
		if bool(g.get("stealth_only", false)):
			so += 1
			assert_eq(int(g.pay), 3000, "stealth only pays half again")
		if g.get("deadline") is Dictionary:
			dl += 1
			assert_between(int(g.deadline.rounds), 6, 9, "a clear window the dice row can show")
			assert_eq(int(g.deadline.bonus), 800, "the bonus: 40% of the pay")
			assert_eq(int(g.pay), 2000, "the pay itself unchanged")
	assert_between(so / 399.0, 0.12, 0.28, "about one in five (%d)" % so)
	assert_between(dl / 399.0, 0.15, 0.35, "about three in ten of the rest (%d)" % dl)


func test_no_shape_where_it_doesnt_fit() -> void:
	for sd in range(1, 200):
		var g := _offer(sd, "gang_hit")
		Campaign.shape(g)
		assert_false(bool(g.get("stealth_only", false)), "a gang hit is loud by design")
		var sp := _offer(sd)
		sp["setpiece"] = "totentanz"
		Campaign.shape(sp)
		assert_false(sp.has("stealth_only") or sp.has("deadline"), "a famous place keeps its own terms")


func test_boards_carry_shapes_and_more_escorts_across_the_streets() -> void:
	var n := 0
	var so := 0
	var dl := 0
	var esc := 0
	var routed := 0
	for sd in range(1, 13):
		var c := Campaign.new_game(sd)
		for day in 6:
			for b in c.board:
				n += 1
				so += 1 if bool(b.get("stealth_only", false)) else 0
				dl += 1 if b.get("deadline") is Dictionary else 0
				if Campaign.objective_for(b) == "escort":
					esc += 1
					routed += 1 if String(b.scene) in ["neighborhood", "street_block"] else 0
			c.day += 1
			c.refresh_board()
	assert_true(so > 0 and dl > 0, "both shapes turn up (%d stealth only, %d windows of %d)" % [so, dl, n])
	assert_true(esc / float(n) > 0.11, "more escorts than the book's 8 in 100 alone (%d of %d)" % [esc, n])
	assert_true(routed / float(maxi(1, esc)) > 0.5, "most escorts walk through the streets (%d of %d)" % [routed, esc])


func test_taking_it_on_the_clock_is_the_crews_choice() -> void:
	var c := Campaign.new_game(3)
	var i := -1
	for sd in range(1, 200):
		for j in c.board.size():
			if c.board[j].get("deadline") is Dictionary:
				i = j
		if i >= 0:
			break
		c.day += 1
		c.refresh_board()
	assert_true(i >= 0, "a board with a window")
	var plain := c.board[i].duplicate(true)
	var g := c.accept(i)
	assert_false(bool(g.get("timed", false)), "TAKE THE GIG: no clock")
	assert_false(Campaign.encounter_opts(g).has("window"))
	c.active_gig = {}
	var g2 := c.accept(i, true)
	assert_true(bool(g2.get("timed", false)), "ON THE CLOCK")
	assert_eq(int(Campaign.encounter_opts(g2).window), int(plain.deadline.rounds), "its window")
	assert_false(c.board[i].has("timed"), "the board's offer is untouched")


# --- Stealth only ---------------------------------------------------------------------------

func test_a_stealth_only_job_is_blown_by_the_alarm_and_pays_nothing() -> void:
	var e := _enc({"stealth_only": true})
	assert_true(e.stealth_only)
	assert_false(Clocks.get_clock(e, "detection") == null, "its detection clock always runs")
	var away := e.safe_square_near(Vector3i(e.m.w / 2, e.m.h / 2, e.m.street), {})
	for u in e.units:   # in the building, off the way out
		if int(u.team) == Encounter.CREW:
			u.pos = e._free_near(away, e.occupied(u)) if e.occupied(u).has(away) else away
			away = e._free_near(away, e.occupied())
	Clocks.raise_alarm(e)
	e._check_end()
	assert_true(e.blown, "the alarm blew it")
	assert_eq(e.state, "playing", "not over: the crew still has to get out")
	assert_true(Hud.shape_lines(e)[0].contains("BLOWN"))
	e.objective["done"] = true
	e._check_end()
	assert_false(e.state == "won", "nothing wins a blown job")
	for u in e.units:
		if int(u.team) == Encounter.CREW and not e.is_hostage(u):
			u.pos = e.extract_cells.keys()[0]
	e._check_end()
	assert_eq(e.state, "fled", "out: the job failed")
	var c := Campaign.new_game(4)
	c.active_gig = {"title": "T", "pay": 3000, "stealth_only": true, "seed": 1}
	var rep := c.resolve(e)
	assert_eq(int(rep.pay), 0)
	assert_true(bool(rep.blown))


func test_an_ordinary_job_isnt_blown_by_the_alarm() -> void:
	var e := _enc({})
	Clocks.raise_alarm(e)
	e._check_end()
	assert_false(e.blown)


# --- The window -----------------------------------------------------------------------------

func test_the_window_burns_a_die_a_round_and_missing_it_brings_the_response_in_force() -> void:
	var e := _enc({"window": 3})
	var c := Clocks.get_clock(e, "window")
	assert_true(c != null and c.fuse, "a fuse clock")
	assert_eq(c.size, 3)
	assert_eq(e.window_state, "open")
	for r in 3:
		e.init.round_num += 1
		Clocks.round_start(e)
	assert_true(c.is_empty(), "three rounds passed: the window's gone")
	assert_eq(e.window_state, "missed")
	assert_eq(e.alarm, 2, "the site's security comes back up")
	assert_eq(e.alarm_cause, Clocks.WINDOW_WHY)
	assert_eq(e.state, "playing", "never a loss on its own")


func test_done_inside_the_window_keeps_the_bonus() -> void:
	var e := _enc({"window": 5})
	e.objective["done"] = true
	if not e.obj.near_done():
		e.objective["downloaded"] = true
	Clocks.check_window(e)
	if e.obj.near_done():
		assert_eq(e.window_state, "met")
		assert_false(Clocks.get_clock(e, "window").running(), "the window closes")
	var c := Campaign.new_game(4)
	e.state = "won"
	e.window_state = "met"
	c.active_gig = {"title": "T", "pay": 2000, "timed": true, "deadline": {"rounds": 5, "bonus": 800}, "seed": 1}
	var rep := c.resolve(e)
	assert_eq(int(rep.pay), 2800, "the pay and the bonus")
	var e2 := _enc({"window": 5})
	e2.state = "won"
	e2.window_state = "missed"
	c.active_gig = {"title": "T", "pay": 2000, "timed": true, "deadline": {"rounds": 5, "bonus": 800}, "seed": 1}
	assert_eq(int(c.resolve(e2).pay), 2000, "missed: just the pay")


func test_a_fuse_clock_saves_and_its_tip_counts_rounds() -> void:
	var c := Clock.make("window", 4, [1], false, ["round"], "WINDOW")
	c.fuse = true
	c.trigger(Dice.new(1))
	assert_eq(c.pool, 3, "exactly one die a round")
	var back := Clock.from_dict(c.to_dict())
	assert_true(back.fuse)
	assert_eq(back.pool, 3)
	assert_true(Clocks.tip(c).begins_with("3 of 4 rounds left"))


# --- The save ------------------------------------------------------------------------------

func test_v23_offers_gain_their_shape_fields() -> void:
	var d := {"version": 23, "board": [{"kind": "rescue", "pay": 1000}, {"kind": "data_theft", "pay": 1000, "deadline": "junk"},
		{"kind": "data_theft", "pay": 1500, "stealth_only": true, "deadline": {"rounds": 8, "bonus": 400}}]}
	var out := SaveMigrations.migrate(d)
	assert_eq(int(out.version), SaveMigrations.CURRENT)
	assert_eq(out.board[0].stealth_only, false)
	assert_eq(out.board[0].deadline, null)
	assert_eq(out.board[1].deadline, null, "a deadline in another shape is dropped")
	assert_true(bool(out.board[2].stealth_only))
	assert_eq(int(out.board[2].deadline.rounds), 8, "a good one is kept")


func test_demo_board_stealth_only_is_never_a_loud_job() -> void:
	var quiet: Array = (RulesDB.gen("gigs.json").get("shapes", {}).get("stealth_only", {}) as Dictionary).get("objectives", [])
	var c := DemoState.make()
	for g in c.board:
		if bool(g.get("stealth_only", false)):
			assert_true(Campaign.objective_for(g) in quiet, "stealth-only on a quiet objective, not %s" % Campaign.objective_for(g))
			assert_false(g.get("deadline") is Dictionary, "never stealth-only and on the clock")
