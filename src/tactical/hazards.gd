class_name Hazards
extends RefCounted
## Terrain hazards in an encounter (data/gen/hazards.json; placed by HazardGen as TacMap.hazards,
## drawn by HazardFx). Rules only, every roll on the encounter's Dice:
## - water: flooded squares cost 2 squares of movement a square, swimming's rate (CPR core p.169);
##   Web Foot negates it (p.366, Combatant.swims_free, Nav.swim_free). Walking in puts out a fire on
##   you (HOUSE-RULE: common sense).
## - fire: step in, or end your Turn in it, and you are On Fire, Mild (2 direct to HP at the end of
##   each Turn until an Action puts it out, p.180; Combatant.burning, Encounter.end_turn).
## - radiation: end your Turn in a hot zone and you take Mild On Fire's 2 direct to HP; nothing to
##   put out (p.181). A Radiation Suit (p.339) keeps it off (Combatant.immune_to "radiation").
## - toxic: step in, or end your Turn in it: Resist Torture/Drugs DV11 or 1d6 direct to HP (p.181,
##   Mild poison: toxic waste), at most once a Turn; Nasal Filters, an Independent Air Supply or an
##   anti-smog mask keep it off (p.352, p.363: inhaled).
## Falls (p.181) are Encounter.fall; darkness is Encounter.blacked_out.

const HARMFUL := ["fire", "radiation", "toxic"]
## How much a square of each hazard weighs for the AI choosing where to stand or walk (in squares of
## walking: a fire square is worth a long way round).
const AVOID := {"fire": 10.0, "radiation": 6.0, "toxic": 7.0}


static func db() -> Dictionary:
	return RulesDB.gen("hazards.json")


static func kind_def(kind: String) -> Dictionary:
	return (db().get("kinds", {}) as Dictionary).get(kind, {})


static func kinds() -> Array:
	return (db().get("kinds", {}) as Dictionary).keys()


## Does `kind` hurt `c` (nobody is immune to fire; a suit or filters keep the rest off)?
static func hurts(c: Combatant, kind: String) -> bool:
	if not kind in HARMFUL:
		return false
	var imm := String(kind_def(kind).get("immune", ""))
	return imm == "" or c == null or not c.immune_to(imm)


## Movement to step onto a square of `kind` (1 for none): water's 2, 1 with Web Foot.
static func step_cost(kind: String, swim_free: bool) -> int:
	if kind == "water" and not swim_free:
		return int(kind_def("water").get("move", 2))
	return 1


## The squares unit `u` would rather not walk through or stand on, and how much each weighs
## (Encounter's path planning, AI scoring): harmful hazards that hurt it.
static func avoid_for(e: Encounter, u: Dictionary) -> Dictionary:
	var out := {}
	if u.is_empty() or e.m.hazards.is_empty():
		return out
	var c: Combatant = u.c
	for v in e.m.hazards:
		var k := String(e.m.hazards[v])
		if hurts(c, k):
			out[v] = float(AVOID.get(k, 0.0))
	return out


## `u` steps onto `v` (a move, a drag, a throw).
static func on_enter(e: Encounter, u: Dictionary, v: Vector3i) -> void:
	var k := e.m.hazard(v)
	match k:
		"water":
			if u.c.burning > 0 and bool(kind_def("water").get("puts_out_fire", true)):
				u.c.burning = 0
				e.events.append({"type": "put_out", "unit": u.id, "water": true})
				e.say("%s wades in and the flames go out." % u.c.display_name)
		"fire":
			_ignite(e, u)
		"toxic":
			_toxic(e, u)


## The end of `u`'s Turn where it stands (Encounter.end_turn, before the flames' damage).
static func end_of_turn(e: Encounter, u: Dictionary) -> void:
	if u.c.dead:
		return
	match e.m.hazard(u.pos):
		"fire":
			_ignite(e, u)
		"radiation":
			if hurts(u.c, "radiation"):
				var dmg := int(kind_def("radiation").get("damage", 2))
				var b0: int = u.c.wound_state()
				u.c.hp -= dmg
				e.events.append({"type": "harm", "unit": u.id, "damage": dmg, "source": "RADIATION", "wound_before": b0, "wound_after": u.c.wound_state()})
				e.say("%s takes %d from the radiation." % [u.c.display_name, dmg])
		"toxic":
			_toxic(e, u)


static func _ignite(e: Encounter, u: Dictionary) -> void:
	var b := int(kind_def("fire").get("burning", 2))
	if u.c.burning >= b or u.c.dead:
		return
	u.c.burning = b
	e.events.append({"type": "ignite", "unit": u.id})
	e.say("%s catches fire." % u.c.display_name)


## One Resist Torture/Drugs Check a Turn against the spill's fumes (p.181).
static func _toxic(e: Encounter, u: Dictionary) -> void:
	if u.c.dead or not hurts(u.c, "toxic"):
		return
	var key := [int(u.id), e.init.round_num if e.init else 0]
	if e._toxic_checks.has(key):
		return
	e._toxic_checks[key] = true
	var d := kind_def("toxic")
	var base: int = u.c.skill_base(String(d.get("skill", "resist_torture_drugs"))) - u.c.action_penalty()
	var ck := Check.vs_dv(e.dice, base, int(d.get("dv", 11)))
	if ck.success:
		e.say("%s holds their breath through the fumes." % u.c.display_name)
		return
	var dmg := e.dice.roll(int(d.get("dice", 1)), 6)
	var b0: int = u.c.wound_state()
	u.c.hp -= dmg
	e.events.append({"type": "harm", "unit": u.id, "damage": dmg, "source": "TOXIC", "wound_before": b0, "wound_after": u.c.wound_state()})
	e.say("%s chokes on the fumes · %d to HP" % [u.c.display_name, dmg])


# --- Text (player-facing: no cites) -----------------------------------------------------------

## The hover card's head ("FIRE") and body for a hazard kind.
static func short(kind: String) -> String:
	return String(kind_def(kind).get("short", kind.to_upper()))


static func tip(kind: String) -> String:
	return String(kind_def(kind).get("tip", ""))


## One warning line for a move's hover card: what the path walks into ("" none). `c` decides
## whether it hurts (a suit, filters) and whether water slows them (Web Foot).
static func path_warning(m: TacMap, path: Array, c: Combatant) -> String:
	var seen := {}
	for v in path:
		var k := m.hazard(v)
		if k != "":
			seen[k] = true
	var parts: Array[String] = []
	if seen.has("fire"):
		parts.append("through fire: you'll catch fire")
	if seen.has("toxic") and hurts(c, "toxic"):
		parts.append("through toxic fumes")
	if path.size() > 0 and m.hazard(path[-1]) == "radiation" and hurts(c, "radiation"):
		parts.append("ends in radiation")
	if seen.has("water") and not (c != null and c.swims_free()):
		parts.append("through water: double cost")
	return "" if parts.is_empty() else "Path " + ", ".join(parts)
