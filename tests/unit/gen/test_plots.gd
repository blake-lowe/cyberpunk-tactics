extends TestCase
## Lone-building plots (PlotGen, data/gen/plots.json; variety survey w1): every site its own size,
## the street on any side, corner lots, forecourts, neighbours and yards rolled from the Solo of
## Fortune Specific Locations tables (SPM p.39-40), street furniture as cover that never blocks a
## way, and the entrance on the street.

## Sites that never stand alone on a plot (a set piece's or a scene's parts, tower bands).
const NOT_LONE := ["train", "shack", "guard_booth", "tower_corp", "tower_hotel"]
const STREET_PIECES := ["planter", "barrier", "kiosk", "bench", "dumpster", "vending", "barrel", "wreck", "boulder", "sandbags", "car"]
static var _cache: Array[TacMap] = []


func _maps() -> Array[TacMap]:
	if _cache.is_empty():
		var sites := ["clinic", "corp_office", "shop", "club", "apartments", "warehouse", "gang_hideout", "bar", "temple", "school"]
		var bands := ["corporate", "moderate", "combat_zone", "outskirts"]
		for i in 24:
			_cache.append(SceneGen.generate(3100 + i * 7, "lone_building", {"site": sites[i % sites.size()], "security": 1 + i % 3,
				"street_band": bands[i % bands.size()], "basement_storeys": 0}))
	return _cache


func _target(m: TacMap) -> Dictionary:
	for st in m.structures:
		if st.target:
			return st
	return {}


func test_every_lone_site_has_its_own_size() -> void:
	var sites := RulesDB.gen("sites.json")
	for id in sites:
		if id.begins_with("_") or id in NOT_LONE:
			continue
		var s: Dictionary = sites[id]
		assert_true(s.has("footprint") and s.has("floors"), "%s: a footprint and storeys" % id)
		if not s.has("footprint"):
			continue
		for k in ["w", "d"]:
			var r: Array = s.footprint[k]
			assert_true(int(r[0]) >= 6 and int(r[0]) <= int(r[1]) and int(r[1]) <= 40, "%s: footprint %s %s" % [id, k, r])
		assert_true(int(s.floors[0]) >= 1 and int(s.floors[0]) <= int(s.floors[1]) and int(s.floors[1]) <= 4, "%s: storeys %s" % [id, s.floors])
	# the book's and NC2045's shapes: a corner store small and low, a clinic long, a club wide
	var shop: Dictionary = sites.shop
	var office: Dictionary = sites.corp_office
	assert_true(int(shop.footprint.w[1]) * int(shop.footprint.d[1]) < int(office.footprint.w[0]) * int(office.footprint.d[0]), "a corner store is smaller than any office")
	assert_true(int(shop.floors[1]) <= 2, "and low")
	assert_true(int(sites.clinic.footprint.d[0]) > int(sites.clinic.footprint.w[1]), "a clinic runs deep")
	assert_eq(int(sites.clinic.floors[0]), 2, "on two floors")
	assert_true(int(sites.club.footprint.w[0]) > int(sites.club.footprint.d[1]), "a club is wide")
	assert_true(float(sites.club.below_grade.chance) >= 0.5, "and mostly has a basement")


func test_a_plot_builds_its_site_size_and_storeys() -> void:
	var sites := RulesDB.gen("sites.json")
	for m in _maps():
		var st := _target(m)
		var s: Dictionary = sites[String(st.site)]
		var pl: Dictionary = m.params.plot
		var r: Rect2i = st.rect
		var along_x := String(pl.front) in ["S", "N"]
		var tag := "%s seed %d" % [st.site, m.seed_value]
		assert_between(r.size.x if along_x else r.size.y, int(s.footprint.w[0]) - 2, int(s.footprint.w[1]), "%s: frontage" % tag)
		assert_between(r.size.y if along_x else r.size.x, int(s.footprint.d[0]) - 2, int(s.footprint.d[1]), "%s: depth" % tag)
		assert_between(int(st.floors), int(s.floors[0]), int(s.floors[1]), "%s: storeys" % tag)
		assert_true(m.w <= PlotGen.MAX_H and m.h <= PlotGen.MAX_H + (PlotGen.MAX_W - PlotGen.MAX_H), "%s: %dx%d within the cap" % [tag, m.w, m.h])


