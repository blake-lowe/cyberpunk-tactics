extends TestCase
## Where the crew starts (SceneGen._deploy_zone, params.deploy in data/gen/scenes.json): "near" a
## short walk from the target's street door, or "far" at the spawn farthest from it (playtest
## round 4: a tester spent two minutes finding the door).


func _deploy(m: TacMap) -> Dictionary:
	for e in m.entrances:
		if e.kind == "deploy":
			return e
	return {}


## Walking squares from the deploy zone's first square to the step outside the main door (-1: none).
func _walk_to_door(m: TacMap) -> int:
	var d := _deploy(m)
	var door := m.main_entrance()
	if d.is_empty() or door.is_empty():
		return -1
	var nav := Nav.new(m)
	var field: Dictionary = nav.distance_field([Vector3i(door.pos.x, door.pos.y, m.street)], {}, 4000)
	return int(field.get(Vector3i(d.pos.x, d.pos.y, m.street), -1))


func _valid(m: TacMap, label: String) -> void:
	var d := _deploy(m)
	assert_false(d.is_empty(), "%s: a deploy zone" % label)
	if d.is_empty():
		return
	var cells: Array = d.cells
	assert_eq(cells.size(), SceneGen.DEPLOY_SIZE, "%s: room for the crew" % label)
	var reach := m.reachable(Vector3i(d.pos.x, d.pos.y, m.street))
	var door := m.main_entrance()
	for v in cells:
		assert_true(m.walkable(m.street, v), "%s: %s walkable" % [label, v])
		assert_eq(m.t(m.street, v.x, v.y), TacMap.T.OUTSIDE, "%s: %s outdoors, not in a building" % [label, v])
	if not door.is_empty():
		assert_true(reach.has(Vector3i(door.pos.x, door.pos.y, m.street)), "%s: the door is reachable from the zone" % label)


func test_every_scene_says_near_or_far() -> void:
	for id in SceneGen.scene_types():
		var p: Dictionary = RulesDB.gen("scenes.json")[id].get("params", {})
		assert_true(String(p.get("deploy", "")) in ["near", "far"], "%s has a deploy setting" % id)


## Walking squares from the deploy zone's first square to the way in it names (entry): the main
## door (front), the target's nearest other street door (side) or its fire escape's foot.
func _walk_to_way_in(m: TacMap) -> int:
	var d := _deploy(m)
	var entry := String(d.get("entry", "front"))
	if entry == "front":
		return _walk_to_door(m)
	var tsid := -1
	for st in m.structures:
		if st.target:
			tsid = int(st.id)
	var goals := []
	if entry == "side":
		for e in m.entrances:
			if e.kind == "door" and not e.main and int(e.get("structure", -2)) == tsid:
				goals.append(Vector3i(e.pos.x, e.pos.y, m.street))
	else:
		for cn in m.connectors:
			if String(cn.type) == "ladder" and int(cn.get("structure", -2)) == tsid:
				goals.append(Vector3i(cn.a.x, cn.a.y, m.street))
	if goals.is_empty():
		return -1
	var field: Dictionary = Nav.new(m).distance_field(goals, {}, 4000)
	return int(field.get(Vector3i(d.pos.x, d.pos.y, m.street), -1))


func test_near_scenes_start_across_the_street_from_the_door() -> void:
	for scene in ["lone_building", "skirmish", "street_block", "megablock", "arcology"]:
		for s in [3, 8, 21]:
			var m := SceneGen.generate(s, scene, {"security": 2})
			var label := "%s seed %d (%s)" % [scene, s, _deploy(m).get("entry", "")]
			_valid(m, label)
			assert_true(bool(_deploy(m).get("near", false)), "%s: deployed near" % label)
			var w := _walk_to_way_in(m)
			assert_true(w >= 0 and w <= SceneGen.DEPLOY_NEAR[2] + 2, "%s: %d squares' walk to the way in" % [label, w])


