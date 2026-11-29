class_name Objective
extends RefCounted
## A gig's goal as a plug-in: one module per kind (data_theft, eliminate, snatch, assassinate,
## rescue, sabotage, escort, defend, deliver, plant, distraction) in this folder, registered with its tuning in data/gen/objectives.json.
## Encounter, the AI, the HUD and the view talk only to this interface, so a new kind of job is a
## new module and a data entry.
##
## State lives in `o` (Encounter.objective): a plain Dictionary with at least {kind, done}, so the
## view, the campaign report and tests can read it and it stays easy to save. Modules keep no other
## state. Rules only: no Nodes; the view turns marks() into markers.

const DIR := "res://src/tactical/objectives/"
## HOUSE-RULE (owner approved 2026-11-29, playtest: an 89-square walk to an escort's rendezvous, a
## File 111 squares and two floors up, an extraction 66 squares the far way): the most walking a
## gig asks from the deploy zone to what the job is about (goal_cells), and from there to the way
## out. Measured as a unit moves (Nav: stairs and lifts 1 a floor, ladders 2, round every wall and
## locked door, the planners' own field), plus FLOOR_WALK for each floor between the street and
## the goal (finding the stairwell, a fresh floor to clear). 35 is about three rounds of Move and
## Run for a MOVE 6 runner, six of walking. The placers (ObjectiveSpots, Encounter.secure_cell, an
## escort's rendezvous, a data job's access point, GigSetup.apply_exit) keep to it where the map
## lets them; tests/unit/tactical/test_walk_cap.gd surveys it across seeds.
const WALK_CAP := 35
const FLOOR_WALK := 2
## The placers keep this much inside the cap (in_reach): a machine or terminal is worked from the
## square beside it, a step further than its own.
const PLACE_MARGIN := 2

var e: Encounter
var o: Dictionary = {}     ## the objective state (Encounter.objective)
var cfg: Dictionary = {}   ## this kind's entry in data/gen/objectives.json


## The module for `kind` (unknown kinds play as "eliminate").
static func make(kind: String, enc: Encounter) -> Objective:
	var all := RulesDB.gen("objectives.json")
	var key := kind if all.has(kind) and not kind.begins_with("_") else "eliminate"
	var c: Dictionary = all[key]
	var script: GDScript = load(DIR + String(c.script))
	var ob: Objective = script.new()
	ob.e = enc
	ob.cfg = c
	ob.o = {"kind": key, "done": false}
	return ob


## Every registered objective kind.
static func kinds() -> Array:
	return RulesDB.gen("objectives.json").keys().filter(func(k): return not String(k).begins_with("_"))


# --- Hooks (override what the kind needs) ------------------------------------------------

## Place what the job needs (the mark, the package, the machine) once the guards are posted.
## `origin` is the deploy zone's first square; `sec` the effective security level.
func setup(_target_sid: int, _origin: Vector2i, _sec: int) -> void:
	pass


## Runs before every end check (a downed carrier drops the package).
func before_check() -> void:
	pass


## "won" once the job itself is done (the File pulled, the mark down, the room held), "lost", or
## "" to play on. Runs after the crew-wiped check, until the job is done: then Encounter starts the
## extraction (o.extract) and the gig is won when the crew still standing are out (extracting()).
func check_end() -> String:
	return _cleared()


## Start of every turn (timed things: the sabotage fuse).
func tick() -> void:
	pass


## The main part is done and only getting out is left: the book's "near completion" (SPM p.28),
## where a plot twist springs (Twist) and a detection clock rolls once (Clocks). Default: done().
func near_done() -> bool:
	return done()


## Crew actions the objective offers the active unit right now: "grab", "free", "plant".
func actions() -> Array[String]:
	return []


## Do one of actions() (spends the Action). {ok, reason?}.
func act(_action: String) -> Dictionary:
	return {"ok": false, "reason": "nothing to do here"}


## Leaving through the deploy zone finishes the job instead of fleeing: once it's done (extracting).
func withdraw_wins() -> bool:
	return extracting()


