class_name HazardGen
extends RefCounted
## Terrain hazards on a built map (data/gen/hazards.json; the rules are Hazards', the look
## HazardFx's): flooded squares, fires, hot-zone radiation and toxic spills in patches, by the map's
## scene, profile, district, target site and weather, and the target building's floors with no power.
## Runs last in SceneGen.generate on its own dice from the map's seed, so a seed always gives the same
## patches and no earlier roll of the map changes. Writes TacMap.hazards and TacMap.dark_floors.

const SALT := 7000003


static func db() -> Dictionary:
	return RulesDB.gen("hazards.json")


## Place the map's hazards. `p` is the map's params (scene, profile, district, mood, ...).
static func run(m: TacMap) -> void:
	m.hazards.clear()
	m.dark_floors.clear()
	var p := m.params
	if String(p.get("tower", "")) != "" or m.is_tower():
		return   # a tower band: a corporate floor plate, no fires or floods (its own rules elsewhere)
	var dice := Dice.new(m.seed_value * 31 + SALT)
	var keys := map_keys(m)
	var blocked := _blocked(m)
	var pools := {}
	for r in db().get("rules", []):
		if not matches(r.get("when", {}), keys):
			continue
		if dice.rng.randf() >= float(r.get("chance", 1.0)):
			continue
		var where := String(r.get("where", "any"))
		if not pools.has(where):
			pools[where] = _candidates(m, where, blocked)
		var pool: Array = pools[where]
		if pool.is_empty():
			continue
		var pr: Array = r.get("patches", [1, 1])
		var sr: Array = r.get("size", [4, 8])
		var n := int(pr[0]) + dice.rng.randi_range(0, int(pr[-1]) - int(pr[0]))
		for i in n:
			var size := int(sr[0]) + dice.rng.randi_range(0, int(sr[-1]) - int(sr[0]))
			_patch(m, dice, pool, String(r.kind), size)
	_dark(m, dice, keys)


## What the `when` keys of a rule are matched against: {scene, profile (a district scene's own),
## district, dprofile (the district's profile, whatever the scene), zone (the street's band:
## corporate / moderate / combat_zone / outskirts, PlotGen.band_of), site (the target's), mood,
## basements ("yes" when the map has storeys below the street)}.
static func map_keys(m: TacMap) -> Dictionary:
	var p := m.params
	var site := String(p.get("site", ""))
	for st in m.structures:
		if st.target and String(st.get("site", "")) != "":
			site = String(st.site)
	var did := String(p.get("district", ""))
	return {"scene": String(p.get("scene", m.algorithm)), "profile": String(p.get("profile", "")) if String(p.get("scene", "")) in ["street_block", "city_district", "neighborhood", "warzone"] else "",
		"district": did, "dprofile": String(World.district(did).get("profile", "")) if did != "" else "", "zone": PlotGen.band_of(p) if did != "" else "",
		"site": site, "mood": String(p.get("mood", "")), "basements": "yes" if m.basements > 0 else "no"}


static func matches(when: Dictionary, keys: Dictionary) -> bool:
	for k in when:
		var want: Variant = when[k]
		var have := String(keys.get(k, ""))
		if want is Array:
			if not have in (want as Array):
				return false
		elif have != String(want):
			return false
	return true


## Squares no patch may touch: round the deploy zone and extraction zones, doorways, stairs, lifts,
## ladder feet, entrances, devices and guard posts (and the squares beside them).
static func _blocked(m: TacMap) -> Dictionary:
	var out := {}
	var clear := int(db().get("deploy_clear", 7))
	var near := func(c: Vector3i, r: int) -> void:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				out[Vector3i(c.x + dx, c.y + dy, c.z)] = true
	for e in m.entrances:
		var f := int(e.get("floor", m.street))
		var cells: Array = e.get("cells", [e.pos])
		var r := clear if e.kind == "deploy" else (3 if bool(e.get("extract", false)) else 1)
		for c in cells:
			near.call(Vector3i(c.x, c.y, f), r)
	for c in m.connectors:
		near.call(c.a, 1)
		near.call(c.b, 1)
	for d in m.devices:
		near.call(Vector3i(d.pos.x, d.pos.y, d.floor), 1)
	for q in m.posts:
		near.call(Vector3i(q.pos.x, q.pos.y, q.floor), 1)
	for f in m.floors:
		for y in m.h:
			for x in m.w:
				if m.t(f, x, y) in [TacMap.T.DOOR, TacMap.T.STAIRS, TacMap.T.ELEVATOR]:
					near.call(Vector3i(x, y, f), 1)
	return out


