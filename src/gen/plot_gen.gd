class_name PlotGen
extends RefCounted
## A lone building's plot (SceneGen, scene lone_building): the target on its site's own footprint
## and storeys (sites.json footprint / floors), the street on any side, and what stands round it,
## rolled from the Solo of Fortune Specific Locations tables (SPM p.39-40, data/gen/plots.json):
## a corner lot's cross street, a forecourt, neighbouring buildings (non-target, enterable), alleys
## and yards (parking, plaza, market, containers, a camp...), and street furniture as cover.
## Laid out in a canonical frame with the street along the bottom and turned to the plot's real
## street side, so every layout works on every side. plan() sizes the map before it exists (the
## TacMap is made to its size); build() lays it out.

const G := TacMap.G
const ROAD := 6          ## a street: sidewalk, four lanes, sidewalk (SceneGen.road)
const MAX_W := 76        ## the plot's size cap (squares along the street / into the block)
const MAX_H := 66
const MIN_W := 26        ## room along the street for a near start and the street's traffic
const MIN_H := 22
const FRONTS := ["S", "E", "N", "W"]
const CLASSIC := {"fw": 37, "fd": 29}   ## a site with no footprint keeps the old plot's building
## Sites that are a scene's parts, never a place's own building (a train, a shack, a gate booth,
## a tower band's storeys).
const NOT_ALONE := ["train", "shack", "guard_booth", "tower_corp", "tower_hotel"]


static func db() -> Dictionary:
	return RulesDB.gen("plots.json")


## The street's band (SceneEvent.band_for: corporate / moderate / combat_zone / outskirts) for the
## map's params: `street_band` if the caller set it, else the district's Security Code and profile.
static func band_of(p: Dictionary) -> String:
	if String(p.get("street_band", "")) != "":
		return String(p.street_band)
	var gig := {"district": String(p.get("district", "")), "scene": "lone_building"}
	if p.has("security_code"):
		gig["security_code"] = p.security_code
	var b := SceneEvent.band_for(gig)
	return b if b != "" else "moderate"


## One 1d100 roll on a Specific Locations table (SPM p.39-40): {roll, name, use, table}.
static func roll(dice: Dice, table_id: String) -> Dictionary:
	var t: Dictionary = db().tables[table_id]
	var r := dice.d(100)
	for row in t.rows:
		if r <= int(row[0]):
			return {"roll": r, "name": String(row[1]), "use": String(row[2]), "table": table_id}
	var last: Array = t.rows[-1]
	return {"roll": r, "name": String(last[1]), "use": String(last[2]), "table": table_id}


## The table a band rolls on (plots.json bands).
static func table_for(band: String) -> String:
	return String(db().bands.get(band, "moderate_community"))


static func _range(dice: Dice, a: Variant, dflt: Array) -> int:
	var r: Array = a if a is Array else dflt
	return dice.rng.randi_range(int(r[0]), int(r[1]))


