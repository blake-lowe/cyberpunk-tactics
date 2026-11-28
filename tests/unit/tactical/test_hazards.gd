extends TestCase
## Terrain hazards (Wave 2; Hazards, HazardGen, data/gen/hazards.json): where they're placed, and each
## rule: flooded squares (swimming's rate, CPR core p.169; Web Foot p.366), fire (On Fire p.180),
## radiation (p.181; the Radiation Suit), toxic spills (Mild poison p.181; Nasal Filters), falls
## (p.181), pitch dark (p.130-131, p.343, p.360); the AI keeping out of them and pushed into them.


## A 20x8 room on the street floor (all FLOOR, label -1) with a second storey over x >= 12 whose roof
## edge looks down on the street, `floors` storeys high; the crew member at (2, 4, 0).
func _arena(floors := 2) -> Encounter:
	var m := TacMap.new(20, 8, floors)
	for y in 8:
		for x in 20:
			m.set_t(0, x, y, TacMap.T.FLOOR)
			for f in range(1, floors):
				if x >= 12:
					m.set_t(f, x, y, TacMap.T.ROOF if f == floors - 1 else TacMap.T.FLOOR)
	m.entrances.append({"floor": 0, "pos": Vector2i(2, 4), "kind": "deploy", "main": false, "cells": [Vector2i(2, 4)]})
	var dice := Dice.new(7)
	var crew: Array[Combatant] = [Fixtures.shooter("A")]
	crew[0].weapons.append(Weapon.from_id("heavy_pistol"))
	var e := Encounter.setup(m, dice, crew)
	e.units = e.units.filter(func(u): return u.team == 0)
	e.units[0].pos = Vector3i(2, 4, 0)
	e.cur = e.units[0]
	e.turn = TurnState.begin(dice, e.cur.c)
	return e


func _guard(e: Encounter, at: Vector3i, name := "G") -> Dictionary:
	var g := Fixtures.shooter(name, {"REF": 4})
	g.weapons.append(Weapon.from_id("heavy_pistol"))
	e._add(g, at, Encounter.OPFOR)
	e.units[-1].alerted = true
	return e.units[-1]


func _hold(a: Combatant, b: Combatant) -> void:
	var g := Grapple.new()
	g.holder = a
	g.held = b
	a.grapple = g
	b.grapple = g


func _turn_of(e: Encounter, u: Dictionary) -> void:
	e.cur = u
	e.turn = TurnState.begin(e.dice, u.c)


# --- Placement (HazardGen) --------------------------------------------------------------------

func test_hazards_follow_the_place_and_the_seed() -> void:
	var hz := SceneGen.generate(202, "lone_building", {"site": "apartments", "district": "hot_zone"})
	var again := SceneGen.generate(202, "lone_building", {"site": "apartments", "district": "hot_zone"})
	assert_eq(hz.hazards, again.hazards, "the same seed, the same patches")
	assert_true(hz.hazards.values().has("radiation"), "the Hot Zone is hot (NC2045 p.89-90)")
	assert_false(hz.dark_floors.is_empty(), "and off the grid")
	var under := SceneGen.generate(101, "undercity")
	assert_true(under.hazards.values().has("water"), "the tunnels flood")
	var war := SceneGen.generate(101, "warzone")
	assert_true(war.hazards.values().has("fire"), "the burning zone burns")
	var calm := SceneGen.generate(101, "lone_building", {"site": "corp_office", "district": "downtown"})
	assert_true(calm.hazards.is_empty() and calm.dark_floors.is_empty(), "an office downtown has none")


func test_patches_keep_off_the_way_in_doors_stairs_devices_and_posts() -> void:
	for sd in [101, 202, 303]:
		var m := SceneGen.generate(sd, "lone_building", {"site": "apartments", "district": "hot_zone"})
		var dep := SceneGen.deploy_cells(m)
		for v in m.hazards:
			assert_true(m.t(v.z, v.x, v.y) in [TacMap.T.FLOOR, TacMap.T.OUTSIDE], "%s: on open floor" % v)
			assert_false(m.has_cover_at(v.z, Vector2i(v.x, v.y)), "%s: not under cover" % v)
			for c in dep:
				assert_true(maxi(absi(c.x - v.x), absi(c.y - v.y)) > 7 or c.z != v.z, "%s: clear of the deploy zone" % v)
			for q in m.posts:
				assert_false(Vector3i(q.pos.x, q.pos.y, q.floor) == v, "%s: off a guard's post" % v)
			for d in m.devices:
				assert_false(Vector3i(d.pos.x, d.pos.y, d.floor) == v, "%s: off a device" % v)


