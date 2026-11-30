extends TestCase
## The owner-approved fixes from the 2026-11-30 bot playtest (playtest 2), tactical side: a defend
## gig states its loss rule and counts down, and only attackers who can hurt the crew count; an
## eliminate gig marks where the hostiles left were last known; a crew member swaps squares with a
## panicked civilian; a data gig's window is met on the File, not on jacking in; the minor HUD and
## log fixes.


func _crew(dice: Dice) -> Array[Combatant]:
	var crew: Array[Combatant] = [Recruit.generate(dice, "solo", "edgerunner", "Vex"), Recruit.generate(dice, "netrunner", "edgerunner", "Patch")]
	return crew


func _job(kind: String, site := "corp_office", seed := 11, scene := "lone_building") -> Encounter:
	var m := SceneGen.generate(seed, scene, {"security": 2, "site": site})
	var dice := Dice.new(7)
	var e := Encounter.setup(m, dice, _crew(dice), kind)
	e.next_turn()
	return e


func _to_round(e: Encounter, r: int) -> void:
	while e.init.round_num < r and e.state == "playing":
		e.init.round_num += 1
		e.obj.tick()


func _crew_units(e: Encounter) -> Array:
	return e.units.filter(func(u): return int(u.team) == Encounter.CREW)


## An attacker armed with nothing that gets through SP 11 (a Combat Knife, 1d6 against a halved
## SP 6; fists of BODY 4, 1d6 against SP 11).
func _harmless(u: Dictionary) -> void:
	u.c.weapons.clear()
	u.c.weapons.append(Weapon.from_id("light_melee"))
	u.c.stats["BODY"] = 4
	u.c.skills.erase("martial_arts")
	u.c.kit = ["", ""] as Array[String]


# --- 2. Defend: the loss rule, the countdown, who counts --------------------------------------------

func test_best_through_reads_the_best_roll_against_armour() -> void:
	var a := Recruit.generate(Dice.new(3), "solo")
	var d := Recruit.generate(Dice.new(4), "solo")
	assert_eq(d.sp("body"), 11)
	a.stats["BODY"] = 4
	assert_eq(Attack.best_through(a, Weapon.from_id("light_melee"), d), 0, "1d6 against SP 11 halved to 6")
	assert_eq(Attack.best_through(a, Weapon.brawling(a), d), 0, "1d6 fists against SP 11")
	assert_eq(Attack.best_through(a, Weapon.from_id("medium_melee"), d), 6, "2d6 against SP 6")
	assert_true(Attack.best_through(a, Weapon.from_id("heavy_pistol"), d) > 0, "3d6 against SP 11")


func test_defend_counts_only_attackers_who_can_hurt_the_crew() -> void:
	var e := _job("defend")
	var o := e.objective
	_to_round(e, 4)   # two waves in
	var zone: Array = o.zone
	var crew := _crew_units(e)
	for i in crew.size():
		crew[i].pos = zone[i]
	var them: Array = e.opfor().slice(0, 3)
	assert_eq(them.size(), 3, "a wave to work with")
	for i in them.size():
		them[i].pos = zone[crew.size() + i]
		_harmless(them[i])
	assert_false(e.obj.threat(them[0]), "a knife can't get through SP 11")
	assert_false(e.obj.theirs(), "three who can't hurt the crew don't take the room from two")
	assert_eq(e.obj.lost_in(), -1)
	them[0].c.weapons.append(Weapon.from_id("heavy_pistol"))
	them[1].c.weapons.append(Weapon.from_id("heavy_pistol"))
	assert_false(e.obj.theirs(), "two who can against two: not outnumbered")
	them[2].c.weapons.append(Weapon.from_id("medium_melee"))
	assert_true(e.obj.threat(them[2]), "a 2d6 bat gets through a halved SP 11")
	assert_true(e.obj.theirs(), "three who can hurt the crew against two: theirs")