## Trauma Team got `patient` (a unit id) out alive (a flatlined body they carry off doesn't call this).
func on_evacuated(_patient: int) -> void:
	pass


## The objective's full text, upper case: line 1 the order (short imperative, what a game
## objective says), later lines context (every step, alternatives). The round tab shows order()
## and current_step() instead; this stays for the log, tests and anything wanting the whole brief.
func hud_text() -> String:
	return "ELIMINATE ALL HOSTILES"


## The round tab's top line: the order, upper case ("STEAL THE DATA"). It names the job and stays
## put while the job's steps go by. Default: hud_text()'s first line.
func order() -> String:
	return hud_text().get_slice("\n", 0)


## The round tab's second line: the one step that applies right now, upper case and short
## ("GET TO AN ACCESS POINT", "HOLD 2 MORE ROUNDS"). Never an alternative ("OR ELIMINATE ALL
## HOSTILES"), never a list. Default: every hostile left.
func current_step() -> String:
	return count_text(e.opfor().size(), "HOSTILE") + " LEFT"


## Where the view points: [{cell: Vector3i, h: metres above that square's floor, label: String,
## tone: "gold" | "red" | "cyan"}], or {extract: true} for the extraction zone. `fog`: whether the
## view hides what the crew hasn't seen.
## Labels start with "★ <WHAT>" and name the person or thing where there is one ("★ TARGET · MARA
## VOSS"); the view adds the distance. "unit": the unit a mark is over, if any. A module whose
## target moves marks where the crew last knew them to be (`_sighted`) while fog is on.
func marks(_fog: bool) -> Array:
	return []


## AI: extra wish for a guard to stand on `cell` (snatch: chase the carrier, mind the package).
func ai_pull(_u: Dictionary, _cell: Vector3i) -> float:
	return 0.0


## AI: how much more a guard wants to shoot `t` (snatch: the carrier).
func ai_target_mult(_t: Dictionary) -> float:
	return 1.0


## AI: the objective's own move for guard `u` on its turn, before it fights (defend: an attacker
## beside the asset with nobody worth shooting wrecks it). True if it spent the turn.
func ai_act(_u: Dictionary) -> bool:
	return false


## Whether the site's posts are manned at setup (Encounter.setup): false for a job where the crew
## is the one holding the place (defend: the opposition comes in waves instead).
func manned() -> bool:
	return true


## Where a ward (a freed captive, the escorted client: Encounter.is_hostage) is headed, for
## AI.follow: [] for the extraction zone.
func ward_goal() -> Array:
	return []


## Squares the view tints on the floor as the objective's ground (defend's zone, escort's
## rendezvous), like the extraction squares: [{cells: Array of Vector3i, tone}], or [].
func zones() -> Array:
	return []


## Auto-play (the soak's stand-in for the player): where crew member `u` heads, as an Array of
## squares ([] to just fight), or null for the driver's own reading of the objective's state.
func crew_goal(_u: Dictionary) -> Variant:
	return null


## The interact slot's title and glyph for one of actions() (Hud.interact_here).
func action_title(action: String) -> String:
	return action.to_upper()


func action_glyph(action: String) -> String:
	return action


## The end of the Eye-Dee log line when the target File is reached in the NET (the node `node`
## and `structure` fields name it): a data theft downloads it.
func net_line() -> String:
	return ": the target data, downloaded"


## The unit the objective is about (the mark, the captive), or -1. For cameras and review shots.
func focus_unit() -> int:
	return -1


## The square the objective is about (the package, the machine), or (-1, -1, -1).
func focus_cell() -> Vector3i:
	return Vector3i(-1, -1, -1)


## The squares the crew walks to for the job (the walking cap, WALK_CAP): a standable square on or
## beside the focus unit or the focus square. [] for a job with no one place (a gang hit).
func goal_cells() -> Array:
	var at := focus_cell()
	var fu := focus_unit()
	if fu >= 0 and fu < e.units.size():
		at = e.units[fu].pos
	return stand_round(e, at)


