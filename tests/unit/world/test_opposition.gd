extends TestCase
## Opposition with texture (Encounter.opposition): the site's posts sized by its size and security
## on the CPR p399 battle budget, the doctrine's site variants, patrols and fixed defences, and the
## Ground Drone (CPR core p.213).


func _crew(dice: Dice, n := 2) -> Array[Combatant]:
	var crew: Array[Combatant] = []
	for i in n:
		crew.append(Recruit.generate(dice, "solo" if i % 2 == 0 else "netrunner", "edgerunner", "Crew %d" % i))
	return crew


func _enc(seed: int, site: String, faction: String, sec: int, kind := "eliminate", scene := "lone_building") -> Encounter:
	var m := SceneGen.generate(seed, scene, {"security": sec, "site": site})
	var dice := Dice.new(seed + 1)
	return Encounter.setup(m, dice, _crew(dice), kind, {"faction": faction, "opposition": true})


func _posted(e: Encounter) -> Array:
	return e.units.filter(func(u): return int(u.team) == Encounter.OPFOR and not u.get("outer", false) and not u.get("vip", false) and not u.get("bodyguard", false))


func test_the_battle_for_the_level_on_the_p399_budget() -> void:
	var d := Security.doctrine("default")
	assert_eq(Security.site_roster(d, 2, 1, 1600), ["mook", "mook", "mook"] as Array[String], "security 1: Mooks, 3 edgerunners' worth for a crew of 2")
	var r2 := Security.site_roster(d, 4, 2, 1600)
	assert_eq(r2.count("lieutenant"), 2, "security 2: one Lieutenant per two edgerunners (p399)")
	var r3 := Security.site_roster(d, 2, 3, 1600)
	assert_eq(r3[0], "mini_boss", "security 3: a Mini Boss leads")
	assert_true(r3.count("lieutenant") >= 1, "with Lieutenants round them")
	for crew in [2, 4]:
		for sec in [1, 2, 3]:
			var r := Security.site_roster(d, crew, sec, 1600)
			var cost := 0
			for t in r:
				cost += int(Security.TIER_COST[t])
			var budget := int(round(crew * (0.5 + sec) * 1.0))
			assert_true(cost >= budget and cost <= budget + 2, "crew %d sec %d: the budget's worth (%d of %d)" % [crew, sec, cost, budget])


func test_guards_scale_with_the_size_of_the_place() -> void:
	var d := Security.doctrine("default")
	var small := Security.site_roster(d, 2, 1, 600).size()
	var mid := Security.site_roster(d, 2, 1, 1600).size()
	var big := Security.site_roster(d, 2, 1, 4000).size()
	assert_true(small <= mid and mid < big, "a shop, a building, a megablock: %d, %d, %d" % [small, mid, big])
	assert_eq(big, 6, "capped at twice the reference site")
	assert_eq(Security.size_mult(d, 100), 1.0, "a small place is still one fight")
	assert_eq(Security.size_mult(d, 99999), 2.0)
	assert_eq(Security.site_roster(d, 2, 2, 3200).count("lieutenant"), 2, "more of the fight: more Lieutenants too")
	# on a real map: the posts follow the target building's squares
	var e := _enc(21, "corp_office", "security", 2)
	var tsid := -1
	for st in e.m.structures:
		if st.target:
			tsid = int(st.id)
	var want := Security.site_roster(e.doctrine, 2, 2, e.target_area(tsid)).size()
	assert_eq(_posted(e).size(), want, "every post of the roster manned")


func test_an_elite_contractor_fields_no_mooks() -> void:
	var d := Security.doctrine("elite_pmc")
	var r := Security.site_roster(d, 2, 2, 1600)
	assert_false("mook" in r, "no Mooks in Lazarus (NC2045 p.50): %s" % [r])
	assert_eq(String(World.faction("lazarus").get("doctrine", "")), "elite_pmc")


func test_drones_take_mooks_places_and_never_all_of_them() -> void:
	var d := Security.doctrine("drone_security")
	var r := Security.site_roster(d, 2, 1, 1600)
	assert_true(r.count("drone") >= 1, "Protective Lightning prefers drones (NC2045 p.51-52): %s" % [r])
	assert_true(r.size() - r.count("drone") >= 1, "at least one person")
	assert_eq(r[-1], "drone", "drones last")
	var none := Security.site_roster(Security.doctrine("gang_den"), 2, 3, 1600)
	assert_false("drone" in none, "gangs run no drones")


func test_site_variants_pick_the_doctrine() -> void:
	assert_eq(String(Security.for_site_varied("maelstrom", "gang_hideout", "lone_building", 2).id), "gang_den", "a gang at its den")
	assert_eq(String(Security.for_site_varied("maelstrom", "club", "lone_building", 2).id), "gang_turf", "a gang on its turf")
	assert_eq(String(Security.for_site_varied("biotechnica", "data_center", "lone_building", 3).id), "corp_black_site", "a corp's black site")
	assert_eq(String(Security.for_site_varied("biotechnica", "data_center", "lone_building", 2).id), "corp_standard", "at security 2 the standard")
	assert_eq(String(Security.for_site_varied("biotechnica", "corp_office", "lone_building", 3).id), "corp_standard", "a branch office stays standard")
	assert_eq(String(Security.for_site_varied("ncpd", "ncpd_precinct", "lone_building", 1).id), "police_station", "the law at home")
	assert_eq(String(Security.for_site_varied("protective_lightning", "corp_office", "lone_building", 1).id), "drone_security")
	for id in ["gang_turf", "corp_black_site", "police_station", "elite_pmc", "drone_security"]:
		assert_true(id in Security.ids(), "%s exists" % id)
	# without opposition, the faction's own doctrine as before
	var m := SceneGen.generate(3, "lone_building", {"security": 2, "site": "club"})
	var dice := Dice.new(4)
	var flat := Encounter.setup(m, dice, _crew(dice), "eliminate", {"faction": "maelstrom"})
	assert_eq(String(flat.doctrine.id), "gang_den", "tests and tools keep the old doctrine")


