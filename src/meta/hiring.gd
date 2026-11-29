class_name Hiring
extends RefCounted
## The Fixers Call (owner verdict 2026-11-29, concept A): recruits come through the fixers the crew
## has worked for. Data: data/gen/hiring.json (every number a HOUSE-RULE: the book prices no hire).
##
## A pitch is one fixer's word about one recruit: a Combatant (Campaign.recruits) and beside it, at
## the same index, a Dictionary (Campaign.pitches):
##   {fixer_id, fixer, rank, role, method, pool, short, pitch, venue, district, known: [line keys],
##    met: bool, meet: {} | {by, success}, fee, cut, turnover, pronoun}
## `short` is the inbox line and `pitch` the fixer's message, both in the fixer's voice by their
## Role Rank (street, trade, class); `known` the Lifepath lines the fixer knows (Lifepath.lines
## keys), the rest shown hidden until MEET THEM; `fee` the recruit's signing fee and `cut` the
## fixer's, paid together at signing; `turnover` the board turnover it came with (it expires at the
## next: Campaign.refresh_board).

const PRONOUNS := {"femme": ["her", "her"], "masc": ["him", "his"], "nonbinary": ["them", "their"]}


static func db() -> Dictionary:
	return RulesDB.gen("hiring.json")


## The tier a fixer of Role Rank `rank` sends from: {method, pool, fee, rep: [lo, hi], known}.
static func tier(rank: int) -> Dictionary:
	var list: Array = db().tiers.list
	for t in list:
		if rank >= int(t.ranks[0]) and rank <= int(t.ranks[1]):
			return t
	return list[0] if rank < int(list[0].ranks[0]) else list[-1]


## The fixer's voice: "street", "trade" or "class".
static func band(rank: int) -> String:
	for b in db().voice.bands:
		if rank >= int(b[0]) and rank <= int(b[1]):
			return String(b[2])
	return "trade"