## `at` and the squares round it a unit can stand on ([] for no square): a machine or a terminal on
## its own square is worked from beside it.
static func stand_round(enc: Encounter, at: Vector3i) -> Array:
	if at.x < 0:
		return []
	var out: Array = []
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var v := Vector3i(at.x + dx, at.y + dy, at.z)
			if enc.m.inb(v.x, v.y) and enc.m.walkable(v.z, Vector2i(v.x, v.y)):
				out.append(v)
	return out


## The walk to `v` the cap counts (WALK_CAP): `field`'s cost there plus FLOOR_WALK a floor from the
## street. Far past the cap when `field` doesn't reach it.
static func walk_cost(field: Dictionary, v: Vector3i, street: int) -> int:
	return int(field.get(v, 1 << 20)) + FLOOR_WALK * absi(v.z - street)


## Within the cap (WALK_CAP, less PLACE_MARGIN) by `field`: where a placer may put the job.
static func in_reach(field: Dictionary, v: Vector3i, street: int) -> bool:
	return walk_cost(field, v, street) <= WALK_CAP - PLACE_MARGIN


## The shortest counted walk (walk_cost) from `field`'s sources to any of `cells`; far past the
## cap when none is reached.
static func nearest_walk(field: Dictionary, cells: Array, street: int) -> int:
	var best := 1 << 20
	for v in cells:
		best = mini(best, walk_cost(field, v, street))
	return best


# --- Extraction (every job: owner, playtest v0.10.1) -------------------------------------------
# The job done never ends the gig on the spot: Encounter sets o.extract (and o.done) the first time
# check_end() says "won", and the gig is won when every crew member still standing is in the
# extraction zone (Encounter._check_end). From then the round tab's step, the marker and the
# crew's goal are the way out. The framework reads these, never the hooks they wrap.

## The job is done and only getting out is left.
func extracting() -> bool:
	return bool(o.get("extract", false))


## The round tab's step: current_step() until the job is done, then the way out.
func step() -> String:
	if e.state != "playing":   # over: never a step still to take (playtest: a lost defend read REACH EXTRACTION)
		return {"won": "GIG COMPLETE", "fled": "WITHDREW"}.get(e.state, "GIG FAILED")
	return "REACH EXTRACTION" if extracting() else current_step()


## A line of the job's own for the round tab, under the step ("TARGET ESCAPES IN 3": a mark on
## the run), or "" for none.
func shape_line() -> String:
	return ""


## The marks the view draws: marks() until the job is done, then the extraction zone.
func shown_marks(fog: bool) -> Array:
	return [_extract_mark()] if extracting() else marks(fog)


## Squares a crew member stands on to be out: the extraction zone; an escort through to a
## rendezvous at the map's edge also leaves by it (exit_cells override).
func exit_cells() -> Array:
	return e.extract_cells.keys()


# --- Where the objective is (ObjectiveSpots) ---------------------------------------------

## The objective's square for `role` (vip, captive, package, machine: the roles a set piece's
## anchors name). A gig that draws spots (Encounter.spots: campaign gigs and dev maps) draws one
## of this kind's spot types (ObjectiveSpots), unless the map is a set piece (its anchors are
## authored) or the draw lands on "secure"; otherwise the target building's most secure square
## (Encounter.secure_cell), as before. Records o.spot (the spot type) and logs the fixer's intel.
func place(role: String, target_sid: int, origin: Vector2i, need := "stand", min_room := 0) -> Vector3i:
	if e.spots and String(e.m.params.get("setpiece", "")) == "":
		var p := ObjectiveSpots.pick(e, String(o.kind), target_sid, origin, need, null, [], [e.spot_force] if e.spot_force != "" else [])
		if not p.is_empty() and String(p.spot) != "secure":
			o["spot"] = String(p.spot)
			return p.cell
	o["spot"] = "secure"
	return e.secure_cell(target_sid, origin, role, min_room)


