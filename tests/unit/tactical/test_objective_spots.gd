extends TestCase
## Objective spots (ObjectiveSpots, data/gen/objectives.json `_spots`): every spot type an
## objective draws lands where its definition says, on a square the crew can walk to from the
## deploy zone without opening a lock, across many seeds and sites; a moving mark walks its round
## with the bodyguards at heel; Intel Moves (Twist unexpected_detour) moves the objective to a fair
## new spot and tells the view where.

const SITES := ["corp_office", "warehouse", "clinic", "gang_hideout", "apartments", "factory", "club", "hotel"]
const MORE_SITES := ["ncpd_precinct", "data_center", "corp_office", "bank", "hotel", "corp_hq", "warehouse", "clinic", "gang_hideout", "apartments", "factory", "club"]
## [kind, spot, need]: every spot type, under each kind that draws it.
const CASES := [
	["snatch", "back_room"], ["snatch", "loading"], ["snatch", "basement"], ["snatch", "lot"], ["snatch", "vehicle"],
	["snatch", "upstairs"], ["snatch", "server"],
	["assassinate", "lobby"], ["assassinate", "roof"], ["assassinate", "vehicle"], ["assassinate", "patrol"],
	["rescue", "basement"], ["rescue", "cell"], ["rescue", "back_room"],
	["sabotage", "lot"], ["sabotage", "vehicle"], ["sabotage", "roof"], ["sabotage", "server"],
	["plant", "server"], ["plant", "lobby"],
	["data", "server"], ["data", "lobby"], ["data", "back_room"],
	["deliver", "loading"], ["deliver", "lot"],
]
const MACHINES := ["sabotage", "plant"]


func _crew(dice: Dice) -> Array[Combatant]:
	var crew: Array[Combatant] = [Recruit.generate(dice, "solo", "edgerunner", "Vex"), Recruit.generate(dice, "netrunner", "edgerunner", "Patch")]
	return crew


func _enc(seed: int, site: String, kind: String, opts: Dictionary, sec := 2) -> Encounter:
	var m := SceneGen.generate(seed, "lone_building", {"security": sec, "site": site})
	var dice := Dice.new(seed + 1)
	var o := {"faction": "security", "spots": true}
	o.merge(opts, true)
	return Encounter.setup(m, dice, _crew(dice), kind, o)


func _target(e: Encounter) -> int:
	for st in e.m.structures:
		if st.target:
			return int(st.id)
	return -1


## The objective's square for the checks: the thing itself.
func _cell(e: Encounter) -> Vector3i:
	var k := String(e.objective.kind)
	match k:
		"rescue":
			return e.units[int(e.objective.captive)].pos
		"assassinate":
			return e.units[int(e.objective.target)].pos
		"deliver":
			return e.objective.drop
	return e.obj.focus_cell()


func _reach(e: Encounter) -> Dictionary:
	return e.nav.distance_field(e.extract_cells.keys(), {}, 4000)


## Reachable: on the field, or (a machine, a car, a terminal) beside a square on it.
func _reachable(e: Encounter, v: Vector3i, field: Dictionary) -> bool:
	if field.has(v):
		return true
	for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		if field.has(Vector3i(v.x + dd.x, v.y + dd.y, v.z)):
			return true
	return false


func _fits(e: Encounter, spot: String, v: Vector3i, kind: String) -> String:
	var m := e.m
	var l := m.label(v.z, v.x, v.y)
	var rk := String(m.rooms[l].kind) if l >= 0 else ""
	var def: Dictionary = ObjectiveSpots.defs()[spot]
	match String(def.get("where", "target")):
		"target":
			if l < 0 or int(m.rooms[l].structure) != _target(e):
				return "not in the target building"
		"outside":
			if v.z != m.street or (l >= 0 and not bool(m.rooms[l].get("outdoor", false))):
				return "not out in the open at street level (%s)" % rk
	if def.has("kinds") and not (rk in (def.kinds as Array)):
		return "room %s not one of %s" % [rk, def.kinds]
	if def.has("zones") and not (int(m.rooms[l].zone) in (def.zones as Array).map(func(z): return int(z))):
		return "zone %d" % int(m.rooms[l].zone)
	match String(def.get("floor", "")):
		"below":
			if v.z >= m.street:
				return "not below the street"
		"above":
			if v.z <= m.street:
				return "not above the street"
		"street":
			if v.z != m.street:
				return "not at street level"
	if spot == "vehicle":
		var car := v if m.has_cover_at(v.z, Vector2i(v.x, v.y)) and String(m.cover_at(v.z, Vector2i(v.x, v.y)).kind) == "car" else ObjectiveSpots.cover_beside(m, v, ["car"])
		if car.x < 0:
			return "no car there"
	return ""