func test_the_tables_are_the_books() -> void:
	var d := PlotGen.db()
	var sites := RulesDB.gen("sites.json")
	assert_true(String(d._cite).contains("SPM p.39") and String(d._cite).contains("SPM p.40"), "cited")
	for band in ["corporate", "moderate", "combat_zone", "outskirts"]:
		assert_true(d.tables.has(PlotGen.table_for(band)), "%s has a table" % band)
	var sizes := {"corporate_upscale": 20, "moderate_community": 20, "street_combat_zone": 34, "outskirts": 20}
	for id in d.tables:
		var t: Dictionary = d.tables[id]
		assert_true(String(t.cite) in ["SPM p.39", "SPM p.40"], "%s: a page" % id)
		assert_eq((t.rows as Array).size(), int(sizes[id]), "%s: every row of the book's table" % id)
		var prev := 0
		for row in t.rows:
			assert_true(int(row[0]) > prev, "%s: rows in order (%s)" % [id, row[1]])
			prev = int(row[0])
			var use := String(row[2])
			assert_true(d.uses.has(use.get_slice(":", 0)), "%s: %s's use %s" % [id, row[1], use])
			if use.begins_with("building:"):
				assert_true(sites.has(use.get_slice(":", 1)), "%s: %s's site %s" % [id, row[1], use])
		assert_eq(prev, 100, "%s: runs to 100" % id)
	var rooms := RulesDB.gen("rooms.json")
	for u in d.uses:
		if String(d.uses[u].get("room", "")) != "":
			assert_true(rooms.has(String(d.uses[u].room)), "use %s: room %s in rooms.json" % [u, d.uses[u].room])
	# a roll is seeded: the same dice read the same row
	assert_eq(PlotGen.roll(Dice.new(9), "street_combat_zone"), PlotGen.roll(Dice.new(9), "street_combat_zone"))
	# every row comes up
	var dice := Dice.new(1)
	var seen := {}
	for i in 2000:
		seen[String(PlotGen.roll(dice, "street_combat_zone").name)] = true
	assert_eq(seen.size(), 34, "all 34 street rows roll")


func test_the_zone_picks_the_table() -> void:
	assert_eq(PlotGen.band_of({"street_band": "outskirts"}), "outskirts")
	assert_eq(PlotGen.band_of({"district": "outskirts"}), "outskirts", "the Outskirts district")
	assert_eq(PlotGen.band_of({}), "moderate", "no district: the street fallback")
	# two clinics, same seed, in different zones: different surroundings
	var a := SceneGen.generate(77, "lone_building", {"site": "clinic", "street_band": "corporate"})
	var b := SceneGen.generate(77, "lone_building", {"site": "clinic", "street_band": "combat_zone"})
	assert_eq(String(a.params.plot.table), "corporate_upscale")
	assert_eq(String(b.params.plot.table), "street_combat_zone")
	var na: Array = (a.params.plot.rolls as Array).map(func(r): return r.name)
	var nb: Array = (b.params.plot.rolls as Array).map(func(r): return r.name)
	assert_true(na != nb, "the rows differ (%s vs %s)" % [na, nb])


func test_plots_vary() -> void:
	var fronts := {}
	var sigs := {}
	var sizes := {}
	var corners := 0
	var neighbours := 0
	var yards := 0
	for m in _maps():
		var pl: Dictionary = m.params.plot
		fronts[pl.front] = true
		sigs[String(m.params.plot_sig) + String(pl.front)] = true
		sizes[Vector2i(m.w, m.h)] = true
		var keys: Array = [pl.slots.left.key, pl.slots.right.key]
		if keys.has("street") or keys.has("checkpoint"):
			corners += 1
		if m.structures.filter(func(s): return String(s.get("kind", "")) == "building").size() > 1:
			neighbours += 1
		if m.rooms.any(func(r): return r.get("outdoor", false) and r.cells > 0 and String(r.kind) != "roof" and int(r.get("structure", -1)) >= 0 and String(m.structures[int(r.structure)].kind) == "plot"):
			yards += 1
	assert_eq(fronts.size(), 4, "the street on every side (%s)" % [fronts.keys()])
	assert_true(sigs.size() >= 16, "layouts vary (%d of %d)" % [sigs.size(), _maps().size()])
	assert_true(sizes.size() >= 18, "map sizes vary (%d)" % sizes.size())
	assert_true(corners >= 2, "corner lots (%d)" % corners)
	assert_true(neighbours >= 6, "neighbouring buildings (%d)" % neighbours)
	assert_true(yards >= 4, "yards: parking, plazas, markets... (%d)" % yards)


