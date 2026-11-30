extends Objective
## Data theft: download the target building's most valuable File by Eye-Dee'ing it in the NET
## (NetRun sets o.done), then get out (Objective.extracting). Only a site with no NET to steal from
## plays as clearing it. State: {structure, node}.


func setup(target_sid: int, origin: Vector2i, _sec: int) -> void:
	if not e.m.architectures.has(target_sid):
		return
	var a: NetArchitecture = e.m.architectures[target_sid]
	var best := -1
	for nd in a.nodes_of_type("file"):
		if best < 0 or int(nd.value) > int(a.nodes[best].value):
			best = nd.id
	o.merge({"structure": target_sid, "node": best})
	if String(o.kind) == "data" and best >= 0:
		_file_terminal(a, target_sid, origin)
		# every access point past the walking cap (Objective.WALK_CAP): the File on a terminal of its own instead
		if terminal_cell().x < 0 and e.spots and e.spot_force == "" and String(e.m.params.get("setpiece", "")) == "" \
				and nearest_walk(ObjectiveSpots.walk_field(e, origin), access_cells(), e.m.street) > WALK_CAP:
			_file_terminal(a, target_sid, origin, true)


## Where the data sits (ObjectiveSpots, a drawn spot): the target File is on a terminal of its own
## in that room (a server room, a back office, the front desk), an access point whose port joins
## the File's own subnet, so a Netrunner who gets there jacks in on the File's level. Anywhere else
## they come in by the NET's other access points as before. The book's NETs have access points in
## named places (a front desk, a floor's landing: CPR core p.198, the sample gig's NET, p.405
## # RULES-UNVERIFIED page); HOUSE-RULE: the port at the File's level. The "net" spot (and every
## gig that draws no spots) keeps the plain NET. State: terminal (device id), cell.
func _file_terminal(a: NetArchitecture, target_sid: int, origin: Vector2i, on_terminal := false) -> void:
	var cell := Vector3i(-1, -1, -1)
	if e.spots and String(e.m.params.get("setpiece", "")) == "":
		var only: Array = [e.spot_force] if e.spot_force != "" else []
		if on_terminal:   # `on_terminal`: any spot but the plain NET
			var site := String(e.m.structures[target_sid].get("site", "")) if target_sid >= 0 and target_sid < e.m.structures.size() else ""
			only = ObjectiveSpots.weights("data", site).keys().filter(func(k): return String(k) != "net")
		var p := ObjectiveSpots.pick(e, "data", target_sid, origin, "device", null, [], only)
		if not p.is_empty():
			o["spot"] = String(p.spot)
			if String(p.spot) != "net":
				cell = p.cell
	if cell.x < 0:
		o["spot"] = String(o.get("spot", "net"))
		return
	var fnode: Dictionary = a.nodes[int(o.node)]
	var hub := -1
	for n in a.nodes:
		if String(n.type) == "hub" and int(n.subnet) == int(fnode.subnet):
			hub = int(n.id)
	if hub < 0:
		o.spot = "net"
		return
	var l := e.m.label(cell.z, cell.x, cell.y)
	var dev := {"id": e.m.devices.size(), "type": "terminal", "floor": cell.z, "pos": Vector2i(cell.x, cell.y),
		"room": l, "zone": int(e.m.rooms[l].zone) if l >= 0 else TacMap.Zone.PUBLIC, "group": "", "structure": target_sid,
		"access_point": true, "file_terminal": true}
	e.m.devices.append(dev)
	var port := a.add_node({"type": "port", "zone": a.nodes[hub].zone, "subnet": a.nodes[hub].subnet, "device": dev.id})
	a.link(hub, port)
	a.access_points.append({"device": dev.id, "entry_node": port})
	o["terminal"] = int(dev.id)
	o["cell"] = cell
	intel_line("the data")


## The File's own terminal (a drawn spot), or (-1, -1, -1).
func terminal_cell() -> Vector3i:
	return o.get("cell", Vector3i(-1, -1, -1)) if int(o.get("terminal", -1)) >= 0 else Vector3i(-1, -1, -1)


## The File pulled. Putting the guards down is not the job (owner, playtest v0.10.1: the gig ended
## when the guards broke and ran, Morale, and nobody had jacked in): only a site with no NET target
## falls back to clearing it.
func check_end() -> String:
	if done():
		e.say("The data is yours.")
		return "won"
	return _cleared() if target_level() < 0 else ""


