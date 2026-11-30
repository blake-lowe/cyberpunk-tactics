extends Objective
## Elimination (a gang hit): put every guard down, backup included.


func check_end() -> String:
	return _cleared()   # HOUSE-RULE (Objective._cleared): not done while their backup is on its way


## Half the opposition fielded so far is down (HOUSE-RULE: a gang hit has no package; this is where
## it turns).
func near_done() -> bool:
	var fielded := e.units.filter(func(u): return bool(e.sides[int(u.team)].opfor)).size()
	return done() or (fielded > 0 and e.opfor().size() * 2 <= fielded)


func hud_text() -> String:
	return "ELIMINATE %s\n%d HOSTILES LEFT" % [target_name(String(World.faction(e.opfor_faction).get("name", ""))), e.opfor().size()]



func order() -> String:
	return "ELIMINATE %s" % target_name(String(World.faction(e.opfor_faction).get("name", "")))


## How many are left; with none on the map and their backup still coming, that.
func current_step() -> String:
	if e.opfor().is_empty() and e.backup_in > 0:
		return "THEIR BACKUP IS COMING"
	return super()


## The gang as the order names it: "THE TYGER CLAWS", "MAELSTROM", "THE BOZOS"; plural names
## take "the", one already starting with it keeps it, and no name falls back to "ALL HOSTILES".
static func target_name(name: String) -> String:
	if name.strip_edges() == "":
		return "ALL HOSTILES"
	var n := name.strip_edges().to_upper()
	if n.begins_with("THE ") or not n.ends_with("S"):
		return n
	return "THE " + n


## The fixer's intel (playtest 2, owner approved): where the opposition was posted when the job
## started, kept as the place each post's building (or, outdoors, its 16-square patch of ground)
## stands: o.posted, id → square. A hostile the crew has never seen is marked there, by building,
## not on its exact post: the intel says which building holds how many, and goes stale as they move.
## Backup and waves that arrive later were never in it: they are counted, and marked once seen.
func setup(_target_sid: int, _origin: Vector2i, _sec: int) -> void:
	var posted := {}
	for u in e.opfor():
		posted[int(u.id)] = u.pos
	o["posted"] = posted


func before_check() -> void:   # every sighting updates the crew's fix on the hostiles
	for u in e.opfor():
		_sighted(u)


## The most markers marks() draws (nearest first): a sprawl of 12 stale fixes would bury the map.
const MAX_MARKS := 5
## Last-known squares this close together (squares, same floor) share one marker with a count.
const CLUSTER := 3.0


## Where the crew thinks the hostiles left are (playtest 2, owner approved: an eliminate gig said
## 8 HOSTILES LEFT with no hint where, up to 110 squares away): one red marker per last-known square
## of a hostile out of sight ("★ LAST SEEN", a count where several were seen together), nearest
## first, and one per building the fixer's intel puts the never-seen ones in ("★ INTEL · 3 UNSEEN").
## In sight, the hostiles themselves are the markers. Without fog, every hostile left is marked.
func marks(fog: bool) -> Array:
	var left := e.opfor()
	if left.is_empty():
		return []
	var from: Vector3i = e.cur.pos if not e.cur.is_empty() else e.units[0].pos
	if not fog:
		var best: Dictionary = {}
		var bd := INF
		for u in left:
			var d := Vector3(u.pos - from).length()
			if d < bd:
				bd = d
				best = u
		return [{"cell": best.pos, "h": 1.6, "label": "★ HOSTILE · %d LEFT" % left.size(), "tone": "red", "unit": best.id}]
	var groups: Array = []   # [{cell, n, kind: "seen" | "intel"}]
	var intel := {}          # group key → index in groups
	for u in left:
		if _in_sight(u):
			_sighted(u)   # keep the fix fresh between the end checks (Objective.before_check)
			continue
		var at := _sighted(u)
		if at.x >= 0:
			var g: Variant = null
			for gr in groups:
				if String(gr.kind) == "seen" and (gr.cell as Vector3i).z == at.z and Vector2(gr.cell.x - at.x, gr.cell.y - at.y).length() <= CLUSTER:
					g = gr
					break
			if g == null:
				groups.append({"cell": at, "n": 1, "kind": "seen"})
			else:
				g.n = int(g.n) + 1
			continue
		var post: Vector3i = (o.get("posted", {}) as Dictionary).get(int(u.id), Vector3i(-1, -1, -1))
		if post.x < 0:
			continue   # backup that came after the intel and nobody has seen: counted, not marked
		var key := _intel_key(post)
		if intel.has(key):
			groups[int(intel[key])].n = int(groups[int(intel[key])].n) + 1
		else:
			intel[key] = groups.size()
			groups.append({"cell": _intel_cell(key, post), "n": 1, "kind": "intel"})
	groups.sort_custom(func(a, b):
		var da := Vector3(a.cell - from).length()
		var db := Vector3(b.cell - from).length()
		return da < db or (da == db and a.cell < b.cell))
	var out: Array = []
	for g in groups.slice(0, MAX_MARKS):
		var label := ("★ LAST SEEN" + (" · %d" % int(g.n) if int(g.n) > 1 else "")) if String(g.kind) == "seen" else "★ INTEL · %d UNSEEN" % int(g.n)
		out.append({"cell": g.cell, "h": 1.6, "label": label, "tone": "red"})
	return out


## The intel's grouping for a posted square: its building, else its 16-square patch outdoors.
func _intel_key(v: Vector3i) -> String:
	var l := e.m.label(v.z, v.x, v.y)
	var sid := int(e.m.rooms[l].get("structure", -1)) if l >= 0 else -1
	return "b%d" % sid if sid >= 0 else "o%d,%d,%d" % [v.x / 16, v.y / 16, v.z]


## Where an intel group's marker stands: the middle of its building's footprint at street level
## (the intel names the building, not the floor or the post), else the post itself outdoors.
func _intel_cell(key: String, post: Vector3i) -> Vector3i:
	if not key.begins_with("b"):
		return post
	var st: Dictionary = e.m.structures[int(key.substr(1))]
	var r: Rect2i = st.get("rect", Rect2i(post.x, post.y, 1, 1))
	var c := r.position + r.size / 2
	return Vector3i(c.x, c.y, e.m.street)


## The count under the step while some are out of sight: "3 LAST SEEN · 2 UNSEEN".
func shape_line() -> String:
	if e.state != "playing" or done() or e.vision == null:
		return ""
	var seen := 0
	var unseen := 0
	for u in e.opfor():
		if _in_sight(u):
			continue
		if (o.get("seen", {}) as Dictionary).has(int(u.id)):
			seen += 1
		else:
			unseen += 1
	var parts: Array[String] = []
	if seen > 0:
		parts.append("%d LAST SEEN" % seen)
	if unseen > 0:
		parts.append("%d UNSEEN" % unseen)
	return " · ".join(parts)