func test_defend_states_its_rule_and_counts_down() -> void:
	var e := _job("defend")
	var o := e.objective
	assert_eq(e.obj.shape_line(), "DON'T LET THEM OUTNUMBER YOU IN THE ROOM", "the rule, plainly, from the start")
	assert_true(e.obj.hud_text().contains("DON'T LET THEM OUTNUMBER YOU"))
	_to_round(e, 2)
	var a: Dictionary = e.opfor()[0]
	a.pos = (o.zone as Array)[0]
	for u in _crew_units(e):
		if (o.zone as Array).has(u.pos):
			u.pos = e.extract_cells.keys()[0]
	assert_true(e.obj.theirs())
	assert_eq(e.obj.lost_in(), 2)
	var lines := Hud.shape_lines(e)
	assert_true(lines.has("ROOM LOST IN 2"), str(lines))
	assert_true(lines.has("THEY OUTNUMBER YOU"), str(lines))
	_to_round(e, 3)
	assert_eq(e.state, "playing")
	assert_eq(e.obj.lost_in(), 1)
	assert_true(Hud.shape_lines(e).has("ROOM LOST AT ROUND END"), str(Hud.shape_lines(e)))
	_to_round(e, 4)
	assert_eq(e.state, "lost", "lost when the countdown runs out")
	assert_eq(e.obj.shape_line(), "", "nothing to count down once it's over")


# --- 3. Eliminate: where the hostiles left were last known -----------------------------------------

func test_eliminate_marks_every_last_known_hostile_up_to_a_cap() -> void:
	var e := _job("eliminate", "gang_hideout")
	var left := e.opfor()
	assert_true(left.size() >= 2, "a few to hunt (%d)" % left.size())
	e.vision.visible.clear()
	e.objective["seen"] = {}
	var placed := 0
	for i in left.size():   # each seen once at its own square, spread out (no clustering)
		e.objective.seen[int(left[i].id)] = left[i].pos
		placed += 1
	var mk: Array = e.obj.marks(true)
	assert_true(mk.size() >= mini(2, placed), "more than the nearest one is marked (%d)" % mk.size())
	assert_true(mk.size() <= e.obj.MAX_MARKS, "never more than the cap")
	var n := 0
	for m in mk:
		assert_true(String(m.label).begins_with("★ LAST SEEN"), String(m.label))
		var tail := String(m.label).trim_prefix("★ LAST SEEN")
		n += 1 if tail == "" else int(tail.trim_prefix(" · "))
	if left.size() <= e.obj.MAX_MARKS:
		assert_eq(n, left.size(), "every one counted on a marker")
	assert_eq(e.obj.shape_line(), "%d LAST SEEN" % left.size())
	assert_eq(e.obj.current_step(), "%d HOSTILES LEFT" % left.size(), "the HUD count stays")


func test_eliminate_never_seen_reads_the_intel_by_building() -> void:
	var e := _job("eliminate", "gang_hideout")
	e.vision.visible.clear()
	e.objective["seen"] = {}
	var posted: Dictionary = e.objective.posted
	assert_eq(posted.size(), e.opfor().size(), "the intel has every post at the start")
	var mk: Array = e.obj.marks(true)
	var n := 0
	for m in mk:
		assert_true(String(m.label).begins_with("★ INTEL · "), String(m.label))
		n += int(String(m.label).trim_prefix("★ INTEL · ").get_slice(" ", 0))
	assert_true(n > 0)
	assert_true(e.obj.shape_line().ends_with("UNSEEN"), e.obj.shape_line())
	# backup that comes after the intel and is never seen: counted, not marked
	var g: Dictionary = e.opfor()[0]
	posted.erase(int(g.id))
	var after: Array = e.obj.marks(true)
	var n2 := 0
	for m in after:
		n2 += int(String(m.label).trim_prefix("★ INTEL · ").get_slice(" ", 0))
	assert_eq(n2, n - 1)


# --- 4. A crew member swaps squares with a bystander ---------------------------------------------

func _civ_beside(e: Encounter) -> Dictionary:
	var opts := e.move_options()
	var spot := Vector3i(-1, -1, -1)
	var keys := opts.keys()
	keys.sort()
	for v in keys:
		if v.z == e.cur.pos.z and maxi(absi(v.x - e.cur.pos.x), absi(v.y - e.cur.pos.y)) == 1:
			spot = v
			break
	assert_true(spot.x >= 0, "a free square beside the crew member")
	var pool := Recruit.civilian_blocks()
	e._add_civilian(Recruit.civilian(Dice.new(9), pool[0]), spot, false)
	var civ: Dictionary = e.units[-1]
	civ.panic = true
	civ["scatter"] = "flee"
	return civ


