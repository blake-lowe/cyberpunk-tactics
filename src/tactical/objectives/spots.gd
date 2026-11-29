class_name ObjectiveSpots
extends RefCounted
## Where a gig's objective is (the mark, the package, the captive, the machine, the data's
## terminal): a weighted draw over spot types by objective kind and site (data/gen/objectives.json:
## `_spots` defines the spot types, each kind's `spots` weighs them, `_site_spots` scales the weights
## by the target's site), instead of always the deepest room (Encounter.secure_cell). A spot with no
## fair square on this map drops out of the draw; with none left the objective goes to secure_cell's
## square, as before. A set piece's own anchors (SetPieces) keep their authored placement.
##
## Fair: every square handed out is one the crew can walk to from the deploy zone without
## bypassing a lock (the same field secure_cell reads), at least the spot's min_walk squares of
## walking away and no more than the walking cap (Objective.WALK_CAP), never on a door, stair, lift or device square, and a machine never on a square that
## would close a way through. tests/unit/tactical/test_objective_spots.gd checks every spot type on
## many seeds. HOUSE-RULE: the weights are ours (the book leaves where a job's prize sits to the GM).
##
## The draw uses its own Dice seeded from the map and the objective kind, so the gig's dice are
## untouched and a reload agrees. Pure rules: no Nodes.

const DEFAULT_MIN_WALK := 10
const DEPLOY_CLEAR := 5.0   ## squares (as the crow flies) a spot keeps from the deploy zone


static func db() -> Dictionary:
	return RulesDB.gen("objectives.json")


## Every spot type: id → {where, zones, kinds, floor, beside, pick, min_walk, brief}.
static func defs() -> Dictionary:
	var d: Dictionary = db().get("_spots", {})
	var out := {}
	for k in d:
		if not String(k).begins_with("_"):
			out[k] = d[k]
	return out


## The spot weights for objective `kind` at `site`: the kind's own, each scaled by the site's
## multiplier (`_site_spots`); a weight scaled to 0 drops out.
static func weights(kind: String, site: String) -> Dictionary:
	var base: Dictionary = (db().get(kind, {}) as Dictionary).get("spots", {})
	var mult: Dictionary = (db().get("_site_spots", {}) as Dictionary).get(site, {})
	var out := {}
	for k in base:
		var wgt := float(base[k]) * float(mult.get(k, 1.0))
		if wgt > 0.0:
			out[k] = wgt
	return out


## A Dice for the placement draws of objective `kind` on map `m`: its own stream (the gig's dice
## untouched), the same on every reload of the map.
static func dice_for(m: TacMap, kind: String, salt := 0) -> Dice:
	var s := absi(int(m.seed_value) * 7919 + kind.hash() % 100003 + salt * 104729) % 2147483000
	return Dice.new(s if s != 0 else 1)