func test_nobody_but_the_crew_starts_in_harm() -> void:
	var m := SceneGen.generate(202, "lone_building", {"site": "apartments", "district": "hot_zone"})
	var dice := Dice.new(3)
	var crew: Array[Combatant] = [Fixtures.shooter("A"), Fixtures.shooter("B")]
	var e := Encounter.setup(m, dice, crew, "data", {"spots": true, "opposition": true, "district": "hot_zone"})
	for u in e.units:
		if int(u.team) != Encounter.CREW and not u.has("turret"):
			assert_false(m.hazard(u.pos) in Hazards.HARMFUL, "%s starts clear of the radiation" % u.c.display_name)


# --- Water (p.169, p.366) ---------------------------------------------------------------------

func test_flooded_squares_cost_double_and_web_feet_wade_at_walking_pace() -> void:
	var e := _arena()
	for x in range(3, 8):
		e.m.hazards[Vector3i(x, 4, 0)] = "water"
	var opts := e.move_options()
	assert_eq(int(opts.get(Vector3i(3, 4, 0), -1)), 2, "swimming: 2 squares a square (p.169)")
	assert_eq(int(opts.get(Vector3i(4, 4, 0), -1)), 3, "a dry square beside it still costs 1 more")
	var p: Array[Vector3i] = [Vector3i(3, 4, 0), Vector3i(4, 4, 0), Vector3i(5, 4, 0)]
	e.nav.swim_free = false
	assert_eq(e.nav.cost_of(Vector3i(2, 4, 0), p), 6, "three squares of water: 6")
	for id in ["cyberleg", "cyberleg", "web_foot", "web_foot"]:
		e.cur.c.install_cyberware(id)
	assert_true(e.cur.c.swims_free(), "a pair of Web Feet")
	assert_eq(int(e.move_options().get(Vector3i(3, 4, 0), -1)), 1, "Web Foot negates the penalty (p.366)")


func test_walking_into_water_puts_out_a_fire() -> void:
	var e := _arena()
	e.m.hazards[Vector3i(3, 4, 0)] = "water"
	e.cur.c.burning = 2
	assert_true(e.move_to(Vector3i(3, 4, 0)))
	assert_eq(e.cur.c.burning, 0, "the water puts the flames out")


# --- Fire (p.180) -----------------------------------------------------------------------------

func test_stepping_into_fire_sets_you_burning_and_it_burns_at_the_end_of_the_turn() -> void:
	var e := _arena()
	e.m.hazards[Vector3i(3, 4, 0)] = "fire"
	assert_true(e.move_to(Vector3i(3, 4, 0)))
	assert_eq(e.cur.c.burning, 2, "Mildly On Fire (p.180)")
	var hp: int = e.cur.c.hp
	e.end_turn()
	assert_eq(e.cur.c.hp, hp - 2, "2 straight to HP at the end of the Turn")


func test_ending_a_turn_in_the_flames_catches_you_even_if_you_put_yourself_out() -> void:
	var e := _arena()
	e.m.hazards[e.cur.pos] = "fire"
	e.cur.c.burning = 2
	assert_true(bool(e.put_out_fire().ok))
	assert_eq(e.cur.c.burning, 0)
	e.end_turn()
	assert_eq(e.cur.c.burning, 2, "standing in it, you catch again")


func test_the_path_goes_round_a_fire_when_it_can() -> void:
	var e := _arena()
	e.m.hazards[Vector3i(3, 4, 0)] = "fire"
	var path := e.move_preview(Vector3i(4, 4, 0), false)
	assert_false(path.is_empty())
	assert_false(path.has(Vector3i(3, 4, 0)), "round the flames, the same cost")
	assert_eq(e.cur.c.burning, 0)


# --- Radiation (p.181) ------------------------------------------------------------------------

func test_a_hot_zone_burns_like_a_mild_fire_unless_you_wear_a_suit() -> void:
	var e := _arena()
	e.m.hazards[e.cur.pos] = "radiation"
	var hp: int = e.cur.c.hp
	e.end_turn()
	assert_eq(e.cur.c.hp, hp - 2, "Mildly On Fire's 2 a Turn (p.181)")
	assert_eq(e.cur.c.burning, 0, "nothing to put out")
	var e2 := _arena()
	e2.m.hazards[e2.cur.pos] = "radiation"
	e2.cur.c.kit[0] = "gear/radiation_suit"
	assert_true(e2.cur.c.immune_to("radiation"), "the suit (p.339)")
	var hp2: int = e2.cur.c.hp
	e2.end_turn()
	assert_eq(e2.cur.c.hp, hp2, "no harm in a suit")
	assert_true(NightMarket.on_sale("gear/radiation_suit"), "the suit is sold now it plays")


# --- Toxic (p.181) ----------------------------------------------------------------------------