## Size the plot and roll what surrounds it: sets p.w / p.h (and p.floors from the site), and
## p.plot, the plan build() follows. Whatever the caller set explicitly (w, h, floors) wins: an
## explicit w or h keeps the classic plot (street south, alley east), which the old tests and
## screenshots pin.
static func plan(dice: Dice, p: Dictionary, overrides: Dictionary) -> void:
	var site := String(p.get("site", "corp_office"))
	var sdef: Dictionary = RulesDB.gen("sites.json").get(site, {})
	if overrides.has("w") or overrides.has("h"):
		if sdef.has("floors") and not overrides.has("floors") and int(p.get("verticality", 1)) > 0:
			p.floors = _range(dice, sdef.floors, [2, 2])
		p["plot"] = {"classic": true}
		return
	var fw := int(CLASSIC.fw)
	var fd := int(CLASSIC.fd)
	if sdef.has("footprint"):
		fw = _range(dice, sdef.footprint.w, [fw, fw])
		fd = _range(dice, sdef.footprint.d, [fd, fd])
	if sdef.has("floors") and not overrides.has("floors") and int(p.get("verticality", 1)) > 0:
		p.floors = _range(dice, sdef.floors, [2, 2])
	var d := db()
	var band := band_of(p)
	var table_id := table_for(band)
	var pl := {"band": band, "table": table_id, "site": site, "fw": fw, "fd": fd, "rolls": [],
		"front": FRONTS[dice.d(4) - 1], "slots": {"front": {}, "left": {}, "right": {}, "back": {}}}
	if String(p.get("plot_front", "")) in FRONTS:   # the caller fixes the street side (tests, review renders)
		pl.front = String(p.plot_front)
	var slots: Dictionary = pl.slots
	# The book's rows, each into the first free slot its use takes (a second cross street is no room).
	var corner := false
	for i in int(d.get("rolls", 2)):
		var row := roll(dice, table_id)
		var key := String(row.use).get_slice(":", 0)
		var u: Dictionary = d.uses.get(key, {})
		var put := ""
		if not (bool(u.get("corner", false)) and corner):
			for s in u.get("slots", []):
				var cands: Array = ["left", "right"] if s == "side" else [s]
				if cands.size() == 2 and dice.d(2) == 2:
					cands.reverse()
				for k in cands:
					if (slots[k] as Dictionary).is_empty():
						put = k
						break
				if put != "":
					break
		row["slot"] = put
		pl.rolls.append(row)
		if put == "":
			continue
		corner = corner or bool(u.get("corner", false))
		slots[put] = {"use": String(row.use), "key": key, "name": String(row.name)}
	# Sizes: each slot's depth across (squares).
	for k in ["left", "right", "back"]:
		var sl: Dictionary = slots[k]
		if sl.is_empty():   # what nobody rolled: a lot edge, an alley or a strip of open lot
			var w := dice.d(10)
			if k == "back":
				sl.merge({"key": "none", "w": 0} if w <= 4 else {"key": "alley", "w": 3, "room": ""}, true)
			else:
				sl.merge({"key": "none", "w": 0} if w <= 3 else ({"key": "alley", "w": 3, "room": ""} if w <= 7 else {"key": "lot", "w": dice.rng.randi_range(3, 6)}), true)
			continue
		var u: Dictionary = d.uses[sl.key]
		if bool(u.get("corner", false)):
			sl["w"] = ROAD
		elif sl.key == "building":
			var nw := _range(dice, u.get("depth"), [9, 14])
			sl["gap"] = int(u.get("gap", 2))
			sl["w"] = nw + int(sl.gap)
			sl["site"] = String(sl.use).get_slice(":", 1)
			sl["floors"] = dice.rng.randi_range(1, maxi(1, mini(3, int(p.floors))))
			sl["d"] = dice.rng.randi_range(maxi(8, fd - 8), maxi(8, fd))
		else:
			sl["w"] = _range(dice, u.get("depth"), [6, 9])
	var front: Dictionary = slots.front
	var sb: Array = d.get("setback", {}).get(site, [0, 2])
	if front.is_empty():
		front.merge({"key": "setback", "w": dice.rng.randi_range(int(sb[0]), int(sb[1]))}, true)
	else:
		front["w"] = _range(dice, d.uses[front.key].get("depth"), [6, 8])
	front["green"] = site in (d.get("green_setback", []) as Array)
	# Fit: the widest yard gives way first, then the building.
	var W := int(slots.left.w) + fw + int(slots.right.w)
	var H := int(slots.back.w) + fd + int(front.w) + ROAD
	while W > MAX_W:
		var k := "left" if int(slots.left.w) >= int(slots.right.w) else "right"
		if String(slots[k].key) in ["street", "checkpoint", "none"] or int(slots[k].w) <= 3:
			k = "right" if k == "left" else "left"
		if String(slots[k].key) in ["street", "checkpoint", "none"] or int(slots[k].w) <= 3:
			fw -= 1
		else:
			slots[k].w = int(slots[k].w) - 1
		W -= 1
	while H > MAX_H:
		if int(slots.back.w) > 3:
			slots.back.w = int(slots.back.w) - 1
		elif int(front.w) > 1:
			front.w = int(front.w) - 1
		else:
			fd -= 1
		H -= 1
	# Pad a small plot with open lot so the street holds a near start and room to move.
	while W < MIN_W:
		var k := "left" if int(slots.left.w) <= int(slots.right.w) else "right"
		if String(slots[k].key) == "none":
			slots[k].merge({"key": "lot", "w": 0}, true)
		if String(slots[k].key) in ["street", "checkpoint", "building"]:
			k = "right" if k == "left" else "left"
			if String(slots[k].key) == "none":
				slots[k].merge({"key": "lot", "w": 0}, true)
		slots[k].w = int(slots[k].w) + 1
		W += 1
	if H < MIN_H:
		if String(slots.back.key) == "none":
			slots.back.merge({"key": "lot"}, true)
		slots.back.w = int(slots.back.w) + MIN_H - H
		H = MIN_H
	pl.fw = fw
	pl.fd = fd
	pl["W"] = W
	pl["H"] = H
	if not overrides.has("deploy"):
		var ew: Dictionary = d.get("entries", {"front": 1})
		var names := ew.keys()
		var wts := PackedFloat32Array()
		for n in names:
			wts.append(float(ew[n]))
		pl["entry"] = String(names[dice.rng.rand_weighted(wts)])
		if pl.entry == "fire_escape" and int(p.floors) < 2:   # a one-storey roof has no way down
			pl.entry = "side"
		p["entry"] = pl.entry
	var horiz := String(pl.front) in ["S", "N"]
	p.w = W if horiz else H
	p.h = H if horiz else W
	p["plot"] = pl