## The squares a `where` allows, in a fixed order.
static func _candidates(m: TacMap, where: String, blocked: Dictionary) -> Array:
	var out: Array = []
	var tsid := -1
	for st in m.structures:
		if st.target:
			tsid = int(st.id)
	for f in m.floors:
		for y in m.h:
			for x in m.w:
				var v := Vector3i(x, y, f)
				var t := m.t(f, x, y)
				if not t in [TacMap.T.FLOOR, TacMap.T.OUTSIDE] or blocked.has(v) or m.has_cover_at(f, Vector2i(x, y)):
					continue
				var l := m.label(f, x, y)
				var outdoor := l < 0 or bool(m.rooms[l].get("outdoor", false))
				var ok := false
				match where:
					"outdoor": ok = f == m.street and outdoor and t == TacMap.T.OUTSIDE
					"indoor": ok = f >= m.street and not outdoor and t == TacMap.T.FLOOR
					"ground": ok = f == m.street
					"basement": ok = f < m.street and t == TacMap.T.FLOOR
					"target": ok = not outdoor and t == TacMap.T.FLOOR and int(m.rooms[l].get("structure", -1)) == tsid
					_: ok = true
				if ok:
					out.append(v)
	return out


## Grow one patch of `kind` of about `size` squares from a random free square of `pool`, through
## neighbouring squares of the pool in the same room (or the same open ground).
static func _patch(m: TacMap, dice: Dice, pool: Array, kind: String, size: int) -> void:
	var in_pool := {}
	for v in pool:
		in_pool[v] = true
	var start := Vector3i(-1, -1, -1)
	for tries in 12:
		var v: Vector3i = pool[dice.rng.randi_range(0, pool.size() - 1)]
		if not m.hazards.has(v):
			start = v
			break
	if start.x < 0:
		return
	var region := m.label(start.z, start.x, start.y)
	var frontier: Array[Vector3i] = [start]
	var placed := 0
	while not frontier.is_empty() and placed < size:
		var v: Vector3i = frontier.pop_at(dice.rng.randi_range(0, frontier.size() - 1))
		if m.hazards.has(v):
			continue
		m.hazards[v] = kind
		placed += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := Vector3i(v.x + d.x, v.y + d.y, v.z)
			if in_pool.has(n) and not m.hazards.has(n) and m.label(n.z, n.x, n.y) == region and not frontier.has(n):
				frontier.append(n)


## The target building's storeys with no power (dark_floors rules): each storey at or above the
## street goes dark at the rule's share (the first matching rule decides).
static func _dark(m: TacMap, dice: Dice, keys: Dictionary) -> void:
	for r in db().get("dark_floors", []):
		if not matches(r.get("when", {}), keys):
			continue
		var share := float(r.get("share", 0.0))
		for st in m.structures:
			if not st.target:
				continue
			for f in range(0, m.floors):
				if _has_rooms(m, int(st.id), f) and dice.rng.randf() < share:
					m.dark_floors[Vector2i(int(st.id), f)] = true
		return


static func _has_rooms(m: TacMap, sid: int, f: int) -> bool:
	for r in m.rooms:
		if int(r.floor) == f and int(r.get("structure", -1)) == sid and not bool(r.get("outdoor", false)):
			return true
	return false
