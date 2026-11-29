extends TestCase
## The owner-approved fixes from the 2026-11-29 bot playtest, tactical side: cyberpsychosis
## episodes said and attributed, the running mark's escape counter, defend waves sized to the crew,
## the round tab after a lost gig, BYPASS odds, GO UP's elevator and its real reason, a door from
## a diagonal, the Foreign Object warning on a move, the end panel's key lock, no rain below the
## street.


const GREYBOX := preload("res://src/tactical/greybox.gd")


func _crew(dice: Dice) -> Array[Combatant]:
	var crew: Array[Combatant] = [Recruit.generate(dice, "solo", "edgerunner", "Vex"), Recruit.generate(dice, "netrunner", "edgerunner", "Patch")]
	return crew


func _job(kind: String, seed := 11) -> Encounter:
	var m := SceneGen.generate(seed, "lone_building", {"security": 2, "site": "corp_office"})
	var dice := Dice.new(7)
	return Encounter.setup(m, dice, _crew(dice), kind)


# --- 3. Cyberpsychosis ----------------------------------------------------------------------

func test_an_episode_is_said_called_out_and_its_attacks_attributed() -> void:
	var e := _job("eliminate")
	var u: Dictionary = e.units[0]
	u.c.tracks_humanity = true
	u.c.humanity = -1   # past the brink: every turn an episode (Combatant.check_episode)
	e.cur = u
	e.turn = TurnState.begin(e.dice, u.c)
	assert_true(e.turn.psychotic)
	e.events.clear()
	e._psychosis_note(u)
	assert_true(e.log.any(func(l): return String(l).begins_with("%s loses it: a cyberpsychosis episode" % u.c.display_name)), "the log says who and what")
	assert_true(e.events.any(func(ev): return String(ev.type) == "psychosis" and bool(ev.on) and int(ev.unit) == int(u.id)), "the view's callout")
	assert_eq(e.attacker_name(), "%s (cyberpsychosis)" % u.c.display_name, "their attacks name the episode")
	var n := e.log.size()
	e._psychosis_note(u)
	assert_eq(e.log.size(), n, "said once an episode, not every turn of it")
	u.c.humanity = u.c.max_humanity
	e.turn = TurnState.begin(e.dice, u.c)
	if not e.turn.psychotic:   # (a tier-0 member: no episode this turn)
		e._psychosis_note(u)
		assert_true(e.log.any(func(l): return String(l).contains("comes back to themselves")))
		assert_eq(e.attacker_name(), u.c.display_name)


## The banner and callout read clean: red text gets a dark ghost, not the magenta split that
## merged into its letters (owner, 2026-11-29: "HAS LOST IT · CYBERPSYCHOSIS" read doubled).
func test_red_display_text_gets_a_ghost_it_does_not_merge_with() -> void:
	for col in [Hud.RED, Hud.MAGENTA, Color("ff2a6d"), Color("ff5060")]:
		var g := Hud.ghost(col, 0.7)
		assert_true(g.v < 0.2, "%s: a dark ghost" % col.to_html())
		assert_true(is_equal_approx(g.a, 0.7))
	for col in [Hud.GOLD, Color("2a8cff"), Color("ff8a24"), Hud.CYAN, Hud.TEXT]:
		assert_eq(Hud.ghost(col, 0.6), Color(Hud.MAGENTA, 0.6), "%s keeps the magenta split" % col.to_html())


func test_the_hire_dossier_tags_the_risk() -> void:
	var r := Fixtures.shooter("Salmon")
	r.tracks_humanity = true
	r.humanity = r.max_humanity
	assert_eq(FixerScreen.risk_tag(r), "" if r.psychosis_tier() == 0 else "CYBERPSYCHOSIS RISK")
	r.humanity = mini(r.humanity, 25)   # EMP 2: borderline
	if r.psychosis_tier() > 0:
		assert_eq(FixerScreen.risk_tag(r), "CYBERPSYCHOSIS RISK", "plain words")


# --- 6. The mark runs: the counter ------------------------------------------------------------

func test_a_running_mark_counts_down_its_escape() -> void:
	var e := _job("assassinate")
	var vip: Dictionary = e.units[int(e.objective.target)]
	assert_eq(e.obj.shape_line(), "", "nothing while they sit tight")
	e.events.clear()
	e._vip_runs(vip, 30, 12)
	assert_eq(int(e.objective.escape_in), 3, "30 squares at 12 a round")
	assert_true(e.log.any(func(l): return String(l).contains("is running for an exit")), "the log warns when it begins")
	assert_true(e.events.any(func(ev): return String(ev.type) == "target_runs"), "and the view calls it out")
	assert_eq(e.obj.shape_line(), "TARGET ESCAPES IN 3 ROUNDS")
	assert_true(Hud.shape_lines(e).has("TARGET ESCAPES IN 3 ROUNDS"), "on the round tab")
	var n := e.log.size()
	e._vip_runs(vip, 10, 12)
	assert_eq(e.obj.shape_line(), "TARGET ESCAPES NEXT TURN")
	assert_eq(e.log.size(), n, "warned once")
	# the AI's own run sets it too
	var m2 := _job("assassinate", 23)
	var v2: Dictionary = m2.units[int(m2.objective.target)]
	m2.alarm = 1
	m2.cur = v2
	m2.turn = TurnState.begin(m2.dice, v2.c)
	AI._vip(m2, v2)
	assert_true(m2.objective.has("escape_in") or bool(m2.objective.get("escaped", false)), "running: the count is on")


# --- 8. Defend waves by crew size -------------------------------------------------------------