func test_every_spot_type_lands_where_it_says_and_is_reachable() -> void:
	var hits := {}
	for cs in CASES:
		var kind := String(cs[0])
		var spot := String(cs[1])
		var n := 0
		var tries := 0
		for site in MORE_SITES:
			for s in [3, 17, 41, 59]:
				if n >= 2 or tries >= 20:
					break
				tries += 1
				var e := _enc(s * 37 + 5, site, kind, {"spot": spot})
				if String(e.objective.get("spot", "")) != spot:
					continue   # this map has no such spot: it fell back (tested below)
				var v := _cell(e)
				var field := _reach(e)
				var why := _fits(e, spot, v, kind)
				assert_eq(why, "", "%s/%s on %s seed %d: %s" % [kind, spot, site, s, v])
				assert_true(_reachable(e, v, field), "%s/%s on %s seed %d: reachable without a lock (%s)" % [kind, spot, site, s, v])
				var mw := int((ObjectiveSpots.defs()[spot] as Dictionary).get("min_walk", ObjectiveSpots.DEFAULT_MIN_WALK))
				var d := int(field.get(v, -1))
				if d < 0:
					for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						d = maxi(d, int(field.get(Vector3i(v.x + dd.x, v.y + dd.y, v.z), -1)))
				assert_true(d >= mw - 1, "%s/%s: a real walk from the deploy zone (%d squares)" % [kind, spot, d])
				if kind in MACHINES:
					var open := 0
					for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						if field.has(Vector3i(v.x + dd.x, v.y + dd.y, v.z)):
							open += 1
					assert_true(open >= 1, "%s/%s: the machine can be walked up to" % [kind, spot])
				n += 1
		hits[kind + "/" + spot] = n
	for k in hits:
		assert_true(int(hits[k]) >= 1, "%s: drawn on at least one map of the sample" % k)


func test_a_machine_never_closes_a_way_through() -> void:
	for site in ["corp_office", "warehouse", "clinic", "factory"]:
		for s in [5, 9, 23]:
			var m := SceneGen.generate(s * 11, "lone_building", {"security": 2, "site": site})
			var dice := Dice.new(s)
			var e0 := Encounter.setup(SceneGen.generate(s * 11, "lone_building", {"security": 2, "site": site}), dice, _crew(dice), "eliminate", {"faction": "security"})
			var before := _reach(e0).size()
			var d2 := Dice.new(s)
			var e := Encounter.setup(m, d2, _crew(d2), "sabotage", {"faction": "security", "spots": true})
			var after := _reach(e).size()
			assert_true(after >= before - 2, "%s seed %d: the machine (%s) cuts nothing off (%d -> %d)" % [site, s, e.objective.spot, before, after])


func test_spots_vary_and_the_old_secure_room_is_one_of_them() -> void:
	var seen := {}
	for site in SITES:
		for s in [2, 13, 29]:
			var e := _enc(s * 53 + 1, site, "snatch", {})
			seen[String(e.objective.spot)] = true
	assert_true(seen.size() >= 4, "snatch draws several spot types: %s" % [seen.keys()])
	var off := _enc(91, "corp_office", "snatch", {"spots": false})
	assert_eq(String(off.objective.spot), "secure", "without spots (tests, tools) it is the most secure room, as before")
	assert_eq(off.objective.cell, off.secure_cell(_target(off), Vector2i(off.extract_cells.keys()[0].x, off.extract_cells.keys()[0].y), "package"))