## Several ways in (w1 plots): a lone building's crew starts across the street from the front door,
## by a side or back door, or at the foot of the fire escape to the roof, which then has a way down.
func test_lone_buildings_have_several_ways_in() -> void:
	var seen := {}
	for s in 40:
		var m := SceneGen.generate(600 + s, "lone_building", {"security": 1 + s % 3, "site": ["clinic", "corp_office", "shop", "warehouse", "bar"][s % 5]})
		var d := _deploy(m)
		var entry := String(d.get("entry", ""))
		seen[entry] = int(seen.get(entry, 0)) + 1
		var label := "seed %d (%s)" % [600 + s, entry]
		_valid(m, label)
		var w := _walk_to_way_in(m)
		var lim: int = SceneGen.DEPLOY_LADDER[2] if entry == "fire_escape" else SceneGen.DEPLOY_NEAR[2]
		assert_true(w >= 0 and w <= lim + 2, "%s: %d squares' walk to the way in" % [label, w])
		if entry == "fire_escape":   # the roof it climbs to has a hatch down into the building
			var roof := -1
			for st in m.structures:
				if st.target:
					roof = m.street + int(st.floors)
			assert_true(m.verticals.any(func(v): return v.type == "stairs" and int(v.get("structure", -1)) == 0 and int(v.to_floor) == roof), "%s: stairs down from the roof" % label)
	for k in ["front", "side", "fire_escape"]:
		assert_true(int(seen.get(k, 0)) >= 3, "the %s way in comes up (%s)" % [k, seen])


## The way out (SceneGen._exit_zone, GigSetup.apply_exit): on about half of lone buildings the
## extraction is another street exit, a real walk from the deploy zone, with room for the crew.
func test_extraction_is_sometimes_another_exit() -> void:
	var moved := 0
	var n := 0
	var dice := Dice.new(5)
	for s in 24:
		var m := SceneGen.generate(700 + s, "lone_building", {"security": 1, "site": ["clinic", "club", "apartments"][s % 3]})
		n += 1
		var ex := SceneGen.extract_cells(m)
		var dep := SceneGen.deploy_cells(m)
		if ex == dep:
			continue
		moved += 1
		var label := "seed %d" % (700 + s)
		assert_eq(ex.size(), SceneGen.DEPLOY_SIZE, "%s: room for the crew at the exit" % label)
		var field: Dictionary = Nav.new(m).distance_field([dep[0]], {}, 4000)
		for v in ex:
			assert_true(m.walkable(v.z, Vector2i(v.x, v.y)) and m.t(v.z, v.x, v.y) == TacMap.T.OUTSIDE, "%s: %s open ground" % [label, v])
			assert_true(int(field.get(v, -1)) >= SceneGen.EXIT_MIN_WALK - 3, "%s: %s a walk from the start" % [label, v])
		if moved <= 3:   # the Encounter's extraction zone follows (not an escort's: its client meets the crew at the start)
			var crew: Array[Combatant] = [Recruit.generate(dice, "solo", "edgerunner", "Vex")]
			var e := Encounter.setup(m, Dice.new(s), crew, "snatch")
			var goals := e.obj.goal_cells()
			var out := Objective.nearest_walk(e.nav.distance_field(ex, {}, 4000), goals, m.street)
			var back := Objective.nearest_walk(e.nav.distance_field(e.extract_cells.keys(), {}, 4000), goals, m.street)
			GigSetup.apply_exit(e, m)
			if out > Objective.WALK_CAP and out > back:   # past the walking cap from the package: the way in stays the way out
				assert_true(dep.all(func(v): return e.extract_cells.has(v)), "%s: kept the deploy zone (%d squares to the exit)" % [label, out])
			else:
				assert_eq(e.extract_cells.size(), ex.size(), "%s: the gig's extraction zone" % label)
				assert_true(ex.all(func(v): return e.extract_cells.has(v)), "%s: is the exit" % label)
			var crew2: Array[Combatant] = [Recruit.generate(dice, "solo", "edgerunner", "Vex")]
			var e2 := Encounter.setup(m, Dice.new(s), crew2, "escort")
			GigSetup.apply_exit(e2, m)
			assert_true(dep.all(func(v): return e2.extract_cells.has(v)), "%s: an escort leaves the way it came" % label)
	assert_true(moved * 4 >= n and moved * 4 <= n * 3, "about half the extractions move (%d of %d)" % [moved, n])


func test_near_neighbourhood_and_set_piece() -> void:
	var m := SceneGen.generate(5, "neighborhood", {"security": 2, "profile": "mixed_residential"})
	_valid(m, "neighbourhood")
	assert_true(bool(_deploy(m).get("near", false)), "a city neighbourhood starts near")
	var sp := SceneGen.generate(4, "lone_building", {"setpiece": "totentanz"})
	_valid(sp, "totentanz")
	assert_true(bool(_deploy(sp).get("near", false)), "a plot set piece starts near")