# --- Canonical frame → map ---------------------------------------------------------------------

## A canonical square (street along the bottom) on the map.
static func to_map(pl: Dictionary, v: Vector2i) -> Vector2i:
	var W := int(pl.W)
	var H := int(pl.H)
	match String(pl.front):
		"N": return Vector2i(W - 1 - v.x, H - 1 - v.y)
		"E": return Vector2i(v.y, W - 1 - v.x)
		"W": return Vector2i(H - 1 - v.y, v.x)
	return v


static func rect_to_map(pl: Dictionary, r: Rect2i) -> Rect2i:
	var a := to_map(pl, r.position)
	var b := to_map(pl, r.end - Vector2i.ONE)
	return Rect2i(Vector2i(mini(a.x, b.x), mini(a.y, b.y)), (a - b).abs() + Vector2i.ONE)


## A canonical side (S the street, N the back, E / W the right / left) on the map.
static func side_to_map(pl: Dictionary, s: String) -> String:
	var dv: Vector2i = BuildingGen.SIDES[s]
	var md := to_map(pl, dv) - to_map(pl, Vector2i.ZERO)
	for k in BuildingGen.SIDES:
		if BuildingGen.SIDES[k] == md:
			return k
	return s


# --- Build ---------------------------------------------------------------------------------------