## Pick the objective's square: {cell, spot, room} ({} when nothing fits, so the caller keeps
## secure_cell). `need`: "stand" (a free square someone or something stands on), "machine" (a free
## square a big piece of hardware is set on: never one that closes a way through), "device" (a
## free square against a wall: a terminal). `avoid`: squares to keep at least 8 squares of walking
## from (Intel Moves: away from where it was). `only`: weigh just these spot ids.
static func pick(e: Encounter, kind: String, target_sid: int, origin: Vector2i, need := "stand", dice: Dice = null, avoid: Array = [], only: Array = []) -> Dictionary:
	var site := ""
	if target_sid >= 0 and target_sid < e.m.structures.size():
		site = String(e.m.structures[target_sid].get("site", ""))
	var w := weights(kind, site)
	if not only.is_empty():
		for k in w.keys():
			if not (k in only):
				w.erase(k)
	if w.is_empty():
		return {}
	if dice == null:
		dice = dice_for(e.m, kind)
	var field := walk_field(e, origin)
	var avoid_field: Dictionary = {}
	if not avoid.is_empty():
		avoid_field = e.nav.distance_field(avoid, {}, 4000)
	var all := defs()
	var cands := {}   # spot id → candidate squares
	for sid in w:
		if not all.has(sid):
			continue
		var cs := candidates(e, all[sid], target_sid, origin, field, need)
		if not avoid_field.is_empty():
			cs = cs.filter(func(v): return int(avoid_field.get(v, 9999)) >= 8)
		if not cs.is_empty():
			cands[sid] = cs
		elif String(all[sid].get("park", "")) != "" and all.has("lot"):
			# nothing parked out there: a car can be (drawn first, parked only if this spot is the one)
			var lot := candidates(e, all["lot"], target_sid, origin, field, "machine")
			if not avoid_field.is_empty():
				lot = lot.filter(func(v): return int(avoid_field.get(v, 9999)) >= 8)
			if lot.size() >= 4:
				cands[sid] = []
	while not cands.is_empty():
		var total := 0.0
		for k in cands:
			total += float(w[k])
		var r := dice.rng.randf() * total
		var chosen := String(cands.keys()[0])
		for k in cands:
			r -= float(w[k])
			if r <= 0.0:
				chosen = String(k)
				break
		if (cands[chosen] as Array).is_empty():
			if _park(e, all, target_sid, origin, field, dice):
				var cs2 := candidates(e, all[chosen], target_sid, origin, field, need)
				if not avoid_field.is_empty():
					cs2 = cs2.filter(func(v): return int(avoid_field.get(v, 9999)) >= 8)
				cands[chosen] = cs2
			if (cands[chosen] as Array).is_empty():
				cands.erase(chosen)
				continue
		var cell := choose(e, all[chosen], cands[chosen], field, dice)
		if cell.x >= 0:
			return {"cell": cell, "spot": chosen, "room": e.m.label(cell.z, cell.x, cell.y)}
		cands.erase(chosen)
	return {}


## Park a car (a 1x2 groundcar, Furnish's `car` prop: CPR core p.189's Compact Groundcar is about
## 2 squares long) out on open ground for a `vehicle` spot that has none: on two lot squares where
## it closes no way through (each square passes _open_around) and stays reachable round it.
static func _park(e: Encounter, all: Dictionary, target_sid: int, origin: Vector2i, field: Dictionary, dice: Dice) -> bool:
	var m := e.m
	var lot := candidates(e, all["lot"], target_sid, origin, field, "machine")
	if lot.is_empty():
		return false
	var occ := e.occupied()
	var dev := {}
	for dv in m.devices:
		dev[Vector3i(dv.pos.x, dv.pos.y, int(dv.floor))] = true
	for i in 40:
		var v: Vector3i = lot[dice.d(lot.size()) - 1]
		var fp := Vector2i(1, 2) if dice.d(2) == 1 else Vector2i(2, 1)
		var other := v + Vector3i(fp.x - 1, fp.y - 1, 0)
		if not lot.has(other) or not _open_around(m, v, occ, dev) or not _open_around(m, other, occ, dev):
			continue
		if not Furnish.try_prop(m, v.z, Rect2i(Vector2i(v.x, v.y), fp), "car", -1):
			continue
		# nothing the crew could walk to before is cut off by it (but the car's own two squares)
		var after := walk_field(e, origin)
		if after.size() < field.size() - 2:
			m.pop_cover()
			m.pop_cover()
			continue
		for c in [v, other]:
			e.los.cover_hp[c] = int(m.cover_at(c.z, Vector2i(c.x, c.y)).get("hp", 20))
		return true
	return false


## The deploy zone's walking field: squares the crew reaches without opening a lock.
static func walk_field(e: Encounter, origin: Vector2i) -> Dictionary:
	var seeds: Array = e.extract_cells.keys() if not e.extract_cells.is_empty() else [Vector3i(origin.x, origin.y, e.m.street)]
	return e.nav.distance_field(seeds, {}, 4000)