func test_crew_swaps_squares_with_a_bystander() -> void:
	var e := _job("eliminate", "gang_hideout")
	var me: Dictionary = e.cur
	var from: Vector3i = me.pos
	var civ := _civ_beside(e)
	var at: Vector3i = civ.pos
	assert_false(e._blocking(me).has(at), "the bystander doesn't block the crew's path")
	assert_true(e.move_options().has(at), "their square is a square to move to")
	assert_eq(e.move_preview(at, false).size(), 2, "one step")
	assert_true(e.move_to(at))
	assert_eq(me.pos, at)
	assert_eq(civ.pos, from, "the bystander steps onto the mover's square")
	assert_true(e.log.any(func(l): return String(l).contains("squeezes past")))


func test_a_fleeing_bystander_passes_through_the_crew() -> void:
	var e := _job("eliminate", "gang_hideout")
	var me: Dictionary = e.cur
	var civ := _civ_beside(e)
	assert_true(e._swaps_with(me, civ))
	assert_false(e._swaps_with(civ, me), "only the crew's move swaps")
	var guard: Dictionary = e.opfor()[0]
	assert_false(e._swaps_with(guard, civ), "a guard isn't let past")
	civ.c.unconscious = true
	assert_false(e._swaps_with(me, civ), "nobody to step aside: a body blocks")


# --- 5. A data gig's window: met on the File, not on jacking in ------------------------------------

func test_a_data_window_is_met_on_the_file_not_on_jacking_in() -> void:
	var e := _job("data")
	var o := e.objective
	assert_true(int(o.get("node", -1)) >= 0, "a File to steal")
	var a: NetArchitecture = e.m.architectures[int(o.structure)]
	var runner: Dictionary = _crew_units(e).filter(func(u): return String(u.c.role) == "netrunner")[0]
	Clocks.add_window(e, 8)
	var run := NetRun.new(a, runner.c)
	run.current = int(a.access_points[0].entry_node) if not a.access_points.is_empty() else 0
	assert_true(run.current != int(o.node), "jacked in away from the File")
	e.runs[int(runner.id)] = run
	assert_true(e.obj.jacked_in())
	assert_false(e.obj.near_done(), "jacking in isn't the job done")
	e._check_end()
	assert_eq(e.window_state, "open", "the window stays open while the runner works down")
	Clocks.check_objective(e)
	assert_false(e.log.any(func(l): return String(l).contains("the objective is taken")), "no 'objective taken' on jacking in")
	run.current = int(o.node)
	assert_true(e.obj.near_done(), "at the File")
	e._check_end()
	assert_eq(e.window_state, "met", "reached the File inside the window: the bonus kept")


# --- Minor fixes ------------------------------------------------------------------------------------

const GREYBOX := preload("res://src/tactical/greybox.gd")


func test_jacked_in_the_move_label_says_to_jack_out() -> void:
	assert_eq(Hud.move_word(false), "MOVE")
	assert_eq(Hud.move_word(true), "JACK OUT TO MOVE")


func test_the_target_files_eye_dee_names_the_jobs_item() -> void:
	var e := _job("data")
	var o := e.objective
	o["item"] = {"short": "fixer's notebook", "marker": "NOTEBOOK"}
	var a: NetArchitecture = e.m.architectures[int(o.structure)]
	var fn: Dictionary = a.nodes[int(o.node)]
	assert_eq(String(NetDevices.file_info(e, fn).what), "the fixer's notebook")
	for n in a.nodes_of_type("file"):
		if int(n.id) != int(o.node):
			assert_false(String(NetDevices.file_info(e, n).what).contains("notebook"), "a decoy File keeps its own")


func test_stabilize_out_of_reach_says_get_adjacent() -> void:
	var e := _job("eliminate", "gang_hideout")
	var crew := _crew_units(e)
	var me: Dictionary = e.cur
	var mate: Dictionary = crew[1] if crew[0] == me else crew[0]
	assert_eq(GREYBOX.stabilize_hint(e, mate), "Pick a Mortally Wounded ally in reach", "not dying")
	mate.c.hp = -1
	assert_eq(mate.c.wound_state(), Combatant.Wound.MORTAL)
	mate.pos = me.pos + Vector3i(3, 0, 0)
	assert_eq(GREYBOX.stabilize_hint(e, mate), "Too far: get adjacent to stabilize them")
	mate.pos = me.pos + Vector3i(1, 0, 0)
	assert_eq(GREYBOX.stabilize_hint(e, mate), "", "beside them: the odds")