## Lay the plot out as plan() rolled it. The target is the scene's only target; the plot's yards
## belong to one outdoor structure ("plot") with its own devices, its NET sometimes linked to the
## target's.
static func build(c: Dictionary) -> void:
	var m: TacMap = c.m
	var p: Dictionary = c.p
	var pl: Dictionary = p.plot
	var d := db()
	var slots: Dictionary = pl.slots
	var W := int(pl.W)
	var H := int(pl.H)
	var fw := int(pl.fw)
	var fd := int(pl.fd)
	var lw := int(slots.left.w)
	var rw := int(slots.right.w)
	var bw := int(slots.back.w)
	var fr := int(slots.front.w)
	var band := String(pl.band)
	var outskirts := band == "outskirts"
	var site := String(pl.site)
	var sec := int(p.security)
	var f := String(pl.front)
	var row_y := bw + fd                  # the facade line
	var street_y := H - ROAD
	# Ground first: everything open, then the street, the cross street, alleys and yards.
	SceneGen.ground(c, rect_to_map(pl, Rect2i(0, 0, W, H)), G.SAND if outskirts else G.CONCRETE)
	SceneGen.road(c, rect_to_map(pl, Rect2i(0, street_y, W, ROAD)), f in ["S", "N"])
	if outskirts:   # a dirt road out past the city
		SceneGen.ground(c, rect_to_map(pl, Rect2i(0, street_y + 1, W, ROAD - 2)), G.DIRT)
	if fr > 0:
		SceneGen.ground(c, rect_to_map(pl, Rect2i(0, row_y, W, fr)), G.GRASS if bool(slots.front.get("green", false)) else G.SIDEWALK)
	var yards := []   # [canonical rect, room kind]
	var side_x := {"left": 0, "right": lw + fw}
	for k in ["left", "right"]:
		var sl: Dictionary = slots[k]
		var x0: int = side_x[k]
		var w := int(sl.w)
		if w <= 0:
			continue
		var full := Rect2i(x0, 0, w, street_y)
		match String(sl.key):
			"street", "checkpoint":
				SceneGen.road(c, rect_to_map(pl, full), f in ["E", "W"])
				if outskirts:
					SceneGen.ground(c, rect_to_map(pl, full.grow_individual(-1, 0, -1, 0)), G.DIRT)
			"alley":
				SceneGen.ground(c, rect_to_map(pl, full), G.GRAVEL)
			"lot":
				SceneGen.ground(c, rect_to_map(pl, full), G.DIRT if outskirts else G.GRAVEL)
			"building":
				var gap := int(sl.gap)
				var gx := x0 + w - gap if k == "left" else x0
				SceneGen.ground(c, rect_to_map(pl, Rect2i(gx, 0, gap, street_y)), G.GRAVEL)
			_:
				var u: Dictionary = d.uses[sl.key]
				SceneGen.ground(c, rect_to_map(pl, full), int(G.get(String(u.get("ground", "CONCRETE")), G.CONCRETE)))
				if String(u.get("room", "")) != "":
					yards.append([full, String(u.room)])
	if bw > 0:
		var xl := lw if String(slots.left.key) in ["street", "checkpoint", "building"] else 0
		var xr := lw + fw if String(slots.right.key) in ["street", "checkpoint", "building"] else W
		var back := Rect2i(xl, 0, xr - xl, bw)
		match String(slots.back.key):
			"alley":
				SceneGen.ground(c, rect_to_map(pl, back), G.GRAVEL)
			"lot", "none":
				SceneGen.ground(c, rect_to_map(pl, back), G.DIRT if outskirts else G.GRAVEL)
			_:
				var u: Dictionary = d.uses[slots.back.key]
				back = Rect2i(lw, 0, fw, bw)
				SceneGen.ground(c, rect_to_map(pl, back), int(G.get(String(u.get("ground", "CONCRETE")), G.CONCRETE)))
				if String(u.get("room", "")) != "":
					yards.append([back, String(u.room)])
	if (slots.front as Dictionary).has("use"):
		var u: Dictionary = d.uses[slots.front.key]
		var fz := Rect2i(lw, row_y, fw, fr)
		SceneGen.ground(c, rect_to_map(pl, fz), int(G.get(String(u.get("ground", "CONCRETE")), G.CONCRETE)))
		if String(u.get("room", "")) != "":
			yards.append([fz, String(u.room)])
	# The target, its door on the street; a fire-escape start asks for its ladder on a quiet side.
	var shell := Rect2i(lw, bw, fw, fd)
	if String(p.get("entry", "")) == "fire_escape":
		c["fire_escape"] = side_to_map(pl, _quiet_side(pl))
	var st := SceneGen.building(c, rect_to_map(pl, shell), site, int(p.floors), sec, true, TacMap.Zone.PUBLIC, f)
	c.erase("fire_escape")
	# Neighbours: ordinary buildings of the rolled kind, their doors on the same street.
	for k in ["left", "right"]:
		var sl: Dictionary = slots[k]
		if String(sl.key) != "building":
			continue
		var nw := int(sl.w) - int(sl.gap)
		var nd := mini(int(sl.d), row_y)
		var nx: int = int(side_x[k]) if k == "left" else int(side_x[k]) + int(sl.gap)
		var nb := Rect2i(nx, row_y - nd, nw, nd)
		if nb.size.x >= 6 and nb.size.y >= 6:
			# a plain block: a shaped neighbour's notch against the map edge would be a sealed pocket
			var nr := rect_to_map(pl, nb)
			var full := {}
			for y in range(nr.position.y, nr.end.y):
				for x in range(nr.position.x, nr.end.x):
					full[Vector2i(x, y)] = true
			var nst := SceneGen.building(c, nr, String(sl.site), int(sl.floors), maxi(sec - 1, 0), false, TacMap.Zone.PUBLIC, f, full)
			SceneGen.related(c, st.id, nst.id, 0.3)
	_reserve_pockets(c, to_map(pl, Vector2i(W / 2, H - 3)))
	# Yards: one outdoor structure for the plot's lots.
	if not yards.is_empty():
		var sid := SceneGen.outdoor_structure(c, "plot", 0, Rect2i(0, 0, m.w, m.h))
		for y in yards:
			SceneGen.yard(c, rect_to_map(pl, y[0]), String(y[1]), TacMap.Zone.PUBLIC, sid)
		Furnish.run_structure(m, c.dice, sid)
		if m.devices.any(func(dv): return dv.structure == sid):
			m.architectures[sid] = NetGen.generate(m, c.dice, sid)
			SceneGen.related(c, st.id, sid, 0.5)
	# Street furniture: cars at the kerb, then the band's pieces, then the rolled uses' own.
	SceneGen.curb_cars(c, rect_to_map(pl, Rect2i(0, street_y, W, ROAD)), f in ["S", "N"])
	for k in ["left", "right"]:
		if String(slots[k].key) in ["street", "checkpoint"]:
			SceneGen.curb_cars(c, rect_to_map(pl, Rect2i(int(side_x[k]), 0, ROAD, street_y)), f in ["E", "W"])
	var pieces: Array = d.get("street_props", {}).get(band, [])
	street_cover(c, Rect2i(0, 0, m.w, m.h), pieces)
	for k in ["left", "right", "front"]:
		var sl2: Dictionary = slots[k]
		if not sl2.has("use"):
			continue
		var u2: Dictionary = d.uses.get(sl2.key, {})
		if (u2.get("props", []) as Array).is_empty():
			continue
		var zr := Rect2i(lw, row_y, fw, fr) if k == "front" else Rect2i(int(side_x[k]), 0, int(sl2.w), street_y)
		street_cover(c, rect_to_map(pl, zr), u2.props, true)
	# Ways on and off the map: both ends of the street, the cross street's far end, alleys' ends.
	var exits: Array[Vector2i] = [Vector2i(0, H - 3), Vector2i(W - 1, H - 3)]
	for k in ["left", "right"]:
		var sl3: Dictionary = slots[k]
		if int(sl3.w) >= 3 and String(sl3.key) != "building":
			exits.append(Vector2i(int(side_x[k]) + int(sl3.w) / 2, 0))
		elif String(sl3.key) == "building":
			exits.append(Vector2i(int(side_x[k]) + (int(sl3.w) - int(sl3.gap) if k == "left" else 0) + int(sl3.gap) / 2, 0))
	if String(slots.back.key) in ["alley", "lot"] and bw >= 2:
		exits.append(Vector2i(0, bw / 2))
		exits.append(Vector2i(W - 1, bw / 2))
	var seen := {}
	for v in exits:
		var mv := _open_near(m, to_map(pl, v))
		if mv.x >= 0 and not seen.has(mv):
			seen[mv] = true
			SceneGen.spawn(c, mv)
	m.params["plot_sig"] = signature(pl)


