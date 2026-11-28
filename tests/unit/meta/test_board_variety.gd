extends TestCase
## Wave 1 board variety: places get their own kind of map (World.location routes and pins), boards
## mix map types, recent places weigh less, offers carry their own hour (Campaign.offer_hour), and
## a famous place is offered about once a week whatever the crew's name (Campaign._famous_offer).

const PROFILES := ["corporate_center", "executive_zone", "market_streets", "mixed_residential", "combat_zone",
	"hot_zone", "burning_zone", "industrial", "pacifica"]


## Offerable locations (a job can be had there) and how each is played.
func _offerable() -> Dictionary:
	var out := {}
	for id in World.locations():
		if not Campaign.offered_at(String(id)):
			continue
		var l := World.location(String(id))
		if Campaign.kinds_at(l).is_empty():
			continue
		out[String(id)] = l
	return out


func test_routes_are_stable_and_name_real_places() -> void:
	var profiles: Dictionary = RulesDB.gen("districts.json")
	for id in World.locations():
		var a := World.location(String(id))
		assert_eq(a, World.location(String(id)), "%s: always played the same way" % id)
		if a.has("profile"):
			assert_true(profiles.has(String(a.profile)), "%s: profile %s" % [id, a.profile])
		if a.has("scene"):
			assert_true(SceneGen.scene_types().has(String(a.scene)), "%s: scene %s" % [id, a.scene])
	for id in (RulesDB.world("locations.json").get("pins", {}) as Dictionary):
		if String(id).begins_with("_"):
			continue
		assert_true(World.locations().has(String(id)), "pin %s: a real place" % id)
		assert_eq(String(World.location(String(id)).scene), String(RulesDB.world("locations.json").pins[id].scene), "pin %s wins" % id)


func test_types_go_to_fitting_maps() -> void:
	for id in World.locations():
		var l := World.location(String(id))
		if RulesDB.world("locations.json").pins.has(id) or l.has("setpiece"):
			continue
		var scene := String(Campaign._place_of(l).scene)
		var prof := String(World.district(String(l.district)).get("profile", ""))
		match String(l.type):
			"bar", "restaurant", "shop", "gun_shop", "chop_shop":
				assert_true(scene in ["lone_building", "street_block"] or (prof == "pacifica" and scene == "neighborhood"), "%s: a %s on its street (%s)" % [id, l.type, scene])
				if scene == "street_block":
					assert_eq(String(l.profile), prof, "%s: its district's own streets" % id)
			"medical", "police":
				if scene == "neighborhood":
					assert_true(String(l.profile) in ["corporate_center", "mixed_residential", "combat_zone", "pacifica"], "%s: %s" % [id, l.profile])
					assert_eq(String(l.site), "clinic" if String(l.type) == "medical" else "ncpd_precinct", "%s: still the clinic or precinct" % id)
			"housing":
				assert_true(scene in ["lone_building", "megablock", "neighborhood"], "%s: %s" % [id, scene])
			"factory", "warehouse":
				assert_true(scene == "lone_building" or String(l.get("profile", "")) in ["industrial", "pacifica"], "%s: %s" % [id, l.get("profile", "")])
			"ruin":
				assert_true(scene in ["neighborhood", "warzone"], "%s: %s" % [id, scene])
				if prof == "hot_zone":
					assert_true(String(l.get("profile", "")) in ["hot_zone", "combat_zone"], "%s: the Hot Zone's ruins" % id)
	# Each mapping is used somewhere.
	var seen := {}
	for id in World.locations():
		var l := World.location(String(id))
		seen["%s>%s" % [l.type, Campaign.played_scene(Campaign._place_of(l))]] = true
	for k in ["bar>street_block", "shop>street_block", "restaurant>street_block", "medical>neighborhood", "police>neighborhood",
			"housing>megablock", "factory>neighborhood", "ruin>warzone", "ruin>neighborhood", "villa>neighborhood", "corp_hq>arcology"]:
		assert_true(seen.has(k), "some %s" % k)


func test_every_scene_and_profile_is_reachable_from_real_places() -> void:
	var scenes := {}
	var profs := {}
	for id in _offerable():
		var l: Dictionary = _offerable()[id] if false else World.location(String(id))
		var p := Campaign._place_of(l)
		var sc := Campaign.played_scene(p)
		scenes[sc] = int(scenes.get(sc, 0)) + 1
		if String(p.profile) != "":
			profs[String(p.profile)] = true
		if sc == "warzone":
			profs["burning_zone"] = true   # the warzone plays the Burning Combat Zone's streets
	for sc in ["lone_building", "street_block", "neighborhood", "megablock", "shipyard", "badlands", "rail_yard",
			"corp_campus", "undercity", "arcology", "warzone"]:
		assert_true(scenes.has(sc), "a real place plays as %s (%s)" % [sc, scenes])
	for pr in PROFILES:
		assert_true(profs.has(pr), "a real place stands in the %s streets" % pr)
	var n := 0
	for sc in scenes:
		n += int(scenes[sc])
	assert_true(float(scenes.lone_building) / n < 0.5, "lone buildings are no longer most places: %s" % scenes)


