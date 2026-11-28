extends Objective
## Sabotage: plant a timed charge on a machine in the target building, get clear, and let it blow;
## then leave (or clear the site). State: {cell, target_kind, name, planted, boom_round, planter}.


## The machine: a big piece of hardware (cover) in the target building's most secure room.
## On a drawn spot (ObjectiveSpots, Objective.place): out in the yard or on the roof the machine is
## a generator or a transformer (cfg targets_by_spot); a `vehicle` spot's target is the parked car
## itself (cfg vehicle_target: its cover square, its own HP), nothing new set down.
func setup(target_sid: int, origin: Vector2i, _sec: int) -> void:
	var cell := place("machine", target_sid, origin, "machine")
	var targets: Dictionary = cfg.targets
	var kinds: Array = ((cfg.get("targets_by_spot", {}) as Dictionary).get(String(o.get("spot", "")), targets.keys()) as Array).filter(func(k): return targets.has(k))
	if kinds.is_empty():
		kinds = targets.keys()
	var kind: String = kinds[e.dice.d(kinds.size()) - 1]
	var name := String(targets[kind])
	var car := ObjectiveSpots.cover_beside(e.m, cell, ["car"]) if String(o.get("spot", "")) == "vehicle" else Vector3i(-1, -1, -1)
	if car.x >= 0:
		cell = car
		kind = "car"
		name = String(cfg.get("vehicle_target", "the car"))
		if not e.los.cover_hp.has(cell):
			e.los.cover_hp[cell] = int(e.m.cover_at(cell.z, Vector2i(cell.x, cell.y)).get("hp", 20))
	else:
		var entry := Furnish.cover_entry("machine", cell.z, Vector2i(cell.x, cell.y), e.m.label(cell.z, cell.x, cell.y))
		entry.kind = kind
		e.m.add_cover(entry)
		e.los.cover_hp[cell] = int(entry.hp)
	o.merge({"cell": cell, "target_kind": kind, "name": name, "planted": false, "boom_round": -1})
	intel_line(name)


func check_end() -> String:
	return "won" if done() else ""   # then the way out (Objective.extracting)


func near_done() -> bool:
	return done() or bool(o.get("planted", false))


func actions() -> Array[String]:
	var out: Array[String] = []   # typed: a bare [] from a ternary comes back untyped
	if not o.planted and not done() and _crew_beside(o.cell):
		out.append("plant")
	return out


## Set the charge (an Action, next to the machine): it goes off fuse_rounds rounds later.
func act(action: String) -> Dictionary:
	if action != "plant" or "plant" not in actions():
		return {"ok": false, "reason": "get next to the target"}
	var r := _use_action()
	if not r.ok:
		return r
	o.planted = true
	o.boom_round = e.init.round_num + fuse_rounds()
	o["planter"] = e.cur.id
	e.events.append({"type": "plant", "unit": e.cur.id, "cell": o.cell})
	e.say("%s sets the charge on %s. %d rounds. Move." % [e.cur.c.display_name, o.name, fuse_rounds()])
	return {"ok": true}


func fuse_rounds() -> int:
	return int(cfg.get("fuse_rounds", 3))


## Rounds until the charge goes off, or -1 if none is ticking.
func fuse_left() -> int:
	return int(o.boom_round) - e.init.round_num if o.get("planted", false) and not done() else -1


func tick() -> void:
	if not o.planted or done() or e.init.round_num < int(o.boom_round):
		return
	e._detonate(o.cell, int(cfg.get("charge_half", 3)), int(cfg.get("charge_dice", 8)), int(o.get("planter", 0)), int(cfg.get("charge_total", 17)))
	o.done = true
	e.say("%s goes up." % String(o.name).capitalize())
	e.alarm = maxi(e.alarm, 1)
	e._check_end()


func hud_text() -> String:
	if done():
		return "REACH EXTRACTION\n%s DESTROYED" % String(o.name).to_upper()
	if o.get("planted", false):
		return "GET CLEAR\nCHARGE BLOWS IN %d ROUND%s" % [fuse_left(), "" if fuse_left() == 1 else "S"]
	return "DESTROY %s\nPLANT A CHARGE, THEN GET CLEAR" % String(o.name).to_upper()


func order() -> String:
	return "DESTROY %s" % String(o.name).to_upper()


func current_step() -> String:
	if done():
		return "REACH EXTRACTION"
	if o.get("planted", false):
		return "GET CLEAR · BLOWS IN %s" % count_text(fuse_left(), "ROUND")
	return "PLANT A CHARGE ON IT"


func marks(_fog: bool) -> Array:
	if done():
		return [_extract_mark()]
	var label := "★ CHARGE · %d" % fuse_left() if o.get("planted", false) else "★ SABOTAGE · %s" % String(o.name).trim_prefix("the ").to_upper()
	return [{"cell": o.cell, "h": 1.8, "label": label, "tone": "red"}]


func focus_cell() -> Vector3i:
	return o.cell