## Open ground the street can't reach on foot (a shaped target's notch against the map edge) is
## reserved: no furniture, yard props or starts go there.
static func _reserve_pockets(c: Dictionary, from: Vector2i) -> void:
	var m: TacMap = c.m
	var seen := {from: true}
	var q: Array[Vector2i] = [from]
	while not q.is_empty():
		var v: Vector2i = q.pop_back()
		for d in MapGen.DIRS:
			var n: Vector2i = v + d
			if not seen.has(n) and m.inb(n.x, n.y) and m.t(0, n.x, n.y) in [TacMap.T.OUTSIDE, TacMap.T.DOOR]:
				seen[n] = true
				q.append(n)
	for y in m.h:
		for x in m.w:
			if m.t(0, x, y) == TacMap.T.OUTSIDE and not seen.has(Vector2i(x, y)):
				c.reserved[Vector2i(x, y)] = true


## The side for a fire escape: an alley, lot or yard beside or behind the building, else any.
static func _quiet_side(pl: Dictionary) -> String:
	var slots: Dictionary = pl.slots
	for pair in [["left", "W"], ["right", "E"], ["back", "N"]]:
		var sl: Dictionary = slots[pair[0]]
		if int(sl.get("w", 0)) >= 3 and not String(sl.get("key", "")) in ["building"]:
			return pair[1]
	return "W"