## Squares of spot type `d` that are fair for `need` (see pick).
static func candidates(e: Encounter, d: Dictionary, target_sid: int, origin: Vector2i, field: Dictionary, need := "stand") -> Array:
	var m := e.m
	var out: Array = []
	var occ := e.occupied()
	var dev := {}
	for dv in m.devices:
		dev[Vector3i(dv.pos.x, dv.pos.y, int(dv.floor))] = true
	var min_walk := int(d.get("min_walk", DEFAULT_MIN_WALK))
	var deploy: Array = e.extract_cells.keys()
	if deploy.is_empty():
		deploy = [Vector3i(origin.x, origin.y, m.street)]
	deploy = deploy.duplicate()
	for en in m.entrances:   # a map whose way out is another exit (GigSetup.apply_exit): keep clear of it too
		if bool(en.get("extract", false)):
			for c in en.get("cells", [en.pos]):
				deploy.append(Vector3i(c.x, c.y, m.street))
	var where := String(d.get("where", "target"))
	var zones: Array = (d.get("zones", []) as Array).map(func(z): return int(z))
	var kinds: Array = d.get("kinds", [])
	var not_kinds: Array = d.get("not_kinds", [])
	var fl := String(d.get("floor", ""))
	var beside: Array = d.get("beside", [])
	for cell in field:
		var v: Vector3i = cell
		if int(field[v]) < min_walk or occ.has(v) or dev.has(v) or e.extract_cells.has(v) or not Objective.in_reach(field, v, m.street):
			continue   # (never past the walking cap: Objective.WALK_CAP)
		if not m.walkable(v.z, Vector2i(v.x, v.y)) or m.has_cover_at(v.z, Vector2i(v.x, v.y)) or m.hazard(v) in Hazards.HARMFUL:
			continue   # never in the flames, a hot zone or a spill (Hazards)
		var tile := m.t(v.z, v.x, v.y)
		if tile in [TacMap.T.DOOR, TacMap.T.STAIRS, TacMap.T.ELEVATOR] or m.is_connector_end(v.z, Vector2i(v.x, v.y)):
			continue
		var l := m.label(v.z, v.x, v.y)
		var room: Dictionary = m.rooms[l] if l >= 0 else {}
		var outdoor := l < 0 or bool(room.get("outdoor", false))
		match where:
			"target":
				if l < 0 or int(room.get("structure", -1)) != target_sid:
					continue
			"outside":
				if not outdoor or v.z != m.street or (l >= 0 and String(room.get("kind", "")) == "roof"):
					continue
		if not zones.is_empty() and (l < 0 or not (int(room.get("zone", 0)) in zones)):
			continue
		var rk := String(room.get("kind", "")) if l >= 0 else ""
		if not kinds.is_empty() and not (rk in kinds):
			continue
		if rk in not_kinds:
			continue
		if where == "target" and not bool(d.get("outdoor_ok", false)) and (outdoor or rk == "roof"):
			continue   # the roof and open yards only for a spot that asks for them
		match fl:
			"below":
				if v.z >= m.street:
					continue
			"street":
				if v.z != m.street:
					continue
			"above":
				if v.z <= m.street:
					continue
		if not beside.is_empty() and not _beside_cover(m, v, beside):
			continue
		if v.z == m.street and deploy.any(func(c): return c.z == v.z and Vector2(c.x - v.x, c.y - v.y).length() < DEPLOY_CLEAR):
			continue
		if need == "machine" and not _open_around(m, v, occ, dev):
			continue
		if need == "device" and not MapGen.DIRS.any(func(dd): return m.t(v.z, v.x + dd.x, v.y + dd.y) == TacMap.T.WALL):
			continue
		out.append(v)
	return out


## One square of the candidates for spot `d`. pick "deep": the most secure, farthest walk (as
## secure_cell scores them); "room" (the default): a room (outside: a patch of open ground, or the
## car a `beside` spot is about) drawn at random, then its square with the most open ground round it.
static func choose(e: Encounter, d: Dictionary, cands: Array, field: Dictionary, dice: Dice) -> Vector3i:
	if cands.is_empty():
		return Vector3i(-1, -1, -1)
	var m := e.m
	if String(d.get("pick", "room")) == "deep":
		var best: Vector3i = cands[0]
		var bs := -INF
		for v in cands:
			var l := m.label(v.z, v.x, v.y)
			var s := float(field.get(v, 0)) + 20.0 * float(m.rooms[l].get("zone", 0) if l >= 0 else 0)
			if s > bs or (s == bs and v < best):
				bs = s
				best = v
		return best
	var groups := {}
	for v in cands:
		var key: Variant = _group_key(m, v, d)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(v)
	var keys := groups.keys()
	keys.sort_custom(func(a, b): return str(a) < str(b))   # a stable order: the draw is the same on every run
	var g: Array = groups[keys[dice.d(keys.size()) - 1]]
	var c0 := Vector2.ZERO
	for v in g:
		c0 += Vector2(v.x, v.y)
	c0 /= float(g.size())
	var best2: Vector3i = g[0]
	var bs2 := -INF
	for v in g:
		var s := float(_open_count(m, v)) * 2.0 - Vector2(v.x, v.y).distance_to(c0) * 0.25
		if s > bs2 or (s == bs2 and v < best2):
			bs2 = s
			best2 = v
	return best2


