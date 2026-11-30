extends TestCase
## Bugs found by the second bot playtest (2026-11-30), tactical side.


const GREYBOX := preload("res://src/tactical/greybox.gd")


func _job(kind: String, seed := 11) -> Encounter:
	var m := SceneGen.generate(seed, "lone_building", {"security": 2, "site": "corp_office"})
	var dice := Dice.new(7)
	var crew: Array[Combatant] = [Recruit.generate(dice, "solo", "edgerunner", "Vex"), Recruit.generate(dice, "netrunner", "edgerunner", "Patch")]
	return Encounter.setup(m, dice, crew, kind)


## END TURN after a ROF 2 weapon's first hit (Wolvers) left the attack stage armed, and the next
## crew member's turn opened on MELEE ATTACK · BRAWLING.
func test_the_attack_stage_closes_when_the_turn_ends() -> void:
	var e := _job("eliminate")
	var a: Dictionary = e.units[0]
	var b: Dictionary = e.units[1]
	var t1 := TurnState.begin(e.dice, a.c)
	t1.action_available = false
	t1.attacks_left = 1   # the second hit of a ROF 2 weapon
	assert_false(GREYBOX.attack_stage_over(a, t1, t1), "the same turn with an attack left keeps it armed")
	var t2 := TurnState.begin(e.dice, b.c)
	assert_true(GREYBOX.attack_stage_over(b, t2, t1), "a new crew member's turn starts on the main bar")
	t1.attacks_left = 0
	assert_true(GREYBOX.attack_stage_over(a, t1, t1), "spent")


## A mark that got away is `dead` to the rules (off the map) but the unit card read FLATLINED.
func test_an_escaped_unit_reads_got_away_not_flatlined() -> void:
	var e := _job("eliminate")
	var u: Dictionary = e.units[0]
	assert_eq(Hud.condition_word(u), "UNHURT")
	u.c.dead = true
	assert_eq(Hud.condition_word(u), "FLATLINED")
	u["fled"] = true
	assert_eq(Hud.condition_word(u), "GOT AWAY")


## The ROUTE list shows only its first few rows: at a Level 2 Hub with three Control Nodes and a
## File beside it, the Firewall down to Level 3 (the way to the target) was cut off the list.
func test_the_route_list_puts_the_way_deeper_first() -> void:
	var e := _job("data")
	var a := NetArchitecture.new()
	var hub := a.add_node({"type": "hub", "zone": 2, "subnet": 1})
	var side: Array[int] = []
	for i in 3:
		side.append(a.add_node({"type": "control", "zone": 2, "subnet": 1, "dv": 8}))
	side.append(a.add_node({"type": "file", "zone": 2, "subnet": 1, "dv": 8}))
	var fw := a.add_node({"type": "firewall", "zone": 3, "subnet": 2, "dv": 8})
	for n in side:
		a.link(hub, n)
	a.link(hub, fw)
	var run := NetRun.new(a, Recruit.generate(Dice.new(1), "netrunner", "edgerunner"))
	run.current = hub
	for n in a.nodes.size():
		run.revealed[n] = true
	var order := Hud.route_order(e, run, run.route())
	assert_eq(order.size(), 5)
	assert_eq(int(order[0]), fw, "the way down to Level 3 leads the list")


## A delivery starts with the package in the crew's hands; snatch's near_done (a carrier) made it
## "near completion" on round 1: "Detection clock: the objective is taken" before a step was taken.
func test_a_delivery_is_not_near_done_until_it_is_left() -> void:
	var e := _job("deliver")
	var o := e.objective
	assert_true(int(o.carrier) >= 0, "the crew walks in carrying it")
	assert_false(e.obj.near_done(), "carrying it in is not the job done")
	Clocks.add_window(e, 8)
	e._check_end()
	assert_eq(e.window_state, "open", "a window taken on a delivery isn't met by walking in with the package")
	o.delivered = true
	assert_true(e.obj.near_done(), "left at the drop point: only the way out is left")
	var s := _job("snatch")
	s.objective.carrier = int(s.units[0].id)
	assert_true(s.obj.near_done(), "a snatch's grab still counts")


## A delivery's carrier went down, the next one picked the package up, and the log said "Carry
## it to the extraction zone." while the HUD said LEAVE IT AT THE DROP POINT.
func test_picking_up_a_dropped_delivery_says_where_it_goes() -> void:
	var e := _job("deliver")
	var o := e.objective
	var u: Dictionary = e.units[int(o.carrier)]
	u.c.dead = true
	e._check_end()
	var other: Dictionary = e.units[1]
	e.cur = other
	e.turn = TurnState.begin(e.dice, other.c)
	for d in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]:
		var v: Vector3i = o.cell + d
		if e.m.walkable(v.z, Vector2i(v.x, v.y)) and not e.occupied(other).has(v):
			other.pos = v
			break
	assert_true(e.obj_act("grab").ok)
	assert_true(String(e.log[-1]).ends_with("Carry it to the drop point."), String(e.log[-1]))
	var s := _job("snatch")
	assert_eq(s.obj.grab_line(), "Carry it to the extraction zone.")


## Worm's +2 to Backdoor (CPR core p.203) was rolled but not shown: the BACKDOOR row's odds
## called NetRun.chance without "backdoor".
func test_the_backdoor_odds_count_a_running_worm() -> void:
	var src := FileAccess.get_file_as_string("res://src/tactical/view/hud.gd")
	assert_true(src.contains("run.chance(int(here.dv), \"backdoor\")"), "the BACKDOOR row asks for the backdoor boost")