func test_boards_mix_map_types_and_hours() -> void:
	var c := Campaign.new_game(31)
	var bands := {}
	var scenes := {}
	var n := 0
	for i in 40:
		var here := {}
		for b in c.board:
			here[Campaign.played_scene(b)] = true
			scenes[Campaign.played_scene(b)] = true
			assert_true(b.has("hour") and int(b.hour) >= 0 and int(b.hour) <= 23, "every offer has its hour")
			var band := Daylight.band(int(b.hour), String(b.get("sky", "")))
			bands[band] = int(bands.get(band, 0)) + 1
			n += 1
		assert_true(here.size() >= 2, "board %d offers at least two kinds of map: %s" % [i, str(here.keys())])
		c.rest(1)
	assert_true(scenes.size() >= 5, "many kinds of map over the weeks: %s" % str(scenes.keys()))
	for b in Daylight.BANDS:
		assert_true(bands.has(b), "some offers at %s: %s" % [b, bands])
	for b in ["after_midnight", "day", "night"]:
		assert_between(float(bands.get(b, 0)) / n, 0.15, 0.5, "%s share %s" % [b, bands])
	for b in ["dawn", "dusk"]:
		assert_between(float(bands.get(b, 0)) / n, 0.01, 0.15, "%s share %s" % [b, bands])


func test_hours_lean_by_job_and_place() -> void:
	var c := Campaign.new_game(5)
	var club := {"day": 0, "rest": 0}
	var school := {"day": 0, "rest": 0}
	for i in 400:
		var hc := c.offer_hour({"kind": "data_theft", "location": "watson_development_24"})   # a bar
		club["day" if SceneEvent.time_of(hc * 60) == "day" else "rest"] += 1
		var hs := c.offer_hour({"kind": "escort", "location": _first_of_type("school")})
		school["day" if SceneEvent.time_of(hs * 60) == "day" else "rest"] += 1
	assert_true(club.day < school.day, "a quiet job at a bar is rarely by day; an escort from a school often is: %s %s" % [club, school])


func _first_of_type(t: String) -> String:
	for id in World.locations():
		if String(World.locations()[id].type) == t:
			return String(id)
	return ""


func test_a_famous_place_about_once_a_week_at_the_crews_level() -> void:
	var c := Campaign.new_game(12)
	var days := {}
	for i in 70:
		for b in c.board:
			if b.get("famous", false):
				days[c.day] = b
				var l := World.location(String(b.location))
				assert_true(l.has("setpiece") or String(l.get("scene", "")) == "corp_campus", "%s: a famous place" % b.location)
				assert_eq(int(b.security), 1, "a crew nobody knows gets the posts it can take on")
				assert_false(SecurityCode.normalise(b.security_code).is_empty(), "the place keeps its own code")
		c.rest(1)
	assert_between(float(days.size()), 7.0, 12.0, "about once a week over ten weeks: on days %s" % str(days.keys()))
	var keys := days.keys()
	keys.sort()
	for j in range(1, keys.size()):
		assert_between(float(int(keys[j]) - int(keys[j - 1])), 6.0, 8.0, "a week or so apart")


func test_famous_level_follows_reputation_but_not_above_the_place() -> void:
	var g := RulesDB.gen("gigs.json")
	assert_eq(Campaign.crew_level(g, 0), 1)
	assert_eq(Campaign.crew_level(g, 2), 2)
	assert_eq(Campaign.crew_level(g, 5), 3)
	var c := Campaign.new_game(3)
	for m in c.crew:
		m.reputation = 2
	c.famous_due = c.day
	c.refresh_board()
	var f: Array = c.board.filter(func(b): return b.get("famous", false))
	assert_eq(f.size(), 1, "the famous job is on the board")
	assert_true(int(f[0].security) <= 2, "Reputation 2 reaches level 2 posts")
	assert_true(int(f[0].pay) > int(g.pay[str(int(f[0].security))]), "it pays over the level's rate")
	assert_true(c.famous_due > c.day + 5, "the next is a week off")


func test_recent_places_districts_and_maps_weigh_less() -> void:
	var c := Campaign.new_game(9)
	assert_eq(c.recent_weight("kabuki_19", "kabuki", "arcology"), 1.0)
	c.recent.append({"location": "kabuki_19", "district": "kabuki", "scene": "arcology"})
	assert_true(c.recent_weight("kabuki_19", "kabuki", "arcology") < 0.05, "the same place, district and map")
	assert_eq(c.recent_weight("kabuki_5", "kabuki", "lone_building"), 0.5, "the same district")
	assert_eq(c.recent_weight("the_glen_1", "the_glen", "arcology"), 0.5, "the same map")


func test_a_place_hosting_every_kind_is_no_likelier_than_others() -> void:
	var raw: Dictionary = World.locations()["watson_development_14"]
	assert_true(Campaign.kinds_count("watson_development_14", raw) >= 6, "the megabuilding hosts many kinds")
	var c := Campaign.new_game(21)
	var by := {}
	var picks := 0
	for i in 60:
		for kind in Campaign.OBJECTIVES:
			var lid := c._pick_location(String(kind), 2, 3, {})
			picks += 1
			by[lid] = int(by.get(lid, 0)) + 1
	var top: Array = by.keys()
	top.sort_custom(func(a, b): return int(by[a]) > int(by[b]))
	var share := float(by.get("watson_development_14", 0)) / picks
	assert_true(share < 0.025, "one place isn't every job's: %.3f; top %s" % [share, str(top.slice(0, 6).map(func(x): return "%s %d" % [x, by[x]]))])

func test_played_gigs_are_remembered() -> void:
	var c := Campaign.new_game(4)
	for i in 8:
		c._remember({"location": "kabuki_%d" % i, "district": "kabuki", "scene": "lone_building"})
	assert_eq(c.recent.size(), int(RulesDB.gen("gigs.json").recent.keep), "only the last few")
	assert_eq(String(c.recent[-1].location), "kabuki_7")
	c._remember({"dev": true, "location": "x"})
	assert_eq(String(c.recent[-1].location), "kabuki_7", "a dev gig isn't remembered")
