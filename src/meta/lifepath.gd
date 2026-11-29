class_name Lifepath
extends RefCounted
## A character's Lifepath (CPR core p.43-50, RULES-UNVERIFIED pages; data/rules/lifepath.json,
## generated from docs/rules/lifepath.md): where they come from, who they are, and the people in
## their life. Rolled for every recruit (Hiring.pitch) and saved on the Combatant (`lifepath`).
##
## Shape (every value a string id from its table, so a save holds no numbers):
##   {origin, personality, values, feelings, family, childhood, crisis, goal,
##    friends: [{who, name}], enemies: [{who, cause, backing, name, faction, turf}], loves: [{end}]}
## An Enemy's `faction` is a World faction id ("" for a personal enemy) and `turf` a district id
## (their home: a personal enemy's patch; a faction's Enemy also counts its territory, turf_of).
## {} is a character without one (an NPC; an older save's crew before the migration rolled them).
##
## In play only Enemies matter (Campaign._enemy_hook): the rest is flavour on the dossier.

## The single-roll tables in the order the dossier shows them.
const TRAITS := ["personality", "values", "feelings", "goal"]


static func db() -> Dictionary:
	return RulesDB.load_json("lifepath.json")


static func table(tid: String) -> Dictionary:
	return (db().tables as Dictionary).get(tid, {})


## The row of table `tid` whose id is `id` ({} none).
static func row(tid: String, id: String) -> Dictionary:
	for r in table(tid).get("rows", []):
		if String(r.id) == id:
			return r
	return {}


## The player-facing text of row `id` in `tid` ("" unknown).
static func text(tid: String, id: String) -> String:
	return String(row(tid, id).get("text", ""))


## Roll a d10 on table `tid`: the row id.
static func pick(dice: Dice, tid: String) -> String:
	var n := dice.d(10)
	for r in table(tid).get("rows", []):
		if n >= int(r.roll[0]) and n <= int(r.roll[1]):
			return String(r.id)
	return ""


## How many entries a character rolls on `tid` (its `dice`: "d10-7" is 1d10 - 7, none below 1).
static func count(dice: Dice, tid: String) -> int:
	var spec := String(table(tid).get("dice", ""))
	if spec.begins_with("d10-"):
		return maxi(0, dice.d(10) - int(spec.substr(4)))
	return 1


## The origin row for a name's culture (Names cultures; HOUSE-RULE in the doc: the name and the
## origin agree, so the origin is not rolled). "" when no row lists it.
static func origin_for(culture: String) -> String:
	for r in table("origin").get("rows", []):
		if culture in (r.get("cultures", []) as Array):
			return String(r.id)
	return ""


## A Lifepath. `culture`: the culture of the character's name (their origin; rolled when no row
## lists it); `taken`: names already in use, which the people in their life don't repeat.
static func roll(dice: Dice, culture := "", taken: Array = []) -> Dictionary:
	var lp := {}
	var o := origin_for(culture)
	lp["origin"] = o if o != "" else pick(dice, "origin")
	for tid in ["childhood", "family", "crisis"] + TRAITS:
		lp[tid] = pick(dice, tid)
	var names := taken.duplicate()
	var friends: Array = []
	for i in count(dice, "friends"):
		var nm := Names.full_name(dice, "", "", names)
		names.append(nm)
		friends.append({"who": pick(dice, "friends"), "name": nm})
	lp["friends"] = friends
	var enemies: Array = []
	for i in count(dice, "enemies"):
		var nm := Names.full_name(dice, "", "", names)
		names.append(nm)
		enemies.append(enemy(dice, nm))
	lp["enemies"] = enemies
	var loves: Array = []
	for i in count(dice, "loves"):
		loves.append({"end": pick(dice, "loves")})
	lp["loves"] = loves
	return lp


## One Enemy named `nm`: who, what started it, what they can bring, and the faction and turf that
## follow from those. HOUSE-RULE readings of the book's rolls for the game's world: a whole gang
## behind them (or a boosterganger) is one of Night City's gangs that holds ground; a corp behind
## them (or a corporate exec) one of the corps the board can send the crew against; a city official
## the NCPD; anyone else is personal, and their turf is a district of the city (their home).
static func enemy(dice: Dice, nm: String) -> Dictionary:
	var who := pick(dice, "enemies")
	var cause := pick(dice, "enemy_cause")
	var backing := pick(dice, "enemy_backing")
	var backed := String(row("enemy_backing", backing).get("backed", "none"))
	var fid := ""
	if backed == "gang" or who == "booster":
		fid = _pick_faction(dice, "gang")
	elif backed == "corp" or who == "corp_exec":
		fid = _pick_faction(dice, "corp")
	elif who == "official" and World.has_faction("ncpd"):
		fid = "ncpd"
	var turf := ""
	var land: Array = World.faction(fid).get("territory", []) if fid != "" else []
	if not land.is_empty():
		turf = String(land[dice.d(land.size()) - 1])
	else:
		var ds: Array = World.districts().keys().filter(func(d): return not String(d) in Campaign.NO_GIGS)
		if not ds.is_empty():
			turf = String(ds[dice.d(ds.size()) - 1])
	return {"who": who, "cause": cause, "backing": backing, "name": nm, "faction": fid, "turf": turf}