func test_far_scenes_keep_the_long_approach() -> void:
	for scene in ["badlands", "warzone", "corp_campus"]:
		var m := SceneGen.generate(6, scene, {"security": 2})
		_valid(m, scene)
		assert_false(bool(_deploy(m).get("near", false)), "%s deploys far" % scene)
	var mx := SceneGen.generate(6, "lone_building", {"setpiece": "maxtac_hq"})
	assert_false(bool(_deploy(mx).get("near", false)), "a large compound set piece deploys far")


func test_the_caller_can_override_the_scene() -> void:
	var near := SceneGen.generate(9, "lone_building", {"security": 1, "deploy": "near"})   # set: the front door
	var far := SceneGen.generate(9, "lone_building", {"security": 1, "deploy": "far"})
	assert_true(bool(_deploy(near).get("near", false)))
	assert_false(bool(_deploy(far).get("near", false)))
	assert_true(_walk_to_door(near) < _walk_to_door(far), "near is nearer (%d vs %d)" % [_walk_to_door(near), _walk_to_door(far)])


func test_a_near_start_is_not_already_spotted() -> void:
	var dice := Dice.new(3)
	var spotted := 0
	var n := 0
	for scene in ["lone_building", "street_block", "megablock"]:
		for s in [2, 7, 13, 31]:
			var m := SceneGen.generate(s, scene, {"security": 2})
			var crew: Array[Combatant] = [Recruit.generate(dice, "solo", "edgerunner", "Vex"), Recruit.generate(dice, "netrunner", "edgerunner", "Patch")]
			var e := Encounter.setup(m, Dice.new(s), crew, "data")
			n += 1
			if e.alarm > 0 or e.units.any(func(u): return e.is_guard(u) and u.alerted):
				spotted += 1
	assert_true(spotted * 4 <= n, "at most a quarter of near starts begin with the guards alerted (%d of %d)" % [spotted, n])


## No NET access point within jack-in reach (SceneGen.AP_CLEAR_M, no wall between) of a deploy
## square or a crew start square (owner: a corp office crew deployed on a junction box and jacked
## in on turn 1). [scene, overrides, seed, security]: maps the generator survey caught (a junction
## box on the deploy zone; Totentanz's plaza camera beside it), and two that were always clear.
const AP_CASES := [["lone_building", {"site": "corp_office"}, 11, 2], ["lone_building", {"site": "gang_hideout"}, 1, 2],
	["lone_building", {"site": "ship"}, 1, 2], ["neighborhood", {"profile": "market_streets"}, 1, 2],
	["neighborhood", {"profile": "pacifica"}, 2, 3], ["lone_building", {"setpiece": "totentanz"}, 2, 3],
	["lone_building", {"setpiece": "totentanz"}, 1, 2], ["skirmish", {}, 3, 2], ["street_block", {}, 3, 2]]


func test_no_access_point_in_reach_of_the_start() -> void:
	var dice := Dice.new(4)
	var n := 0
	for cs in AP_CASES:
		var o: Dictionary = (cs[1] as Dictionary).duplicate()
		o["security"] = int(cs[3])
		var m := SceneGen.generate(int(cs[2]), String(cs[0]), o)
		var label := "%s %s seed %d" % [cs[0], cs[1], cs[2]]
		assert_eq(SceneGen.deploy_ap_clashes(m), [], "%s: deploy squares in jack-in reach of an access point" % label)
		var crew: Array[Combatant] = [Recruit.generate(dice, "netrunner", "edgerunner", "Patch"), Recruit.generate(dice, "solo", "edgerunner", "Vex")]
		var e := Encounter.setup(m, Dice.new(int(cs[2])), crew, "data")
		var los := Los.new(m)
		var aps := SceneGen.access_point_cells(m)
		n += aps.size()
		for u in e.units.filter(func(x): return x.team == Encounter.CREW):
			assert_eq(e.jack_points(u), [], "%s: %s can jack in from the start" % [label, u.c.display_name])
			assert_false(SceneGen.any_jack_reach(los, [u.pos], aps), "%s: %s starts within %d m of an access point" % [label, u.c.display_name, SceneGen.AP_CLEAR_M])
	assert_true(n > 0, "the sweep met some access points")
