extends Objective
## Assassination: put the mark down before they reach an exit, then get out (or clear the site).
## Trauma Team flying the mark out alive blows the job (a body they collect doesn't). State: {target, name, exits, escaped}.


## The mark: a Night City civilian who fits the target (vip_block: an executive for a corp, a fixer
## for a gang), else one of the target faction's own Lieutenants (a Mini Boss at security 2+), in
## the target building's most secure room, with bodyguards beside them. Exits: the map's entrances
## other than the deploy zone (in a tower band, the lift car on its lowest storey: TowerGen `exit`), where
## the mark runs once the alarm goes up.
func setup(target_sid: int, origin: Vector2i, sec: int) -> void:
	var cell := place("vip", target_sid, origin)
	var name := mark_name(e.dice, cfg)
	var block := vip_block(e.opfor_faction, cfg, e.dice)
	var vip: Combatant
	if block != "":
		vip = Recruit.civilian(e.dice, block, name)
	else:
		var tier := "mini_boss" if sec >= 2 else "lieutenant"
		vip = Recruit.npc(e.dice, tier, name, SecurityCode.tier_pool(e.opfor_faction, tier, false))
	vip.faction = e.opfor_faction
	e._add(vip, cell, Encounter.OPFOR)
	var vu: Dictionary = e.units[-1]
	vu["vip"] = true
	var guards := 0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
		if guards >= int(cfg.get("bodyguards", 2)):
			break
		var v := cell + Vector3i(d.x, d.y, 0)
		if e.m.walkable(v.z, Vector2i(v.x, v.y)) and not e.occupied().has(v) and e.m.label(v.z, v.x, v.y) >= 0:
			var g := World.npc(e.dice, e.opfor_faction, "lieutenant" if sec >= 3 else "mook", guards + 1, "Bodyguard")
			e._add(g, v, Encounter.OPFOR)
			e.units[-1]["bodyguard"] = true
			guards += 1
	var exits: Array = []
	for en in e.m.entrances:
		# a tower band's fire stairs and its car on the upper storeys are arrival points only: the mark
		# rides down in the car from the band's lowest storey (TowerGen `exit`), unless the crew holds it
		if en.kind != "deploy" and bool(en.get("exit", true)) and e.m.walkable(int(en.get("floor", 0)), en.pos):
			exits.append(Vector3i(en.pos.x, en.pos.y, int(en.get("floor", 0))))
	# intel: the fixer names the room the mark is holed up in (the crew's marker starts there)
	o.merge({"target": vu.id, "name": name, "exits": exits, "escaped": false, "intel": cell})
	if String(o.get("spot", "")) == "patrol" and not _walk_the_floor(vu):
		var lz := e.m.label(cell.z, cell.x, cell.y)
		o.spot = "back_room" if lz >= 0 and int(e.m.rooms[lz].zone) >= TacMap.Zone.STAFF else "lobby"   # no round to walk here: they wait
	intel_line(name)