func test_corp_sites_fit_turrets_drones_and_cameras_from_security_2() -> void:
	var e1 := _enc(31, "corp_office", "biotechnica", 1)
	var e2 := _enc(31, "corp_office", "biotechnica", 2)
	var drones := func(e: Encounter): return e.units.filter(func(u): return u.has("drone")).size()
	var turrets := func(e: Encounter): return e.m.devices.filter(func(d): return String(d.type) == "turret").size()
	var extra := func(e: Encounter): return e.m.devices.filter(func(d): return String(d.type) == "camera" and d.get("doctrine", false)).size()
	assert_eq(drones.call(e1), 0, "security 1: no drones")
	assert_eq(extra.call(e1), 0)
	assert_eq(drones.call(e2), 1, "security 2: a Ground Drone among the guards")
	assert_true(turrets.call(e2) >= 1, "and at least one turret")
	assert_eq(extra.call(e2), 1, "and an extra camera")
	assert_true(e2.units.filter(func(u): return u.has("turret")).size() >= 1, "the turret is mounted")
	var bs := _enc(31, "data_center", "biotechnica", 3)
	assert_eq(String(bs.doctrine.id), "corp_black_site")
	assert_true(drones.call(bs) >= 2 and turrets.call(bs) >= 4, "a black site bristles: %d drones, %d turrets" % [drones.call(bs), turrets.call(bs)])


func test_gang_turf_cameras_are_mostly_busted_and_its_guards_walk() -> void:
	var e := _enc(41, "club", "maelstrom", 2)
	assert_eq(String(e.doctrine.id), "gang_turf")
	var cams := e.m.devices.filter(func(d): return String(d.type) == "camera")
	if not cams.is_empty():
		var off := cams.filter(func(d): return e.disabled_devices.has(int(d.id))).size()
		assert_true(off >= 1, "most of a gang's cameras are dead (%d of %d)" % [off, cams.size()])
	var posted := _posted(e)
	var walking := posted.filter(func(u): return u.has("patrol")).size()
	assert_true(walking >= 1, "a gang on its turf walks about (%d of %d)" % [walking, posted.size()])
	for u in posted.filter(func(x): return x.has("patrol")):
		for wp in u.patrol:
			assert_eq(wp.z, u.pos.z, "a beat stays on its floor")


func test_patrols_mix_with_posts_by_the_doctrine() -> void:
	var walk := 0
	var stand := 0
	var long_beats := 0
	for s in [5, 7, 11, 13]:
		var e := _enc(s * 17, "corp_office", "security", 2)
		for u in _posted(e):
			if u.has("drone"):
				continue
			if u.has("patrol"):
				walk += 1
				if (u.patrol as Array).size() >= 3:
					long_beats += 1
			else:
				stand += 1
	assert_true(walk >= 1 and stand >= 1, "some walk a beat, some stand post (%d, %d)" % [walk, stand])
	assert_true(long_beats >= 1, "a beat is a round of stops, not a pace up and down")


func test_the_doctrine_sets_how_fast_help_comes() -> void:
	assert_eq(float(Security.defences(Security.doctrine("corp_black_site"), 3).response_mult), 0.5)
	assert_eq(float(Security.defences(Security.doctrine("gang_turf"), 1).response_mult), 1.5)
	var e := _enc(51, "data_center", "biotechnica", 3)
	e.code = {"n": 11, "faction": "biotechnica", "intensity": "heavy", "hardened": false}
	var g: Dictionary = e.units.filter(func(u): return int(u.team) == Encounter.OPFOR and not u.has("drone"))[0]
	e.call_it_in(g)
	assert_true(e.backup_in >= 1 and e.backup_in <= 10, "a black site's response is quick (%d rounds)" % e.backup_in)


func test_a_ground_drone_is_the_books() -> void:
	var c := Drone.make(1)
	assert_eq(c.max_hp(), 30, "CPR core p.213: 30 HP")
	assert_eq(c.stat("MOVE"), 4, "MOVE 4")
	assert_eq(int(c.skills.get("handgun", 0)), 14, "the Demon's Combat Number 14 (p.212)")
	assert_eq(c.weapons[0].id(), "smg")
	var vh := Drone.make(2, "very_heavy_pistol")
	assert_eq(vh.weapons[0].id(), "very_heavy_pistol")
	var e := _enc(31, "corp_office", "biotechnica", 2)
	var d: Dictionary = e.units.filter(func(u): return u.has("drone"))[0]
	assert_true(e.is_guard(d), "a drone is one of the guards: it patrols, spots and fights")
	assert_false(d.has("keycard"), "it carries no keycard")
	assert_false(Morale.eligible(e, d), "a machine never breaks and runs")
	d.c.hp = 0
	d.c.dead = true
	assert_false(e.searchable(d), "no pockets to search")
