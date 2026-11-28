extends TestCase
## Rival crews and gang wars mid-gig (Wave 2; SPM p.75-76 Plot Twists: Open-Street Assault, The Gig
## Gets Leaked, Rogue Edgerunner, Unexpected Rival, Wrong Place Wrong Time): a third (and fourth) side
## hostile to everyone, the guards too, and the AI fighting across all of them.

const RIVALS := ["all_out_attack", "gig_gets_leaked", "rogue_edgerunner", "unexpected_rival", "wrong_place_wrong_time"]


func _enc(id: String, seed := 5) -> Encounter:
	var m := SceneGen.generate(31, "neighborhood", {"profile": "combat_zone", "district": "old_combat_zone", "security": 1})
	var dice := Dice.new(seed)
	var crew: Array[Combatant] = [Recruit.generate(dice, "solo", "edgerunner", "Vex"), Recruit.generate(dice, "solo", "edgerunner", "Rook")]
	var t := Twist.make(Dice.new(1), Twist.row(id), -1, "round99")
	var e := Encounter.setup(m, dice, crew, "data", {"twist": t, "district": "old_combat_zone",
		"security_code": {"n": 11, "faction": "", "intensity": "medium", "hardened": false}})
	e.next_turn()
	return e


func test_the_rival_rows_play_now() -> void:
	for id in RIVALS:
		assert_true(Twist.enabled(Twist.row(id)), "%s plays" % id)
		var fx: Dictionary = Twist.row(id).fx
		assert_true(String(fx.units.side) in ["rival", "gang_war"], "%s: a side of its own" % id)


func test_a_gang_war_is_two_sides_at_war_with_each_other_and_everyone() -> void:
	var e := _enc("wrong_place_wrong_time")
	var before := e.sides.size()
	Twist.spring(e)
	assert_true("units" in (e.twist.applied as Array), "they arrive")
	var new_sides: Array = range(before, e.sides.size()).filter(func(s): return bool(e.sides[s].get("at_war", false)))
	assert_eq(new_sides.size(), 2, "two gangs, a side each")
	var a: int = new_sides[0]
	var b: int = new_sides[1]
	assert_true(e.hostile(a, b), "at war with each other")
	for s in [a, b]:
		assert_true(e.hostile(s, Encounter.CREW), "and the crew")
		assert_true(e.hostile(s, Encounter.OPFOR), "and the guards")
		assert_false(e.hostile(s, Encounter.CIV_TEAM), "not the bystanders")
	assert_false(e.sides[a].faction == e.sides[b].faction, "two different gangs")


func test_the_ai_fights_whoever_is_hostile_across_three_sides() -> void:
	var e := _enc("unexpected_rival")
	Twist.spring(e)
	var rivals: Array = e.units.filter(func(u): return u.get("twist", false))
	assert_false(rivals.is_empty())
	var r: Dictionary = rivals[0]
	var foes := AI._enemies(e, r)
	assert_true(foes.any(func(f): return int(f.team) == Encounter.OPFOR), "a rival counts the guards as enemies")
	assert_true(foes.any(func(f): return int(f.team) == Encounter.CREW), "and the crew")
	var g: Dictionary = e.units.filter(func(u): return int(u.team) == Encounter.OPFOR and e.is_guard(u) and not u.c.dead)[0]
	assert_true(AI._enemies(e, g).any(func(f): return f.get("twist", false)), "a guard counts the rivals as enemies")


func test_rivals_and_guards_trade_fire_with_the_crew_out_of_it() -> void:
	var hurt_between := 0
	for sd in [5, 6, 7]:
		var e := _enc("wrong_place_wrong_time", sd)
		Twist.spring(e)
		e.reinforcements = false
		var crew_ids := {}
		for u in e.units:
			if int(u.team) == Encounter.CREW:
				crew_ids[u.id] = true
		var hp0 := {}
		for u in e.units:
			hp0[u.id] = u.c.hp
		# the gangs come in next to the guards: put each gang member in sight of the nearest guard
		var guards: Array = e.units.filter(func(u): return int(u.team) == Encounter.OPFOR and not u.c.dead and not u.has("turret"))
		var i := 0
		for u in e.units:
			if u.get("twist", false) and i < guards.size():
				var gp: Vector3i = guards[i].pos
				for d in Nav.DIRS8:
					var v := Vector3i(gp.x + d.x * 3, gp.y + d.y * 3, gp.z)
					if e.m.inb(v.x, v.y) and e.m.walkable(v.z, Vector2i(v.x, v.y)) and not e.occupied().has(v):
						u.pos = v
						guards[i].alerted = true
						if not e.init.order().has(guards[i].c):
							e.init.add(guards[i].c)
						break
				i += 1
		for t in 40:
			if e.state != "playing":
				break
			if int(e.cur.team) == Encounter.CREW:
				e.end_turn()   # the crew sits it out
			e.next_turn()
		for u in e.units:
			if not crew_ids.has(u.id) and int(u.team) != Encounter.CIV_TEAM and u.c.hp < int(hp0[u.id]):
				hurt_between += 1
	assert_true(hurt_between > 0, "guards and gangs hurt each other with the crew sitting out (%d hurt)" % hurt_between)