## A faction of `kind` for an Enemy: gangs that hold territory, corps the board offers work
## against (their `gigs`), each with a roster to send.
static func _pick_faction(dice: Dice, kind: String) -> String:
	var ids: Array = []
	for id in World.factions():
		var f: Dictionary = World.factions()[id]
		if String(f.get("kind", "")) != kind or not (f.get("roster", {}) as Dictionary).has("blocks"):
			continue
		if kind == "gang" and (f.get("territory", []) as Array).is_empty():
			continue
		if kind == "corp" and (f.get("gigs", []) as Array).is_empty():
			continue
		ids.append(String(id))
	return String(ids[dice.d(ids.size()) - 1]) if not ids.is_empty() else ""


# --- Reading it -------------------------------------------------------------------------------

static func enemies(lp: Dictionary) -> Array:
	return lp.get("enemies", []) if lp.get("enemies") is Array else []


## Where an Enemy can be met: their faction's territory and their own patch.
static func turf_of(en: Dictionary) -> Array:
	var out: Array = []
	var fid := String(en.get("faction", ""))
	if fid != "":
		for d in World.faction(fid).get("territory", []):
			out.append(String(d))
	var home := String(en.get("turf", ""))
	if home != "" and not home in out:
		out.append(home)
	return out


## Is a gig against `factions` (its target, its guards) or in `district` one this Enemy turns up at?
static func enemy_matches(en: Dictionary, factions: Array, district: String) -> bool:
	var fid := String(en.get("faction", ""))
	if fid != "" and fid in factions:
		return true
	return district != "" and district in turf_of(en)


## The Enemy as a phrase: "Dax Moreno, an old boss (Maelstrom)".
static func enemy_phrase(en: Dictionary) -> String:
	var s := "%s, %s" % [String(en.get("name", "someone")), text("enemies", String(en.get("who", "")))]
	var fid := String(en.get("faction", ""))
	if fid != "" and World.has_faction(fid):
		s += " (%s)" % World.display_name(fid)
	return s


## The dossier's lines, in order: [{key, label, text, kind}] (kind: "enemy" for an Enemy, else "").
## `key` names the line for what a fixer knows (Hiring): origin, family, the TRAITS, friend<n>,
## enemy<n>, love<n>.
static func lines(lp: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if lp.is_empty():
		return out
	var from := text("origin", String(lp.get("origin", "")))
	var raised := text("childhood", String(lp.get("childhood", "")))
	if raised != "":
		from += (", raised " if from != "" else "Raised ") + _lower_first(raised)
	out.append({"key": "origin", "label": String(table("origin").label), "text": from, "kind": ""})
	var fam := text("family", String(lp.get("family", "")))
	var crisis := text("crisis", String(lp.get("crisis", "")))
	out.append({"key": "family", "label": String(table("family").label), "text": fam + (". " + crisis if crisis != "" else ""), "kind": ""})
	for tid in TRAITS:
		out.append({"key": tid, "label": String(table(tid).label), "text": text(tid, String(lp.get(tid, ""))), "kind": ""})
	var fr: Array = lp.get("friends", []) if lp.get("friends") is Array else []
	for i in fr.size():
		out.append({"key": "friend%d" % i, "label": String(table("friends").label),
			"text": "%s, %s" % [String(fr[i].get("name", "")), _lower_first(text("friends", String(fr[i].get("who", ""))))], "kind": ""})
	var en := enemies(lp)
	for i in en.size():
		out.append({"key": "enemy%d" % i, "label": String(table("enemies").label),
			"text": "%s · %s" % [enemy_phrase(en[i]), text("enemy_cause", String(en[i].get("cause", "")))], "kind": "enemy"})
	var lv: Array = lp.get("loves", []) if lp.get("loves") is Array else []
	for i in lv.size():
		out.append({"key": "love%d" % i, "label": String(table("loves").label), "text": text("loves", String(lv[i].get("end", ""))), "kind": ""})
	return out


## The keys of `lp`'s lines (lines), in order.
static func keys(lp: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for l in lines(lp):
		out.append(String(l.key))
	return out


static func _lower_first(s: String) -> String:
	return s.left(1).to_lower() + s.substr(1) if s != "" else s