func test_the_draw_is_its_own_and_repeats() -> void:
	var a := _enc(77, "warehouse", "rescue", {})
	var b := _enc(77, "warehouse", "rescue", {})
	assert_eq(String(a.objective.spot), String(b.objective.spot), "the same map, the same spot")
	assert_eq(a.units[int(a.objective.captive)].pos, b.units[int(b.objective.captive)].pos)


func test_set_pieces_keep_their_authored_anchors() -> void:
	var m := SceneGen.generate(5, "lone_building", {"setpiece": "the_estates"})
	var dice := Dice.new(6)
	var e := Encounter.setup(m, dice, _crew(dice), "snatch", {"spots": true})
	assert_eq(String(e.objective.spot), "secure", "a set piece's anchors place it")


func test_a_moving_mark_walks_its_round_with_the_bodyguards_at_heel() -> void:
	var found := false
	for site in SITES:
		for s in [4, 8, 15]:
			var e := _enc(s * 19 + 3, site, "assassinate", {"spot": "patrol"}, 1)
			if String(e.objective.spot) != "patrol":
				continue
			var vip: Dictionary = e.units[int(e.objective.target)]
			assert_true(vip.has("patrol") and (vip.patrol as Array).size() >= 2, "%s: the mark has a route" % site)
			for wp in vip.patrol:
				assert_eq(wp.z, vip.pos.z, "the round stays on their floor")
				assert_false(e._keys(func(): return e.nav.path(vip.pos, wp, {})).is_empty() and wp != vip.pos, "every stop is walkable")
			var start: Vector3i = vip.pos
			var guards := e.units.filter(func(u): return u.get("bodyguard", false))
			for u in guards:
				assert_eq(int(u.get("follow", -1)), int(vip.id), "a bodyguard follows the mark")
			var moved := false
			for r in 8:
				e.patrol_step()
				if vip.alerted:
					break
				moved = moved or vip.pos != start
			assert_true(moved or vip.alerted, "%s: the mark walks" % site)
			if not vip.alerted:
				for u in guards:
					assert_true(Vector2(u.pos.x - vip.pos.x, u.pos.y - vip.pos.y).length() <= 6.0 or u.pos.z != vip.pos.z, "the bodyguards keep up (%s vs %s)" % [u.pos, vip.pos])
			assert_true(String(e.obj.marks(true)[0].label).ends_with("ON THE MOVE") or e.obj._in_sight(vip), "the marker says they're on the move")
			found = true
			break
		if found:
			break
	assert_true(found, "a moving mark on one of the sample maps")


func test_the_data_can_sit_on_a_terminal_of_its_own() -> void:
	var found := false
	for site in ["corp_office", "data_center", "ncpd_precinct", "bank", "clinic", "warehouse"]:
		for s in [3, 11]:
			var e := _enc(s * 7 + 2, site, "data", {"spot": ["server", "back_room", "lobby"][s % 3]})
			if int(e.objective.get("terminal", -1)) < 0:
				continue
			var a: NetArchitecture = e.m.architectures[int(e.objective.structure)]
			var dev: Dictionary = e.m.devices[int(e.objective.terminal)]
			assert_true(a.access_points.any(func(ap): return int(ap.device) == int(dev.id)), "the terminal is an access point")
			var ap: Dictionary = a.access_points.filter(func(x): return int(x.device) == int(dev.id))[0]
			var fnode: Dictionary = a.nodes[int(e.objective.node)]
			assert_eq(int(a.nodes[int(ap.entry_node)].subnet), int(fnode.subnet), "jacking in there puts you on the File's subnet")
			assert_true(_reachable(e, Vector3i(dev.pos.x, dev.pos.y, int(dev.floor)), _reach(e)), "the terminal is reachable")
			var mk: Array = e.obj.marks(true)
			assert_eq(String(mk[0].label), "★ DATA TERMINAL", "the marker points at it")
			found = true
	assert_true(found, "a data terminal on the sample maps")
	var plain := _enc(31, "corp_office", "data", {"spot": "net"})
	assert_eq(int(plain.objective.get("terminal", -1)), -1, "the net spot keeps the plain NET")