func test_a_toxic_spill_is_one_resist_check_a_turn_and_filters_keep_it_off() -> void:
	var hurt := 0
	for sd in 30:
		var e := _arena()
		e.dice = Dice.new(sd)
		e.cur.c.skills.erase("resist_torture_drugs")
		e.m.hazards[Vector3i(3, 4, 0)] = "toxic"
		var hp: int = e.cur.c.hp
		e.move_to(Vector3i(3, 4, 0))
		e.end_turn()   # the same Turn: no second Check
		var lost: int = hp - e.cur.c.hp
		assert_true(lost >= 0 and lost <= 6, "1d6 at most, once (lost %d)" % lost)
		hurt += 1 if lost > 0 else 0
	assert_between(hurt, 3, 29, "DV11 against WILL 5 and no skill: most fail, not all (%d of 30)" % hurt)
	var f := _arena()
	f.m.hazards[Vector3i(3, 4, 0)] = "toxic"
	f.cur.c.install_cyberware("nasal_filters")
	var hp3: int = f.cur.c.hp
	f.move_to(Vector3i(3, 4, 0))
	f.end_turn()
	assert_eq(f.cur.c.hp, hp3, "Nasal Filters: nothing inhaled (p.363)")


# --- Falls (p.181) ----------------------------------------------------------------------------

func test_fall_distances_by_storey() -> void:
	var e := _arena(5)
	assert_near(e.fall_metres(Vector3i(11, 4, 4)), 12.8, 0.01, "four storeys of 3.2 m")
	assert_near(e.fall_metres(Vector3i(11, 4, 1)), 3.2, 0.01)
	assert_eq(e.fall_floor(Vector3i(11, 4, 4)), 0, "down to the street")


func test_a_long_fall_hurts_and_may_break_a_leg_a_short_one_doesnt() -> void:
	var dmg := 0
	var legs := 0
	var saved := 0
	for sd in 40:
		var e := _arena(5)
		e.dice = Dice.new(sd)
		var u: Dictionary = e.units[0]
		u.c.skills["athletics"] = 0
		u.c.armor.clear()   # 2d6 rarely gets through SP 11: soaked by body armor (p.181)
		u.pos = Vector3i(12, 4, 4)
		var r := e.fall(u, Vector3i(11, 4, 4), u.pos)
		if r.saved:
			saved += 1
			continue
		assert_eq(u.pos.z, 0, "lands on the street")
		assert_true(u.c.prone, "Prone")
		dmg += int(r.damage)
		legs += 1 if r.broken_leg else 0
	assert_true(saved < 20, "DV15 Athletics on DEX 6 and no skill: a hard catch (%d)" % saved)
	assert_true(dmg > 0, "2d6 a 10 m, less body armor")
	assert_true(legs > 0, "and a Broken Leg unless DV15 Athletics")
	var e2 := _arena(2)
	e2.units[0].c.skills["athletics"] = 0
	e2.dice = Dice.new(99)
	var u2: Dictionary = e2.units[0]
	var hp: int = u2.c.hp
	var r2 := e2.fall(u2, Vector3i(11, 4, 1), Vector3i(12, 4, 1))
	if not r2.saved:
		assert_eq(u2.c.hp, hp, "3.2 m: under 10 m, no damage (p.181)")
		assert_false(u2.c.has_injury("broken_leg"))


func test_two_cyberlegs_take_a_fall_under_thirty_metres() -> void:
	for sd in 10:
		var e := _arena(5)
		e.dice = Dice.new(sd)
		var u: Dictionary = e.units[0]
		u.c.skills["athletics"] = 0
		u.c.install_cyberware("cyberleg")
		u.c.install_cyberware("cyberleg")
		var hp: int = u.c.hp
		var r := e.fall(u, Vector3i(11, 4, 4), Vector3i(12, 4, 4))
		if not r.saved:
			assert_eq(u.c.hp, hp, "no damage with two Cyberlegs (p.181)")
			assert_false(u.c.has_injury("broken_leg"))


func test_a_throw_puts_them_over_the_edge_or_into_the_flames() -> void:
	var e := _arena(5)
	var me: Dictionary = e.units[0]
	me.pos = Vector3i(12, 4, 4)
	var g := _guard(e, Vector3i(13, 4, 4))
	g.c.skills["athletics"] = 0
	_hold(me.c, g.c)
	_turn_of(e, me)
	var opts := e.throw_squares(g)
	assert_true(opts.has(Vector3i(11, 4, 4)), "the open air past the edge is one of the squares")
	var r := e.throw_foe()
	assert_true(bool(r.ok))
	assert_true(bool(r.edge), "the worst square for them: over the edge (HOUSE-RULE)")
	assert_true(g.pos.z == 0 or g.pos == Vector3i(13, 4, 4), "down on the street, or they caught the ledge")
	# into fire on flat ground
	var f := _arena()
	var me2: Dictionary = f.units[0]
	var g2 := _guard(f, Vector3i(3, 4, 0))
	f.m.hazards[Vector3i(1, 4, 0)] = "fire"
	_hold(me2.c, g2.c)
	_turn_of(f, me2)
	assert_true(bool(f.throw_foe().ok))
	assert_eq(g2.pos, Vector3i(1, 4, 0), "into the flames")
	assert_eq(g2.c.burning, 2, "and burning")