## The fixer's word on where it is, for the log: "Intel: the package is in the loading bay."
func intel_line(what: String) -> void:
	var b := ObjectiveSpots.brief(String(o.get("spot", "")))
	if b != "" and e.spots:
		e.say("Intel: %s is %s." % [what, b])


## Intel Moves (Twist, SPM p.76): what the job is about shifts mid-gig to another spot. Returns
## {cell, what, spot} when it moved (the view's marker follows: Twist's event names the square), {}
## when this job has nothing that can move now. Default: nothing moves.
func relocate(_dice: Dice) -> Dictionary:
	return {}


## A fresh spot for relocate(): one of this kind's spot types again, at least 8 squares' walk
## from `from` ({} when none fits). `need` as for place.
func _new_spot(dice: Dice, from: Vector3i, need := "stand") -> Dictionary:
	var tsid := -1
	for st in e.m.structures:
		if st.target:
			tsid = int(st.id)
	var origin: Vector2i = Vector2i(e.extract_cells.keys()[0].x, e.extract_cells.keys()[0].y) if not e.extract_cells.is_empty() else Vector2i.ZERO
	var w := ObjectiveSpots.weights(String(o.kind), String(e.m.structures[tsid].get("site", "")) if tsid >= 0 else "")
	var others: Array = w.keys().filter(func(k): return String(k) != String(o.get("spot", "")))
	var p := ObjectiveSpots.pick(e, String(o.kind), tsid, origin, need, dice, [from], others)
	if p.is_empty():
		p = ObjectiveSpots.pick(e, String(o.kind), tsid, origin, need, dice, [from])
	return p


# --- Helpers ---------------------------------------------------------------------------

func done() -> bool:
	return bool(o.get("done", false))


## "1 ROUND", "3 ROUNDS": a count and its noun, for the HUD's steps.
static func count_text(n: int, noun: String) -> String:
	return "%d %s%s" % [n, noun, "" if n == 1 else "S"]


## What the job is about, upper case for markers and the HUD ("PROTOTYPE"), or `fallback`: the
## gig's focus item (MissionBuilder; GigSetup.name_focus sets o.item), when it has one.
func item_marker(fallback: String) -> String:
	var it: Variant = o.get("item")
	return String(it.get("marker", "")) if it is Dictionary and String(it.get("marker", "")) != "" else fallback


## The focus item in a log line ("tech prototype"), or `fallback`.
func item_short(fallback: String) -> String:
	var it: Variant = o.get("item")
	return String(it.get("short", "")) if it is Dictionary and String(it.get("short", "")) != "" else fallback


## Every guard down: the job's done (elimination). Their backup still on its way doesn't count as
## cleared (HOUSE-RULE: the place isn't clear while more of them are coming).
func _cleared() -> String:
	if e.opfor().is_empty() and e.backup_in <= 0:
		e.say("All guards are down.")
		return "won"
	return ""


## The active unit is crew, it's their turn, and they're standing at or next to `cell`.
func _crew_beside(cell: Vector3i) -> bool:
	return not e.cur.is_empty() and int(e.cur.team) == Encounter.CREW and (e.cur.pos == cell or e.adjacent(e.cur.pos, cell))


## Whether the crew can see unit `u` right now.
func _in_sight(u: Dictionary) -> bool:
	return e.vision != null and e.vision.visible.has(u.pos)


## Crew intel on unit `u`: records where they stand while the crew sees them, in o.seen (id →
## square). Returns the last known square, or `fallback` when there's none yet (no sighting).
func _sighted(u: Dictionary, fallback := Vector3i(-1, -1, -1)) -> Vector3i:
	if not o.has("seen"):
		o["seen"] = {}
	if _in_sight(u):
		o.seen[int(u.id)] = u.pos
	return o.seen.get(int(u.id), fallback)


func _extract_mark() -> Dictionary:
	return {"extract": true, "label": "EXTRACT", "tone": "gold"}


## Spend the active unit's Action; {ok: false} if it's gone.
func _use_action() -> Dictionary:
	if not e.turn.use_action():
		return {"ok": false, "reason": "no action left"}
	return {"ok": true}