## A moving mark (the `patrol` spot): they walk a round of the target building's floor, room to
## room (cfg route_stops squares on their floor, each at least route_gap apart by walking), the
## bodyguards at their heels (Encounter.patrol_step: `follow`). HOUSE-RULE: the book leaves where
## the mark is to the GM; a mark on the move is the classic "catch them between rooms".
func _walk_the_floor(vu: Dictionary) -> bool:
	var dice := ObjectiveSpots.dice_for(e.m, "assassinate", 1)
	var stops := int(cfg.get("route_stops", 3))
	var gap := int(cfg.get("route_gap", 6))
	var reach: Dictionary = e._keys(func(): return e.nav.reachable(vu.pos, int(cfg.get("route_reach", 30)), {}))
	var sid := int(e.m.rooms[e.m.label(vu.pos.z, vu.pos.x, vu.pos.y)].structure) if e.m.label(vu.pos.z, vu.pos.x, vu.pos.y) >= 0 else -1
	var by_room := {}
	for v in reach:
		var l := e.m.label(v.z, v.x, v.y)
		if v.z != vu.pos.z or l < 0 or int(e.m.rooms[l].structure) != sid or e.m.has_cover_at(v.z, Vector2i(v.x, v.y)) \
				or e.m.t(v.z, v.x, v.y) in [TacMap.T.DOOR, TacMap.T.STAIRS, TacMap.T.ELEVATOR] or bool(e.m.rooms[l].get("outdoor", false)):
			continue
		if not by_room.has(l) or int(reach[v]) > int(reach[by_room[l]]):
			by_room[l] = v
	var rooms := by_room.keys()
	rooms.sort()
	var route: Array = [vu.pos]
	for i in rooms.size():
		if route.size() > stops:
			break
		var l: int = rooms[dice.d(rooms.size()) - 1]
		var v: Vector3i = by_room[l]
		if route.any(func(r): return Vector2(r.x - v.x, r.y - v.y).length() < gap):
			continue
		route.append(v)
	if route.size() < 2:
		return false
	vu["patrol"] = route
	vu["patrol_i"] = 1
	vu["walk_round"] = true   # a walk round the floor: the posting keeps it (Encounter._post_guards; not StreetLife`s `route`)
	for u in e.units:
		if u.get("bodyguard", false):
			u["follow"] = int(vu.id)
	return true


## Intel Moves: the mark (still standing, not yet running) goes elsewhere: they walk to another
## spot, the fixer's word with them (the marker jumps there).
func relocate(dice: Dice) -> Dictionary:
	var vip: Dictionary = e.units[int(o.target)]
	if done() or vip.c.dead or not vip.c.can_act() or vip.alerted or bool(o.get("escaped", false)):
		return {}
	var p := _new_spot(dice, vip.pos)
	if p.is_empty():
		return {}
	vip["patrol"] = [p.cell]   # off to the new place, and they stay there
	vip["patrol_i"] = 0
	vip["walk_round"] = true
	o.intel = p.cell
	if not o.has("seen"):
		o["seen"] = {}
	o.seen[int(vip.id)] = p.cell   # the marker goes where the word says, not where they were seen
	o.spot = p.spot
	for u in e.units:
		if u.get("bodyguard", false) and not u.c.dead:
			u["follow"] = int(vip.id)
	return {"cell": p.cell, "what": String(o.name), "spot": p.spot}


## The mark's name: a Night City person (Names.full_name over data/gen/names.json, `cfg.name_gen`)
## from one draw of `dice` (Names.sub_dice), as the old fixed list took one die.
static func mark_name(dice: Dice, _cfg: Dictionary) -> String:
	return Names.full_name(Names.sub_dice(dice))


## The civilian block the mark is for target faction `fid` (cfg vip_blocks, by the faction's kind:
## NC2045's Junior Executive or Rupture Fighter for a corp, the Minimallism Fixer for a gang), or ""
## when the kind has none (the police: the mark is one of their own officers).
static func vip_block(fid: String, p_cfg: Dictionary, dice: Dice) -> String:
	var known := RulesDB.load_json("npcs.json")["blocks"] as Dictionary
	var fits: Array = ((p_cfg.get("vip_blocks", {}) as Dictionary).get(World.kind(fid), []) as Array).filter(
		func(id): return known.has(String(id)) and bool(known[String(id)].get("civilian", false)))
	return String(fits[dice.d(fits.size()) - 1]) if not fits.is_empty() else ""


func check_end() -> String:
	var vip: Dictionary = e.units[int(o.target)]
	if not done() and not vip.c.can_act() and not o.get("escaped", false):
		o.done = true
		e.events.append({"type": "target_down", "unit": vip.id})
		e.say("%s is down. Get out." % o.name)
	return "won" if done() else ""   # then the way out (Objective.extracting)