## A crew Netrunner has reached the target File (or pulled it): the job's main part (playtest 2,
## owner approved: jacking in used to close the window "done" before a single Firewall was
## broken, and the detection clock logged the objective taken with the File three levels down).
func near_done() -> bool:
	return done() or at_file()


## A crew Netrunner stands on the target File's node in the NET.
func at_file() -> bool:
	var a: Variant = e.m.architectures.get(int(o.get("structure", -1)))
	if a == null or int(o.get("node", -1)) < 0:
		return false
	for uid in e.runs:
		var r: NetRun = e.runs[uid]
		if int(e.units[uid].team) == Encounter.CREW and r.arch == a and r.current == int(o.node):
			return true
	return false


## Someone on the crew is in the target building's NET.
func jacked_in() -> bool:
	var a: Variant = e.m.architectures.get(int(o.get("structure", -1)))
	if a == null:
		return false
	for uid in e.runs:
		if int(e.units[uid].team) == Encounter.CREW and (e.runs[uid] as NetRun).arch == a:
			return true
	return false


## The target File's NET level, or -1 with no NET target.
func target_level() -> int:
	if int(o.get("node", -1)) < 0 or not e.m.architectures.has(int(o.get("structure", -1))):
		return -1
	return int((e.m.architectures[int(o.structure)] as NetArchitecture).nodes[int(o.node)].zone)


func hud_text() -> String:
	if int(o.get("node", -1)) >= 0 and e.m.architectures.has(int(o.structure)):
		var fn: Dictionary = (e.m.architectures[int(o.structure)] as NetArchitecture).nodes[int(o.node)]
		return "STEAL THE %s\nGET TO AN ACCESS POINT\nREACH NET LEVEL %d\nGET OUT" % [item_marker("DATA"), int(fn.zone)]
	return "ELIMINATE ALL HOSTILES"


func order() -> String:
	return "STEAL THE %s" % item_marker("DATA") if target_level() >= 0 else "ELIMINATE ALL HOSTILES"


## Jack in, then reach the File's level (then Objective.step: the way out).
func current_step() -> String:
	if target_level() < 0:
		return super()
	return "REACH NET LEVEL %d" % target_level() if jacked_in() else "GET TO AN ACCESS POINT"


## The nearest Access Point (CPR core p.197) into the target NET while nobody on the crew is jacked in.
func marks(_fog: bool) -> Array:
	if int(o.get("node", -1)) < 0 or not e.m.architectures.has(int(o.structure)):
		return []
	for id in e.runs:
		if int(e.units[id].team) == Encounter.CREW:
			return []
	var a: NetArchitecture = e.m.architectures[int(o.structure)]
	var from: Vector3i = e.cur.pos if not e.cur.is_empty() else e.units[0].pos
	var best := Vector3i(-1, -1, -1)
	var bd := INF
	for ap in a.access_points:
		var d: Dictionary = e.m.devices[ap.device]
		var dp := Vector3i(d.pos.x, d.pos.y, d.floor)
		var dist := Vector3(dp - from).length()
		if dist < bd:
			bd = dist
			best = dp
	var out: Array = []
	var tc := terminal_cell()   # the File's own terminal (a drawn spot): the way in at its level
	if tc.x >= 0:
		out.append({"cell": tc, "h": 0.9, "label": "★ DATA TERMINAL", "tone": "cyan"})
	if best.x >= 0 and best != tc:
		out.append({"cell": best, "h": 0.7, "label": "★ ACCESS POINT", "tone": "cyan"})
	return out


## The File's own terminal when the data sits on one (a drawn spot), else none.
func focus_cell() -> Vector3i:
	return terminal_cell()


## The walk (Objective.WALK_CAP): to the File's own terminal, else to any access point into the
## target NET (the nearest counts).
func goal_cells() -> Array:
	if terminal_cell().x >= 0:
		return stand_round(e, terminal_cell())
	return access_cells()


## The squares at and beside every access point into the target NET ([] for none).
func access_cells() -> Array:
	var out: Array = []
	if not e.m.architectures.has(int(o.get("structure", -1))):
		return out
	var a: NetArchitecture = e.m.architectures[int(o.structure)]
	for ap in a.access_points:
		var d: Dictionary = e.m.devices[ap.device]
		out.append_array(stand_round(e, Vector3i(d.pos.x, d.pos.y, int(d.floor))))
	return out