func test_defend_waves_scale_to_the_crew() -> void:
	var cfg: Dictionary = RulesDB.gen("objectives.json").defend
	var two: Array = []
	var script: GDScript = load("res://src/tactical/objectives/defend.gd")
	for k in 3:
		two.append(script.wave_mooks(cfg, k, 2))
	assert_eq(two, [2, 3, 3], "a two-person crew isn't swamped")
	var four: Array = []
	for k in 3:
		four.append(script.wave_mooks(cfg, k, 4))
	assert_eq(four, [4, 5, 6], "a full crew meets the waves as before")
	assert_eq(script.wave_mooks(cfg, 0, 1), 1, "one at least")


# --- Minor --------------------------------------------------------------------------------------

func test_a_lost_gig_never_reads_reach_extraction() -> void:
	var e := _job("defend")
	e.objective["extract"] = true
	e.state = "lost"
	assert_eq(e.obj.step(), "GIG FAILED")
	e.state = "won"
	assert_eq(e.obj.step(), "GIG COMPLETE")
	e.state = "playing"
	assert_eq(e.obj.step(), "REACH EXTRACTION")


func test_bypass_shows_its_odds() -> void:
	var e := _job("data")
	var lock := Vector3i(-1, -1, -1)
	for cell in e.nav.locked:
		lock = cell
		break
	if lock.x < 0:
		return
	var u: Dictionary = e.units[0]
	for d in Nav.DIRS8:
		var v := Vector3i(lock.x + d.x, lock.y + d.y, lock.z)
		if e.m.walkable(v.z, Vector2i(v.x, v.y)) and not e.nav.locked.has(v):
			u.pos = v
			break
	e.cur = u
	e.turn = TurnState.begin(e.dice, u.c)
	assert_eq(String(Hud.interact_here(e)[0]), "bypass")
	var card := Hud.interact_card(e, "interact")
	assert_true(card.contains("% to open it"), "the odds now: " + card)
	assert_false(TextCites.has_cite(card), "no page cites in the card")


func test_go_up_names_the_elevator_and_the_real_reason() -> void:
	var m := TacMap.new(6, 6, 2)
	for f in 2:
		for y in 6:
			for x in 6:
				m.set_t(f, x, y, TacMap.T.FLOOR)
	m.set_t(0, 2, 2, TacMap.T.ELEVATOR)
	m.set_t(1, 2, 2, TacMap.T.ELEVATOR)
	m.verticals.append({"type": "elevator", "pos": Vector2i(2, 2), "from_floor": 0, "to_floor": 1})
	var start := Vector3i(2, 2, 0)
	var up := Vector3i(2, 2, 1)
	var g := FloorNav.go(m, start, 1, {}, {}, {up: true})
	assert_false(g.ok)
	assert_eq(String(g.way), "elevator")
	assert_eq(String(g.reason), "someone is standing at the elevator above", "the teammate on the shaft, not the movement")
	assert_true(FloorNav.tooltip(g, 1).begins_with("Take the elevator up"), FloorNav.tooltip(g, 1))
	var g2 := FloorNav.go(m, start, 1, {}, {})
	assert_eq(String(g2.reason), "not enough movement left")


func test_a_door_from_a_diagonal_square() -> void:
	var e := _job("eliminate")
	var u: Dictionary = e.units[0]
	var found := false
	for d in e.m.doors:
		var door := Vector3i(d.pos.x, d.pos.y, int(d.floor))
		for dd in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var v := Vector3i(door.x + dd.x, door.y + dd.y, door.z)
			if not e.m.inb(v.x, v.y) or not e.m.walkable(v.z, Vector2i(v.x, v.y)) or e.m.t(v.z, v.x, v.y) == TacMap.T.DOOR:
				continue
			var side := e.m.walkable(v.z, Vector2i(door.x, v.y)) and e.m.t(v.z, door.x, v.y) != TacMap.T.DOOR \
				or e.m.walkable(v.z, Vector2i(v.x, door.y)) and e.m.t(v.z, v.x, door.y) != TacMap.T.DOOR
			if not side:
				continue
			var ortho := false
			for o in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				if e.m.inb(v.x + o.x, v.y + o.y) and e.m.t(v.z, v.x + o.x, v.y + o.y) == TacMap.T.DOOR:
					ortho = true
			if ortho:
				continue
			u.pos = v
			var r := e.door_in_reach(u)
			assert_false(r.is_empty(), "the door at %s from %s" % [door, v])
			if not r.is_empty():
				assert_eq(r.cell, door)
			found = true
			break
		if found:
			break
	assert_true(found, "a diagonal square beside a door to try")


func test_the_move_hover_warns_of_a_foreign_object() -> void:
	var c := Fixtures.shooter("Smug")
	c.injuries.append({"name": "Foreign Object", "fx": {"move_bleed": true}})
	var t := TurnState.begin(Dice.new(1), c)
	assert_eq(t.strain_warning(2), "", "4 m: still fine")
	var w := t.strain_warning(3)
	assert_true(w.contains("re-opens Foreign Object") and w.contains("HP"), w)
	c.injuries.clear()
	assert_eq(t.strain_warning(10), "")


func test_the_end_panel_keys_wait_for_the_banner() -> void:
	assert_false(GREYBOX.end_key_ready(-1, 99999), "not up yet")
	assert_false(GREYBOX.end_key_ready(1000, 1000 + 200), "a spammed Space right as it goes up is swallowed")
	assert_true(GREYBOX.end_key_ready(1000, 1000 + GREYBOX.END_KEY_LOCK_MS))


func test_no_rain_below_the_street() -> void:
	var m := SceneGen.generate(11, "lone_building", {"security": 1, "site": "corp_office", "basements": 1})
	assert_true(WeatherFx.shows_at(m, m.street))
	if m.street > 0:
		assert_false(WeatherFx.shows_at(m, m.street - 1), "a basement view: no sky")