static func _group_key(m: TacMap, v: Vector3i, d: Dictionary) -> Variant:
	var beside: Array = d.get("beside", [])
	if not beside.is_empty():   # the car (its first cover square found) the spot is beside
		for dd in MapGen.DIRS + [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var p := Vector2i(v.x + dd.x, v.y + dd.y)
			if m.inb(p.x, p.y) and m.has_cover_at(v.z, p) and String(m.cover_at(v.z, p).get("kind", "")) in beside:
				return Vector3i(p.x / 3, p.y / 3, v.z)
	var l := m.label(v.z, v.x, v.y)
	if l >= 0 and not bool(m.rooms[l].get("outdoor", false)):
		return l
	return Vector3i(v.x / 6, v.y / 6, v.z)   # open ground: 6-square patches


## A cover piece of one of `kinds` beside `v` (any of the 8 squares round it).
static func _beside_cover(m: TacMap, v: Vector3i, kinds: Array) -> bool:
	for dd in MapGen.DIRS + [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var p := Vector2i(v.x + dd.x, v.y + dd.y)
		if m.inb(p.x, p.y) and m.has_cover_at(v.z, p) and String(m.cover_at(v.z, p).get("kind", "")) in kinds:
			return true
	return false


## The cover square of one of `kinds` beside `v` (Vector3i(-1, ...) for none): a car to blow up.
static func cover_beside(m: TacMap, v: Vector3i, kinds: Array) -> Vector3i:
	for dd in MapGen.DIRS + [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var p := Vector2i(v.x + dd.x, v.y + dd.y)
		if m.inb(p.x, p.y) and m.has_cover_at(v.z, p) and String(m.cover_at(v.z, p).get("kind", "")) in kinds:
			return Vector3i(p.x, p.y, v.z)
	return Vector3i(-1, -1, -1)


static func _open_count(m: TacMap, v: Vector3i) -> int:
	var n := 0
	for dd in MapGen.DIRS + [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var p := Vector2i(v.x + dd.x, v.y + dd.y)
		if m.inb(p.x, p.y) and m.walkable(v.z, p) and not m.has_cover_at(v.z, p):
			n += 1
	return n


## A machine on `v` leaves every way through open: no door beside it, and its eight neighbours that
## are open ground stay joined to each other round it (so it never plugs a corridor).
static func _open_around(m: TacMap, v: Vector3i, occ: Dictionary, dev: Dictionary) -> bool:
	var ring := [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0)]
	var open: Array[bool] = []
	for dd in ring:
		var p := Vector2i(v.x + dd.x, v.y + dd.y)
		if not m.inb(p.x, p.y):
			open.append(false)
			continue
		var t := m.t(v.z, p.x, p.y)
		if t == TacMap.T.DOOR:
			return false
		open.append(m.walkable(v.z, p) and not m.has_cover_at(v.z, p) and not dev.has(Vector3i(p.x, p.y, v.z)))
	if open.count(true) < 5:
		return false
	# the open squares of the ring form one run (going round), so nothing is cut off by the machine
	var runs := 0
	for i in 8:
		if open[i] and not open[(i + 7) % 8]:
			runs += 1
	return runs <= 1


## The spot's line for the briefing ("" for none): where the intel says it is.
static func brief(spot: String) -> String:
	return String((defs().get(spot, {}) as Dictionary).get("brief", ""))