func test_the_entrance_faces_the_street() -> void:
	for m in _maps():
		var pl: Dictionary = m.params.plot
		var door := m.main_entrance()
		var side := PlotGen.side_to_map(pl, "S")
		var out: Vector2i = Vector2i(door.pos) + BuildingGen.SIDES[side]
		assert_eq(m.t(0, out.x, out.y), TacMap.T.OUTSIDE, "%s seed %d: the main door opens %s onto the street" % [_target(m).site, m.seed_value, side])


func test_street_cover_never_blocks_a_way() -> void:
	var with_cover := 0
	for m in _maps():
		var tag := "%s seed %d" % [_target(m).site, m.seed_value]
		var outdoor := m.cover.filter(func(c): return int(c.floor) == m.street and m.t(c.floor, c.pos.x, c.pos.y) == TacMap.T.OUTSIDE)
		if not outdoor.is_empty():
			with_cover += 1
		for c in outdoor:
			if not String(c.kind) in STREET_PIECES:
				continue
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var v := Vector2i(c.pos.x + dx, c.pos.y + dy)
					assert_false(m.inb(v.x, v.y) and m.t(c.floor, v.x, v.y) == TacMap.T.DOOR, "%s: a %s against the door at %s" % [tag, c.kind, v])
					assert_false(m.is_connector_end(c.floor, v), "%s: a %s at the fire escape's foot" % [tag, c.kind])
		# every street door of every building, and every exit, is reachable from the start
		var dep: Dictionary = m.entrances.filter(func(e): return e.kind == "deploy")[0]
		var reach := m.reachable(Vector3i(dep.pos.x, dep.pos.y, m.street))
		for e in m.entrances:
			assert_true(reach.has(Vector3i(e.pos.x, e.pos.y, m.street)), "%s: the %s at %s reachable from the start" % [tag, e.kind, e.pos])
	assert_eq(with_cover, _maps().size(), "every plot has cover out on the street")


func test_plots_are_deterministic() -> void:
	for o in [{"site": "clinic", "street_band": "combat_zone"}, {"site": "club", "district": "kabuki"}]:
		var a := JSON.stringify(SceneGen.generate(41, "lone_building", o).to_dict())
		var b := JSON.stringify(SceneGen.generate(41, "lone_building", o).to_dict())
		assert_eq(a.sha256_text(), b.sha256_text(), "%s: the same seed, the same plot" % o)


func test_the_caller_can_fix_the_street_side() -> void:
	for f in PlotGen.FRONTS:
		var m := SceneGen.generate(5, "lone_building", {"site": "shop", "plot_front": f})
		assert_eq(String(m.params.plot.front), f)
		var door := m.main_entrance()
		var out: Vector2i = Vector2i(door.pos) + BuildingGen.SIDES[f]
		assert_eq(m.t(0, out.x, out.y), TacMap.T.OUTSIDE, "the door opens %s" % f)
	var classic := SceneGen.generate(5, "lone_building", {"site": "shop", "w": 40, "h": 32})
	assert_true(bool(classic.params.plot.get("classic", false)), "a size set by the caller keeps the classic plot")
	assert_eq(classic.w, 40)


## A place routed to a megablock or a corporate campus brings its own building type (the board's
## site); without one the scene keeps its usual target.
func test_megablock_and_campus_build_the_places_site() -> void:
	for pair in [["megablock", "clinic", "apartments"], ["corp_campus", "data_center", "corp_hq"]]:
		var m := SceneGen.generate(5, String(pair[0]), {"security": 2, "site": String(pair[1])})
		assert_eq(String(_target(m).site), String(pair[1]), "%s: the place's own %s" % [pair[0], pair[1]])
		var d := SceneGen.generate(5, String(pair[0]), {"security": 2})
		assert_eq(String(_target(d).site), String(pair[2]), "%s: its usual target without one" % pair[0])
	var odd := SceneGen.generate(5, "megablock", {"security": 2, "site": "train"})
	assert_eq(String(_target(odd).site), "apartments", "a scene part is never a place's building")


## A street block gig keeps its own scene label (theme, HUD) through GigSetup.
func test_a_street_block_gig_stays_a_street_block() -> void:
	var camp := Campaign.new_game(4)
	camp.active_gig = camp.accept_custom({"district": "kabuki", "scene": "street_block", "profile": "mixed_residential", "seed": 9})
	assert_eq(String(camp.active_gig.scene), "street_block")
	var gs := GigSetup.for_campaign(camp)
	assert_eq(String(gs.map.params.scene), "street_block", "not relabelled a neighbourhood")