func test_rigged_site_round_zero_reads_from_the_start() -> void:
	var rep := {"twist": {"label": "Rigged Site", "round": 0, "note": "extra defences nobody mentioned"}}
	assert_true(DebriefScreen.twist_line(rep).begins_with("Rigged Site, from the start: "), DebriefScreen.twist_line(rep))
	rep.twist.round = 3
	assert_true(DebriefScreen.twist_line(rep).begins_with("Rigged Site, round 3"))


func test_a_unit_that_fled_takes_no_end_of_turn_harm() -> void:
	var e := _job("eliminate", "gang_hideout")
	var g: Dictionary = e.opfor()[0]
	g.c.injuries.append({"id": "broken_ribs", "name": "Broken Ribs", "fx": {"move_bleed": true}})
	e.cur = g
	e.turn = TurnState.begin(e.dice, g.c)
	e.turn.squares_moved = 10
	g["fled"] = true
	g.c.dead = true
	var hp: int = g.c.hp
	e.end_turn()
	assert_eq(g.c.hp, hp, "gone: no strain")
	assert_false(e.log.any(func(l): return String(l).contains("strained injuries")))


func test_an_escort_client_trades_squares_with_crew_on_the_rendezvous() -> void:
	var e: Encounter = null
	for s in [11, 12, 13, 14, 15, 21, 31]:
		var c := _job("escort", "corp_office", s)
		if String(c.objective.get("mode", "")) == "through":
			e = c
			break
	assert_true(e != null, "a 'through' escort")
	if e == null:
		return
	var cu: Dictionary = e.units[int(e.objective.client)]
	var dest: Array = e.objective.dest
	var mate: Dictionary = _crew_units(e).filter(func(u): return not e.is_hostage(u))[0]
	mate.pos = dest[0]
	assert_true(e._swaps_with(cu, mate), "a crew member on the rendezvous trades with the client")
	assert_false(e._swaps_with(mate, cu), "not the other way round")
	mate.pos = dest[0] + Vector3i(0, 0, 9)
	assert_false(e._swaps_with(cu, mate), "off the rendezvous: no swap")


## The playtest's deadlock (seed 303, gig 1: the Manhunt at the No-Tell Motel): a panicked
## bystander on the square inside the motel's only door (15,31), wanting out through the door a
## crew member stood on (16,31). Now the crew member can step in past them, and they get out past
## the crew member.
func test_the_motel_door_deadlock_resolves() -> void:
	var c := Campaign.new_game(303)
	var idx := -1
	for i in c.board.size():
		if String(c.board[i].get("title", "")).begins_with("Manhunt"):
			idx = i
	assert_true(idx >= 0, "seed 303's day 1 board still has the Manhunt")
	if idx < 0:
		return
	c.accept(idx)
	var e := GigSetup.for_campaign(c).enc
	e.next_turn()
	var z := e.m.street
	var door := Vector3i(16, 31, z)
	var inside := Vector3i(15, 31, z)
	assert_eq(e.m.t(z, door.x, door.y), TacMap.T.DOOR, "the motel's door")
	var civ: Dictionary = {}
	for u in e.units:
		if u.get("civ", false) and not u.c.dead:
			civ = u
			break
	assert_false(civ.is_empty(), "a bystander")
	civ.pos = inside
	civ.panic = true
	civ["scatter"] = "flee"
	var me: Dictionary = e.cur
	me.pos = door
	assert_true(e.move_options().has(Vector3i(14, 31, z)), "the crew member can step in past them")
	e._civilians_tick()
	assert_true(bool(civ.get("fled", false)), "the bystander gets out past the crew member at the door (%s)" % [civ.pos])
	assert_eq(me.pos, door, "and the crew member stays put")


func test_marker_labels_never_overlap() -> void:
	var used: Array[Rect2] = []
	var y1 := Hud.clear_label_y(used, Rect2(100, 100, 80, 15))
	var y2 := Hud.clear_label_y(used, Rect2(120, 104, 80, 15))
	assert_true(y2 < y1 - 10.0, "the second label moves up clear of the first (%s, %s)" % [y1, y2])
	assert_false(used[0].intersects(used[1]))