## The Roles a fixer's trade points at, one entry per tag that points there (so a fixer with two
## combat tags is twice as likely to send a Solo); all four when none does.
static func roles_for(fx: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var trades: Dictionary = db().trades
	for tag in fx.get("deals_in", []):
		for role in trades:
			if String(role).begins_with("_"):
				continue
			if String(tag) in (trades[role] as Array):
				out.append(String(role))
	if out.is_empty():
		for role in trades:
			if not String(role).begins_with("_"):
				out.append(String(role))
	return out


## The recruit's signing fee: the tier's, plus per_rep for each point of Reputation.
static func signing_fee(t: Dictionary, rep: int) -> int:
	return int(t.fee) + int(db().fees.per_rep) * maxi(0, rep)


## The fixer's cut for a Rank `rank` fixer.
static func cut(rank: int) -> int:
	return int(db().fees.per_rank) * maxi(0, rank)


## The least a pitch from any of `fixer_ids` can cost at signing (its tier's fee at its lowest
## Reputation, plus the fixer's cut); -1 with none of them a known fixer. Campaign.check_over.
static func least_cost(fixer_ids: Array) -> int:
	var id := cheapest_fixer(fixer_ids)
	return -1 if id == "" else least_cost_of(World.fixer(id))


## The least a pitch from fixer `fx` can cost at signing.
static func least_cost_of(fx: Dictionary) -> int:
	var rank := int(fx.get("rank", 1))
	var t := tier(rank)
	return signing_fee(t, int((t.rep as Array)[0])) + cut(rank)


## Which of `fixer_ids` sends the cheapest word (the first of them on a tie); "" with none of them
## a known fixer.
static func cheapest_fixer(fixer_ids: Array) -> String:
	var best := ""
	var best_c := -1
	for id in fixer_ids:
		var fx := World.fixer(String(id))
		if fx.is_empty():
			continue
		var c := least_cost_of(fx)
		if best_c < 0 or c < best_c:
			best = String(id)
			best_c = c
	return best


## What a pitch costs at signing: fee plus cut.
static func cost(p: Dictionary) -> int:
	return int(p.get("fee", 0)) + int(p.get("cut", 0))


## Where the fixer sets the meeting: their canon place (fixers.json location), else their district.
static func venue(fx: Dictionary) -> String:
	var l := World.location(String(fx.get("location", "")))
	if not l.is_empty() and String(l.get("name", "")) != "":
		return String(l.name)
	var did := String(fx.get("district", ""))
	return String(db().voice.venue_default).replace("{district}", String(World.district(did).get("name", "Night City")))


## One fixer's pitch: [recruit, pitch dictionary]. `taken`: names in use; `look`: the recruit's look
## seed; `turnover`: the board turnover it comes with; `lowest`: the recruit comes at the tier's
## lowest Reputation, so the pitch costs exactly what least_cost names for this fixer (the word a
## wiped crew is guaranteed: Campaign.ensure_hire).
static func pitch(dice: Dice, fx: Dictionary, taken: Array, look: int, turnover: int, lowest := false) -> Array:
	var rank := int(fx.get("rank", 1))
	var roles := roles_for(fx)
	var role := roles[dice.d(roles.size()) - 1]
	var t := tier(rank)
	var info := {}
	var c := Recruit.generate(dice, role, String(t.method), "", taken, look, int(t.pool) if int(t.pool) > 0 else Recruit.PACKAGE_POOL, info)
	var rep: Array = t.rep
	c.reputation = int(rep[0]) + dice.d(int(rep[-1]) - int(rep[0]) + 1) - 1
	if lowest:
		c.reputation = int(rep[0])
	c.lifepath = Lifepath.roll(dice, String(info.get("culture", "")), taken + [c.display_name, c.real_name])
	var keys := Lifepath.keys(c.lifepath)
	var known: Array = []
	var pool := keys.duplicate()
	for i in mini(int(t.known), pool.size()):
		var k: String = pool[dice.d(pool.size()) - 1]
		pool.erase(k)
		known.append(k)
	known.sort_custom(func(a, b): return keys.find(a) < keys.find(b))
	var p := {"fixer_id": String(fx.get("id", "")), "fixer": String(fx.get("name", "A fixer")), "rank": rank, "role": role,
		"method": String(t.method), "pool": int(t.pool), "venue": venue(fx), "district": String(fx.get("district", "")),
		"known": known, "met": false, "meet": {}, "fee": signing_fee(t, c.reputation), "cut": cut(rank), "turnover": turnover,
		"pronoun": String(info.get("gender", "nonbinary"))}
	var b := band(rank)
	var short: Dictionary = db().voice.short[role]
	p["short"] = _pick(dice, short[b])
	p["pitch"] = compose(dice, c, p)
	return [c, p]


## The fixer's message: an opener in their voice, a line on what the recruit does, a hook from a
## Lifepath line the fixer knows (an Enemy first, else the life goal), and where to meet.
static func compose(dice: Dice, c: Combatant, p: Dictionary) -> String:
	var v: Dictionary = db().voice
	var b := band(int(p.rank))
	var parts: Array = [_pick(dice, v.open[b]), _pick(dice, v.role[String(p.role)])]
	var known: Array = p.get("known", [])
	var en := Lifepath.enemies(c.lifepath)
	var hook := ""
	for i in en.size():
		if "enemy%d" % i in known:
			hook = _pick(dice, v.hook.enemy).replace("{enemy}", Lifepath.enemy_phrase(en[i]))
			break
	if hook == "" and "goal" in known:
		var g := Lifepath.text("goal", String(c.lifepath.get("goal", "")))
		if g != "":
			hook = _pick(dice, v.hook.goal).replace("{goal}", g.left(1).to_lower() + g.substr(1))
	if hook != "":
		parts.append(hook)
	parts.append(_pick(dice, v.close[b]))
	return fill(" ".join(parts), c, p)


## `s` with {handle}, {them}, {their}, {venue} and {fixer} filled for this pitch; a sentence that
## starts with a placeholder keeps its capital.
static func fill(s: String, c: Combatant, p: Dictionary) -> String:
	var pr: Array = PRONOUNS.get(String(p.get("pronoun", "")), PRONOUNS.nonbinary)
	var venue_s := String(p.get("venue", ""))
	var out := s.replace("{handle}", c.display_name).replace("{them}", String(pr[0])).replace("{their}", String(pr[1])).replace("{fixer}", String(p.get("fixer", "")))
	out = out.replace(". {venue}", ". " + cap(venue_s))
	if out.begins_with("{venue}"):
		out = cap(venue_s) + out.substr(7)
	return out.replace("{venue}", venue_s)


## "HER", "HIM" or "THEM": the object pronoun for MEET THEM and the dossier.
static func object_pronoun(p: Dictionary) -> String:
	return String((PRONOUNS.get(String(p.get("pronoun", "")), PRONOUNS.nonbinary) as Array)[0])


## Who on `crew` reads the recruit at MEET THEM: the best at the meet skill (Human Perception) who
## can act. Null with nobody.
static func reader(crew: Array) -> Combatant:
	var skill := String(db().meet.skill)
	var best: Combatant = null
	for c in crew:
		if c.dead or not c.can_act():
			continue
		if best == null or c.skill_base(skill) > best.skill_base(skill):
			best = c
	return best


## The Lifepath lines of pitch `p`'s recruit `c` as the dossier shows them: each line with `known`
## (the fixer told, or the meeting showed it).
static func dossier_lines(c: Combatant, p: Dictionary) -> Array[Dictionary]:
	var known: Array = p.get("known", [])
	var out: Array[Dictionary] = []
	for l in Lifepath.lines(c.lifepath):
		var d := l.duplicate()
		d["known"] = String(l.key) in known
		out.append(d)
	return out


static func _pick(dice: Dice, list: Array) -> String:
	return String(list[dice.d(list.size()) - 1]) if not list.is_empty() else ""


static func cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1) if s != "" else s