## The mark reached an exit: gone, and the job with them.
func escape(u: Dictionary) -> void:
	o.escaped = true
	e.events.append({"type": "escape", "unit": u.id})
	u.c.dead = true   # off the map (not killed: the log says so)
	u["escaped"] = true
	e.say("%s gets away." % o.name)
	e.state = "lost"


func on_evacuated(patient: int) -> void:
	if int(o.target) != patient:
		return
	o.done = false
	o.escaped = true
	e.state = "lost"
	e.say("Trauma Team saved %s. The gig's blown." % o.name)


func hud_text() -> String:
	var tt_inbound: bool = not e.tt.is_empty() and String(e.tt.state) in ["called", "landed"] and not e.units[int(e.tt.patient)].c.dead
	if done():
		if tt_inbound:
			return "FINISH OFF %s\nTRAUMA TEAM IS ON THE WAY" % String(o.name).to_upper()
		return "REACH EXTRACTION\n%s IS DOWN" % String(o.name).to_upper()
	var vip: Dictionary = e.units[int(o.target)]
	var run := ("\nTHE TARGET IS RUNNING" + escape_text(" · ")) if (vip.alerted or e.alarm >= 1) else ""
	if tt_inbound and int(e.tt.patient) == vip.id:
		run = "\nTRAUMA TEAM IS ON THE WAY"
	var who := item_marker("")   # the focus: who the mark is (a key exec)
	return "KILL %s%s%s" % [String(o.name).to_upper(), ("\n" + who) if who != "" else "", run]


func order() -> String:
	return "KILL %s" % String(o.name).to_upper()


func current_step() -> String:
	var vip: Dictionary = e.units[int(o.target)]
	var tt_inbound: bool = not e.tt.is_empty() and String(e.tt.state) in ["called", "landed"] and int(e.tt.patient) == int(vip.id) and not vip.c.dead
	if done():
		return "FINISH THEM OFF" if tt_inbound else "REACH EXTRACTION"
	if tt_inbound:
		return "TRAUMA TEAM IS ON THE WAY"
	if vip.alerted or e.alarm >= 1:
		return "STOP THEM BEFORE THEY ESCAPE"
	return "TRACK THEM DOWN"


## The round tab's line once the mark runs (Encounter._vip_runs): "TARGET ESCAPES IN 3 ROUNDS".
func shape_line() -> String:
	return escape_text("TARGET ").strip_edges() if o.has("escape_in") and not done() else ""


## Once the mark runs (Encounter._vip_runs): "<sep>ESCAPES IN 3" (rounds at their pace), "<sep>ESCAPES
## NEXT TURN"; "" before.
func escape_text(sep: String) -> String:
	if not o.has("escape_in") or bool(o.get("escaped", false)):
		return ""
	var n := int(o.escape_in)
	return sep + ("ESCAPES IN " + count_text(n, "ROUND") if n > 1 else "ESCAPES NEXT TURN")


func before_check() -> void:   # every sighting updates the crew's fix on the mark
	_sighted(e.units[int(o.target)])


## The mark: where they are while the crew can see them (or with fog off), else where they were
## last seen, and to begin with the room the fixer's intel named.
func marks(fog: bool) -> Array:
	var vip: Dictionary = e.units[int(o.target)]
	if done():
		return [_extract_mark()]
	if vip.c.dead:
		return []
	var label := "★ TARGET · %s" % String(o.name).to_upper()
	if not fog or _in_sight(vip):
		return [{"cell": vip.pos, "h": 1.6, "label": label, "tone": "red", "unit": vip.id}]
	var last := _sighted(vip, o.get("intel", vip.pos))
	var seen_once: bool = (o.get("seen", {}) as Dictionary).has(int(vip.id))
	var tail := " · ON THE MOVE" if String(o.get("spot", "")) == "patrol" and not seen_once else " · LAST SEEN"
	return [{"cell": last, "h": 1.6, "label": label + tail, "tone": "red"}]


func focus_unit() -> int:
	return int(o.target)