# --- Darkness (p.130-131, p.343, p.360) --------------------------------------------------------

func test_a_blackout_is_minus_four_to_hit_and_optics_see_through_it() -> void:
	var m := SceneGen.generate(11, "lone_building", {"site": "corp_office", "hour": 23})
	var dice := Dice.new(4)
	var crew: Array[Combatant] = [Fixtures.shooter("A")]
	var e := Encounter.setup(m, dice, crew, "data", {"outages": ["power"]})
	var inside := Vector3i(-1, -1, -1)
	for r in m.rooms:
		if not bool(r.get("outdoor", false)) and int(r.floor) == m.street:
			var l := int(r.id)
			for y in m.h:
				for x in m.w:
					if inside.x < 0 and m.label(m.street, x, y) == l and m.walkable(m.street, Vector2i(x, y)):
						inside = Vector3i(x, y, m.street)
	assert_true(inside.x >= 0)
	assert_true(e.blacked_out(inside), "the power's out: pitch dark inside")
	assert_eq(e.obscured_mod(crew[0], Vector3i(0, 0, m.street), inside), -4, "an obscured task: -4 (p.130-131)")
	crew[0].install_cyberware("cybereye")
	crew[0].install_cyberware("cybereye")
	crew[0].install_cyberware("low_light_infrared_uv")
	crew[0].install_cyberware("low_light_infrared_uv")
	assert_eq(e.obscured_mod(crew[0], Vector3i(0, 0, m.street), inside), 0, "Low Light/Infrared/UV: nothing (p.360)")
	var lit := Encounter.setup(SceneGen.generate(11, "lone_building", {"site": "corp_office", "hour": 23}), Dice.new(4), [Fixtures.shooter("B")] as Array[Combatant], "data", {"outages": []})
	assert_false(lit.blacked_out(inside), "with the power on, an unlit corner is not a blackout")


func test_a_dead_floor_is_dark_and_its_lamps_stay_off() -> void:
	var m := SceneGen.generate(202, "lone_building", {"site": "apartments", "district": "hot_zone", "hour": 23})
	var e := Encounter.setup(m, Dice.new(2), [Fixtures.shooter("A")] as Array[Combatant], "data", {"outages": []})
	var dark := 0
	for k in m.dark_floors:
		var f: int = k.y
		for r in m.rooms:
			if int(r.floor) == f and int(r.get("structure", -1)) == k.x and not bool(r.get("outdoor", false)):
				for y in m.h:
					for x in m.w:
						if m.label(f, x, y) == int(r.id):
							var v := Vector3i(x, y, f)
							assert_false(e.lit.has(v), "no light on a dead floor")
							dark += 1 if e.blacked_out(v) else 0
	assert_true(dark > 0, "its rooms are pitch dark")


# --- The AI and hazards ---------------------------------------------------------------------

func test_a_guard_in_the_flames_steps_out_first() -> void:
	var e := _arena()
	var g := _guard(e, Vector3i(10, 4, 0))
	for dy in [-1, 0, 1]:
		e.m.hazards[Vector3i(10, 4 + dy, 0)] = "fire"
	_turn_of(e, g)
	AI.act(e, g)
	assert_false(e.m.hazard(g.pos) == "fire", "out of the fire")


func test_the_ai_never_ends_its_move_in_harm_when_it_can_help_it() -> void:
	var e := _arena()
	var g := _guard(e, Vector3i(15, 4, 0))
	e.units[0].pos = Vector3i(2, 4, 0)
	for y in 8:   # a wall of fire it has to cross: it may walk through, never stop in it
		for x in range(9, 12):
			e.m.hazards[Vector3i(x, y, 0)] = "radiation"
	_turn_of(e, g)
	AI.act(e, g)
	assert_false(e.m.hazard(g.pos) == "radiation", "not standing in the hot zone (at %s)" % g.pos)


func test_hover_text_is_short_and_uncited() -> void:
	for k in Hazards.kinds():
		var t := Hazards.tip(k)
		assert_false(t.is_empty(), k)
		assert_false(t.contains("p.") or t.contains("CPR") or t.contains("NC2045"), "%s: no cites in player text" % k)
		assert_true(t.split(" ").size() <= 30, "%s: short" % k)