## The plot's layout in a word or two per side (for surveys and tests): the street side, what's
## left, right, behind and in front of the target.
static func signature(pl: Dictionary) -> String:
	if pl.get("classic", false):
		return "classic"
	var s: Dictionary = pl.slots
	var parts := []
	for k in ["left", "right", "back", "front"]:
		var sl: Dictionary = s[k]
		var key := String(sl.get("key", ""))
		if key == "setback":
			key = "setback" if int(sl.get("w", 0)) > 0 else "none"
		parts.append(key)
	return ",".join(parts)


## The nearest open, uncovered street-level square to `v` (map edge squares first), or (-1, -1).
static func _open_near(m: TacMap, v: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var bd := 1 << 30
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var n := v + Vector2i(dx, dy)
			if not m.inb(n.x, n.y) or m.t(0, n.x, n.y) != TacMap.T.OUTSIDE or m.has_cover_at(0, n):
				continue
			var edge := n.x == 0 or n.y == 0 or n.x == m.w - 1 or n.y == m.h - 1
			var dd := absi(dx) + absi(dy) + (0 if edge else 10)
			if dd < bd:
				bd = dd
				best = n
	return best


## Street furniture as cover over the open street-level ground of `r` (pavements, forecourts,
## alleys and lots; never the road's middle lanes, which SceneGen.road reserves): `pieces` is
## [[piece, per 100 open squares]]. A piece never goes within two squares of a door, a stair or a
## ladder's foot, never touches other cover (Furnish.try_prop's ring), and never cuts the open
## ground in two (a square whose open neighbours only meet through it stays empty). `in_yards`:
## also on yard rooms' ground (a plaza's kiosks), else only on unlabelled street.
static func street_cover(c: Dictionary, r: Rect2i, pieces: Array, in_yards := false) -> void:
	var m: TacMap = c.m
	var cells: Array[Vector2i] = []
	for y in range(maxi(r.position.y, 1), mini(r.end.y, m.h - 1)):
		for x in range(maxi(r.position.x, 1), mini(r.end.x, m.w - 1)):
			var v := Vector2i(x, y)
			if m.t(0, x, y) != TacMap.T.OUTSIDE or c.reserved.has(v) or m.has_cover_at(0, v):
				continue
			if m.label(0, x, y) >= 0 and not in_yards:
				continue
			if m.ground[y * m.w + x] == G.ASPHALT:   # the carriageway is for cars (curb_cars)
				continue
			cells.append(v)
	if cells.is_empty():
		return
	for spec in pieces:
		var piece := String(spec[0])
		var n := roundi(float(spec[1]) * cells.size() / 100.0)
		var sz: Array = Furnish.PROP_SIZES.get(piece, [1, 1])
		var tries := n * 10
		while n > 0 and tries > 0:
			tries -= 1
			var v: Vector2i = cells[c.dice.rng.randi_range(0, cells.size() - 1)]
			var fp := Vector2i(int(sz[0]), int(sz[1])) if c.dice.d(2) == 1 else Vector2i(int(sz[1]), int(sz[0]))
			var rect := Rect2i(v, fp)
			if not _clear_of_ways(m, rect):
				continue
			if fp == Vector2i.ONE and not _simple(m, v):
				continue
			var before := m.cover.size()
			if not Furnish.try_prop(m, 0, rect, piece, m.label(0, v.x, v.y), {}, c.reserved):
				continue
			if fp != Vector2i.ONE and not _still_connected(m, rect):
				while m.cover.size() > before:
					m.pop_cover()
				continue
			n -= 1


## No door, stair or ladder foot within two squares of `rect`.
static func _clear_of_ways(m: TacMap, rect: Rect2i) -> bool:
	for y in range(rect.position.y - 2, rect.end.y + 2):
		for x in range(rect.position.x - 2, rect.end.x + 2):
			if not m.inb(x, y):
				continue
			if m.t(0, x, y) in [TacMap.T.DOOR, TacMap.T.STAIRS, TacMap.T.ELEVATOR] or m.is_connector_end(0, Vector2i(x, y)):
				return false
	return true


static func _passable(m: TacMap, v: Vector2i) -> bool:
	return m.inb(v.x, v.y) and m.walkable(0, v) and not m.has_cover_at(0, v)


const RING: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]