func _detour(e: Encounter) -> void:
	e.twist = Twist.make(Dice.new(3), Twist.row("unexpected_detour"), -1, "round1")
	e.twist["sprung"] = false
	Twist.spring(e)


func test_intel_moves_shifts_the_objective_fairly_and_says_where() -> void:
	assert_true(Twist.enabled(Twist.row("unexpected_detour")), "Intel Moves plays now")
	for kind in ["snatch", "rescue", "deliver", "assassinate"]:
		var ok := 0
		for s in [6, 14, 22, 37]:
			var e := _enc(s * 13 + 5, ["corp_office", "warehouse", "clinic", "apartments"][s % 4], kind, {}, 1)
			var before: Vector3i = _cell(e) if kind != "assassinate" else e.objective.intel
			e.events.clear()
			_detour(e)
			if not ("objective" in (e.twist.applied as Array)):
				continue
			var after: Vector3i = _cell(e) if kind != "assassinate" else e.objective.intel
			assert_true(after != before, "%s: it moved (%s -> %s)" % [kind, before, after])
			var walk: Dictionary = e.nav.distance_field([before], {}, 4000)
			assert_true(int(walk.get(after, 9999)) >= 8, "%s: well away from where it was (%d squares)" % [kind, int(walk.get(after, 9999))])
			assert_true(_reachable(e, after, _reach(e)), "%s: the new spot is reachable" % kind)
			var tw: Array = e.events.filter(func(x): return String(x.type) == "twist")
			assert_eq(tw.size(), 1)
			assert_eq(tw[0].cells, [after], "%s: the view's marker and camera go to the new spot" % kind)
			assert_true(String(tw[0].text).begins_with("New word:"), "%s: the callout says where: %s" % [kind, tw[0].text])
			if kind == "rescue":
				assert_true(e.events.any(func(x): return String(x.type) == "move" and int(x.unit) == int(e.objective.captive)), "the captive is walked there")
			if kind == "assassinate":
				assert_eq(str(e.obj.marks(true)[0].get("cell")), str(after), "the mark marker jumps to the word")
			ok += 1
		assert_true(ok >= 2, "%s: Intel Moves moved it on most maps (%d)" % [kind, ok])


func test_intel_moves_leaves_a_taken_prize_alone() -> void:
	var e := _enc(44, "warehouse", "snatch", {})
	e.objective.carrier = 0
	_detour(e)
	assert_true("objective" in (e.twist.skipped as Array), "a package in the crew's hands doesn't move")
	assert_eq(Twist.row("unexpected_detour").objectives, ["snatch", "deliver", "rescue", "assassinate"], "only the jobs with something to move")


func test_every_scene_type_places_fairly_and_mans_its_posts() -> void:
	# the board offers all of these now (not just lone buildings): spots and opposition must hold on each
	var kinds := ["snatch", "assassinate", "sabotage", "rescue"]
	var i := 0
	for sc in ["neighborhood", "street_block", "megablock", "undercity", "arcology", "warzone", "corp_campus"]:
		var kind: String = kinds[i % kinds.size()]
		i += 1
		var m := SceneGen.generate(400 + i * 31, sc, {"security": 1 + i % 3})
		var dice := Dice.new(i)
		var e := Encounter.setup(m, dice, _crew(dice), kind, {"spots": true, "opposition": true, "faction": "security"})
		var v := _cell(e)
		assert_true(v.x >= 0, "%s/%s: placed" % [sc, kind])
		assert_true(_reachable(e, v, e.nav.distance_field(e.extract_cells.keys(), {}, 6000)), "%s/%s (%s): reachable without a lock" % [sc, kind, e.objective.get("spot", "")])
		assert_true(e.opfor().size() >= 2, "%s: the opposition is on the map (%d)" % [sc, e.opfor().size()])