## A one-square piece at `v` can't cut the ground in two: its open side neighbours all meet round
## the ring of eight squares about it (a "simple point"); conservative where they'd meet the long
## way round.
static func _simple(m: TacMap, v: Vector2i) -> bool:
	var open: Array[bool] = []
	for d in RING:
		open.append(_passable(m, v + d))
	var comp: Array[int] = []
	comp.resize(8)
	comp.fill(-1)
	var n := 0
	for i in 8:
		if not open[i] or comp[i] >= 0:
			continue
		var j := i
		while open[j] and comp[j] < 0:
			comp[j] = n
			j = (j + 1) % 8
		j = (i + 7) % 8
		while open[j] and comp[j] < 0:
			comp[j] = n
			j = (j + 7) % 8
		n += 1
	var seen := -1
	for i in [0, 2, 4, 6]:
		if open[i]:
			if seen >= 0 and comp[i] != seen:
				return false
			seen = comp[i]
	return true


## After a multi-square piece at `rect`: every open square round it still reaches the others.
static func _still_connected(m: TacMap, rect: Rect2i) -> bool:
	var ring: Array[Vector2i] = []
	for y in range(rect.position.y - 1, rect.end.y + 1):
		for x in range(rect.position.x - 1, rect.end.x + 1):
			var v := Vector2i(x, y)
			if not rect.has_point(v) and _passable(m, v):
				ring.append(v)
	if ring.size() <= 1:
		return true
	var want := {}
	for v in ring:
		want[v] = true
	var seen := {ring[0]: true}
	var q: Array[Vector2i] = [ring[0]]
	var found := 1
	while not q.is_empty() and found < want.size():
		var v: Vector2i = q.pop_back()
		for d in MapGen.DIRS:
			var nx: Vector2i = v + d
			if seen.has(nx) or not _passable(m, nx):
				continue
			seen[nx] = true
			q.append(nx)
			if want.has(nx):
				found += 1
	return found >= want.size()
