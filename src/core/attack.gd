class_name Attack
extends RefCounted
## Resolves one attack check (one of up to ROF checks per Action) and previews its hit chance.
## Ranged p172-174, aimed shots p170, autofire p173, melee p176, damage & armor p186, crits p220.

enum Mode { SINGLE, AUTOFIRE, AIMED_HEAD, AIMED_LEG, AIMED_HELD }

const AIMED_PENALTY := 8  # p170
const MELEE_REACH_M := 2.0  # p176
const AUTOFIRE_AMMO := 10  # p173


static func is_aimed(mode: Mode) -> bool:
	return mode in [Mode.AIMED_HEAD, Mode.AIMED_LEG, Mode.AIMED_HELD]


## Attacker's STAT + Skill + modifiers for this attack.
static func attack_base(attacker: Combatant, weapon: Weapon, mode: Mode) -> int:
	var skill := "autofire" if mode == Mode.AUTOFIRE else weapon.skill()
	var base := attacker.skill_base(skill)
	base -= attacker.attack_penalty("melee" if weapon.is_melee() else "ranged")
	if is_aimed(mode):
		base -= AIMED_PENALTY
		base += attacker.cyber_fx_sum("aimed_bonus")  # Targeting Scope
	base += attacker.awareness_level("precision_attack")  # Solo (p146)
	base += weapon.attack_bonus()   # Excellent Quality +1 (p.342), exotic builds
	return base


## TeleOptics: +1 to a weapon's single shot or an Aimed Shot at a target 51 m/yds or further away
## (CPR core p.361). Autofire, shells and melee get nothing.
static func long_shot_bonus(attacker: Combatant, weapon: Weapon, mode: Mode, distance_m: float) -> int:
	if attacker == null or weapon.is_melee() or mode == Mode.AUTOFIRE:
		return 0
	var best := 0
	for fx in attacker._cyber_fx():
		if fx.has("long_shot_bonus") and distance_m >= float(fx.get("long_shot_m", 51)):
			best = maxi(best, int(fx.long_shot_bonus))
	return best


## Everything the UI needs before committing: legality, DV source and exact hit chance.
## Keys: ok, reason, base, dv (fixed DV or -1), defense_base (opposed or -1), chance.
## `mod`: a situational modifier on the attacker's base from the scene (the weather, Weather).
static func preview(attacker: Combatant, weapon: Weapon, defender: Combatant, mode: Mode, distance_m: float, mod := 0) -> Dictionary:
	var p := {"ok": false, "reason": "", "base": 0, "dv": -1, "defense_base": -1, "chance": 0.0}
	var nf := attacker.awareness_level("fumble_recovery") > 0
	var reason := _illegal_reason(weapon, mode, distance_m, attacker)
	if reason != "":
		p.reason = reason
		return p
	p.ok = true
	p.base = attack_base(attacker, weapon, mode) + mod + long_shot_bonus(attacker, weapon, mode, distance_m)

	var evasion := defender.skill_base("evasion") - defender.action_penalty()
	if weapon.is_melee():
		# Melee is always opposed by DEX + Evasion (p176).
		# HOUSE-RULE: a defender who can't act (unconscious) gets no Evasion, only the die.
		p.defense_base = evasion if defender.can_act() else 0
		p.chance = Check.chance_opposed(p.base, p.defense_base, nf)
		return p

	p.dv = RulesDB.range_dv(_range_key(weapon, mode), distance_m, mode == Mode.AUTOFIRE)
	p.chance = Check.chance_vs_dv(p.base, p.dv, nf)
	# REF 8+ defenders may dodge instead (p172). They do so whenever it lowers the hit chance.
	if defender.can_dodge_ranged():
		var dodge_chance := Check.chance_opposed(p.base, evasion, nf)
		if dodge_chance < p.chance:
			p.defense_base = evasion
			p.chance = dodge_chance
	return p


## Roll the attack and apply all consequences to `defender`. Consumes ammo.
## Result keys: ok, reason, hit, check, damage, faces, location, through, crits, dropped_item.
static func resolve(dice: Dice, attacker: Combatant, weapon: Weapon, defender: Combatant, mode: Mode, distance_m: float, mod := 0) -> Dictionary:
	var p := preview(attacker, weapon, defender, mode, distance_m, mod)
	var r := {"ok": p.ok, "reason": p.reason, "hit": false, "check": null, "damage": 0, "faces": PackedInt32Array(),
		"location": "head" if mode == Mode.AIMED_HEAD else "body", "through": 0, "crits": [], "dropped_item": false, "dodged": false}
	if not p.ok:
		return r
	if weapon.uses_ammo():
		weapon.spend(weapon.autofire_ammo() if mode == Mode.AUTOFIRE else 1)

	var check: Check
	var nf := attacker.awareness_level("fumble_recovery") > 0
	if p.defense_base >= 0:
		check = Check.opposed(dice, p.base, p.defense_base, nf)
	else:
		check = Check.vs_dv(dice, p.base, p.dv, nf)
	r.check = check
	_maybe_jam(weapon, check, r)
	r.hit = check.success
	r.dodged = p.defense_base >= 0 and not weapon.is_melee() and not r.hit  # for the "DODGE" callout
	_self_effects(attacker, weapon, r)
	if not r.hit:
		return r
	var fx := weapon.fx()
	if fx.get("no_damage", false):   # Air Pistol, Microwaver, Shrieker: the hit is the effect (p347-349)
		r["no_damage"] = true
		on_hit_effects(dice, weapon, defender, r)
		return r

	var crit_trigger := false
	if mode == Mode.AUTOFIRE:
		var faces := dice.roll_each(2, 6)
		r.faces = faces
		r.damage = (faces[0] + faces[1]) * mini(check.total - check.dv, weapon.autofire_mult())
		crit_trigger = faces[0] == 6 and faces[1] == 6
	else:
		var faces := dice.roll_each(weapon.dice(), 6)
		r.faces = faces
		for f in faces:
			r.damage += f
		crit_trigger = faces.count(6) >= 2

	# Solo Spot Weakness: +damage before armor on the first successful attack each Round (p146).
	var sw := attacker.awareness_level("spot_weakness")
	if sw > 0 and not attacker.spot_weakness_used:
		attacker.spot_weakness_used = true
		r.damage += sw
	apply_damage(dice, defender, r, weapon.halves_sp(), mode == Mode.AIMED_HEAD, crit_trigger, fx)
	on_hit_effects(dice, weapon, defender, r)

	if r.through > 0:
		if mode == Mode.AIMED_HELD:
			r.dropped_item = true
		elif mode == Mode.AIMED_LEG and not (defender.has_injury("broken_leg") or defender.has_injury("dismembered_leg")):
			r.crits.append(defender.add_injury(RulesDB.crit_table("body")["8"], "body"))
	return r


## The most HP damage one hit of `weapon` can put through `defender`'s armour at `location` with
## its best roll (every die a 6; Autofire at its full multiplier, p173), Spot Weakness included
## (p146), after armour as apply_damage takes it (halved by melee, p176; ignored under a weapon's
## ignores_sp_below, p348-349). 0 for a weapon that does no damage (p347-349). Leaves out the
## 2-sixes Critical Injury (p220), which ignores armour: a 1-in-36 chance isn't a fighting threat.
static func best_through(attacker: Combatant, weapon: Weapon, defender: Combatant, location := "body") -> int:
	var fx := weapon.fx()
	if fx.get("no_damage", false):
		return 0
	var dmg := weapon.dice() * 6
	if weapon.autofire_mult() > 0:
		dmg = maxi(dmg, 12 * weapon.autofire_mult())
	dmg += attacker.awareness_level("spot_weakness")
	var sp := defender.sp(location)
	if sp < int(fx.get("ignores_sp_below", 0)):
		sp = 0
	if weapon.halves_sp():
		sp = ceili(sp / 2.0)
	return maxi(0, dmg - sp)


## Apply rolled damage `r.damage` at `r.location`. Fills r.through and r.crits.
## Used by attacks and by area effects (explosions) that hit a combatant.
## `fx` is the weapon's special rules (weapons.json): ignores_sp_below (Kendachi, EMG-86),
## no_ablate and non_lethal (stun weapons), no_crit_injury, burning (flamethrower).
static func apply_damage(dice: Dice, defender: Combatant, r: Dictionary, halve_sp: bool, head_aimed: bool, crit_trigger: bool, fx: Dictionary = {}) -> void:
	var was_mortal := defender.wound_state() == Combatant.Wound.MORTAL
	var sp := defender.sp(r.location)
	if sp < int(fx.get("ignores_sp_below", 0)):
		sp = 0   # armour under SP11 is ignored entirely (p348-349)
	if halve_sp:
		sp = ceili(sp / 2.0)  # p176
	var through := maxi(0, int(r.damage) - sp)
	if through > 0:
		if head_aimed:
			through *= defender.head_multiplier()  # p170, Cracked Skull p222
		if not fx.get("no_ablate", false):
			for k in maxi(1, int(fx.get("ablate_sp", 1))):   # Armor-Piercing ammo ablates 2 (p.345)
				defender.ablate(r.location)  # p186
		# Solo Damage Deflection (p146): reduces the first damage taken this Round.
		# Interpretation: applied to HP damage after armor and head multiplier.
		var dd := defender.awareness_level("damage_deflection")
		if dd > 0 and not defender.deflection_used:
			defender.deflection_used = true
			through = maxi(0, through - dd)
		defender.hp -= through
		if fx.get("non_lethal", false) and defender.hp < 1:   # stun weapons: out cold at 1 HP instead (p349)
			defender.hp = 1
			defender.unconscious = true
			r["stunned"] = true
		elif defender.hp < 1 and not defender.death_saves:   # HOUSE-RULE (NPC_FLATLINE): no Death Saves for NPCs
			defender.dead = true
		if int(fx.get("burning", 0)) > defender.burning:   # ignites; a weaker fire is replaced (p348)
			defender.burning = int(fx.burning)
			r["ignited"] = true
	r.through = through
	if fx.get("no_crit_injury", false):
		crit_trigger = false
		was_mortal = false   # "cannot cause a Critical Injury" (p347-349)

	# Crit on 2+ sixes regardless of SP (p220). Mortally Wounded targets also take a crit and +1 DSP
	# whenever damaged by an attack (p220). One crit per attack even if both apply.
	var damaged_while_mortal := was_mortal and through > 0
	if crit_trigger or damaged_while_mortal:
		var c := defender.suffer_crit(dice, "head" if head_aimed else "body")
		if not c.is_empty():
			r.crits.append(c)
	if damaged_while_mortal:
		defender.dsp += 1


## What a hit does besides damage: acid strips SP (Air Pistol, p347), a forced check against a
## condition (Shrieker: Damaged Ear, DV15 Resist Torture/Drugs; Microwaver: two pieces of
## cyberware out for a minute, DV15 Cybertech; p348-349). Fills r.status.
static func on_hit_effects(dice: Dice, weapon: Weapon, defender: Combatant, r: Dictionary) -> void:
	var fx := weapon.fx()
	for i in int(fx.get("acid_sp_ablate", 0)):   # HOUSE-RULE: the Air Pistol is sold loaded with acid
		defender.ablate(String(r.location))
	var st: Dictionary = fx.get("status", {})
	if not st.is_empty():
		apply_status(dice, defender, st, fx, r)


## A forced check against a condition (weapon hits, gas and flash grenades). Fills r.status (and
## r.crits). Statuses: damaged_ear (Shrieker), cyberware_disabled (Microwaver), flashbang (Damaged
## Eye and Ear for a minute, DV15, p.346), teargas (Damaged Eye for a minute, DV13, meat eyes only,
## p.347), poison and biotoxin (DV13 / DV15 or 2d6 / 3d6 straight to HP, meat only, p.345-346).
## Injuries these give carry no Bonus Damage and, if timed, wear off.
## Immunities (Combatant.immune_to, cyberware phase 2): a status that is one hazard (st.hazard: the
## Shrieker's loud noise, a gas grenade's cloud) doesn't touch anyone immune to it; a flashbang's two
## injuries are each a hazard (st.hazards: the flash blinds, the bang deafens, p.346): Anti-Dazzle
## stops the one (p.360), a Level Damper the other (p.361), both together the whole check.
static func apply_status(dice: Dice, defender: Combatant, st: Dictionary, fx: Dictionary, r: Dictionary) -> void:
	if not r.has("crits"):
		r["crits"] = []
	var crit_ids := status_crits(st, defender)
	if status_immune(st, fx, defender):
		r["status"] = {"name": String(st.name), "resisted": true, "immune": true}
		return
	var resist := Check.vs_dv(dice, defender.skill_base(String(st.check)) - defender.action_penalty(), int(st.dv))
	r["status"] = {"name": String(st.name), "resisted": resist.success}
	if resist.success:
		return
	var rounds: Variant = st.get("rounds")
	if int(st.get("hp_dice", 0)) > 0:   # poison, biotoxin: straight to HP, armor untouched (p.345-346)
		var dmg := dice.roll(int(st.hp_dice), 6)
		defender.hp -= dmg
		r["damage"] = int(r.get("damage", 0)) + dmg
		r.status["hp"] = dmg
	for cid in crit_ids:
		if defender.has_injury(String(cid)):
			continue
		var entry := _head_crit(String(cid))
		if entry.is_empty():
			continue
		var inj := defender.add_injury(entry, "head", false)
		if rounds != null:
			inj["expires_in"] = int(rounds)   # "for the next minute" (20 rounds of 3 s, p126)
		r.crits.append(inj)
	match String(st.name):
		"cyberware_disabled":
			# Any two pieces of cyberware (or carried electronics) go dead for a minute (p348); a limb
			# with Hardened Shielding and its options are immune (p.367). HOUSE-RULE (the GM picks the
			# two): pieces whose effect matters in a fight first, in install order, then any other.
			var hit := 0
			var cand: Array = microwaver_targets(defender)
			for p in cand:
				if hit >= int(fx.get("disable_count", 2)):
					break
				defender.cyber_off[Cyber.key(p)] = int(st.get("rounds", 20))   # a minute (p126: 3 s turns)
				hit += 1
			r.status["pieces"] = hit


## What a Microwaver hit can knock out, in the order the GM's pick takes them: every installed piece
## not already off and not in a limb with Hardened Shielding (CPR core p.367), those whose effect
## plays in a fight first (fx, or read by the rules by id: Level Damper, Interface Plugs, Subdermal Grip).
static func microwaver_targets(defender: Combatant) -> Array:
	var shielded: Array = defender.implants.filter(func(p): return String(p.id) == "hardened_shielding").map(func(p): return String(p.loc))
	var first: Array = []
	var rest: Array = []
	# Carried electronics too (p.348): a Netrunner's deck, unless its Hardened Circuitry (p.208-209) or the
	# arm it's built into protects it.
	var deck := Deck.emp_piece(defender)
	if not deck.is_empty() and not defender.cyber_off.has(Cyber.key(deck)):
		first.append(deck)
	for p in defender.implants:
		if String(p.loc) in shielded or defender.cyber_off.has(Cyber.key(p)):
			continue
		if String(p.id) == "cyberdeck" and Deck.has_hw(defender, "emp_proof"):
			continue
		var id := String(p.id)
		if not (Cyber.def(id).get("fx", {}) as Dictionary).is_empty() or id in ["level_damper", "interface_plugs", "subdermal_grip"]:
			first.append(p)
		else:
			rest.append(p)
	return first + rest


## The Critical Injuries status `st` would give `defender` on a failed check: its list (a Shrieker's
## Damaged Ear), less any whose hazard they're immune to (st.hazards: Anti-Dazzle, Level Damper).
static func status_crits(st: Dictionary, defender: Combatant) -> Array:
	var crit_ids: Array = st.get("crit_injuries", [])
	if String(st.name) == "damaged_ear":
		crit_ids = ["damaged_ear"]
	var hz: Dictionary = st.get("hazards", {})
	return crit_ids.filter(func(cid): return not hz.has(cid) or not defender.immune_to(String(hz[cid])))


## Whether status `st` (of an attack or grenade with fx `fx`) can't touch `defender` at all, so they
## make no check: teargas on two Cybereyes (p.347), poison on a machine (meat only, p.345-346), a
## hazard they're immune to (st.hazard), or every injury it gives one they're immune to (st.hazards).
static func status_immune(st: Dictionary, fx: Dictionary, defender: Combatant) -> bool:
	var mo: Variant = fx.get("meat_only", false)
	if mo is String and String(mo) == "eyes" and Cyber.no_meat_eyes(defender.implants):   # two Cybereyes: no meat eyes left
		return true
	if mo is bool and bool(mo) and not meat(defender):   # a turret has nothing to poison
		return true
	if String(st.get("hazard", "")) != "" and defender.immune_to(String(st.hazard)):
		return true
	return not (st.get("hazards", {}) as Dictionary).is_empty() and status_crits(st, defender).is_empty()


## Meat to poison: anyone but a machine (a turret, CPR core p.214): "anyone meat hit" (p.345-346).
static func meat(c: Combatant) -> bool:
	return c.role != "turret"


static func _head_crit(id: String) -> Dictionary:
	var t := RulesDB.crit_table("head")
	for k in t:
		if t[k] is Dictionary and String(t[k].get("id", "")) == id:
			return t[k]
	return {}


## Firing the Shrieker without ear protection gives the shooter a Damaged Ear (p349). Ear protection
## is anything that makes them immune to loud noise: a Level Damper (p.361) or Ear Protectors (p.352).
static func _self_effects(attacker: Combatant, weapon: Weapon, r: Dictionary) -> void:
	var ss: Dictionary = weapon.fx().get("self_status", {})
	if String(ss.get("name", "")) == "damaged_ear" and not attacker.immune_to("loud_noise") and not attacker.has_injury("damaged_ear"):
		attacker.add_injury(RulesDB.crit_table("head")["10"], "head", false)
		r["self_hurt"] = "damaged_ear"


## A Poor Quality weapon jams when the Attack Check's die shows a 1 (p.342). The attack still
## resolves (a natural 1 is a Critical Failure: it almost always misses anyway).
static func _maybe_jam(weapon: Weapon, check: Check, r: Dictionary) -> void:
	if check != null and weapon.jams_on_fumble() and check.natural == 1:
		weapon.jammed = true
		r["jammed"] = true


## Who can fire this weapon at all: BODY 11 for the heavy exotics unless mounted (p348-349), a
## smartgun link wired in for the Malorian 3516 (Interface Plugs or a Subdermal Grip, p348).
static func handling_reason(weapon: Weapon, attacker: Combatant) -> String:
	if attacker == null:
		return ""
	var fx := weapon.fx()
	if attacker.stat("BODY") < int(fx.get("min_body", 0)):
		return "needs BODY %d" % int(fx.min_body)
	var req := String(fx.get("requires", ""))
	if req != "":
		var names: Array[String] = []
		for cid in req.split("|"):
			if attacker.cyber_working(cid):   # wired in and not knocked out
				return ""
			var db: Dictionary = RulesDB.load_json("cyberware.json")["cyberware"]
			names.append(String(db[cid].get("name", cid)) if db.has(cid) else cid)
		return "needs " + " or ".join(names)
	return ""


## Neither party in a grapple can use a two-handed weapon (p.177); a corpse shield still fills the
## grappling hand (p.184).
static func grapple_reason(weapon: Weapon, attacker: Combatant) -> String:
	if attacker != null and attacker.grapple != null and int(weapon.def.get("hands", 1)) >= 2:
		return "two-handed: in a grapple"
	return ""


## With the Popup Shield out, its Cyberarm does nothing but hold the shield (CPR core p.365): no
## two-handed weapon, nothing that pops out of that arm.
static func shield_reason(weapon: Weapon, attacker: Combatant) -> String:
	if attacker == null or not attacker.shield_out:
		return ""
	if int(weapon.def.get("hands", 1)) >= 2:
		return "two-handed: shield out"
	var sp := attacker.shield_piece()
	if weapon.popup != "" and not sp.is_empty() and weapon.popup.get_slice("@", 1).get_slice(":", 0) == String(sp.loc):
		return "that arm holds the shield"
	return ""


## A hand on a surface for the Tactile Boost "can't be used to do anything else" (CPR core p.359): no
## two-handed weapon, and nothing at all with the other arm holding a Popup Shield.
static func hand_reason(weapon: Weapon, attacker: Combatant) -> String:
	if attacker == null or not attacker.touching:
		return ""
	if int(weapon.def.get("hands", 1)) >= 2:
		return "two-handed: hand on the ground"
	if attacker.shield_out:
		return "no free hand"
	return ""


static func _range_key(weapon: Weapon, mode: Mode) -> String:
	return weapon.def["autofire_range"] if mode == Mode.AUTOFIRE else weapon.def["range"]


static func _illegal_reason(weapon: Weapon, mode: Mode, distance_m: float, attacker: Combatant = null) -> String:
	if weapon.jammed:
		return "jammed"
	var why := handling_reason(weapon, attacker)
	if why != "":
		return why
	if grapple_reason(weapon, attacker) != "":
		return grapple_reason(weapon, attacker)
	if shield_reason(weapon, attacker) != "":
		return shield_reason(weapon, attacker)
	if hand_reason(weapon, attacker) != "":
		return hand_reason(weapon, attacker)
	var fx := weapon.fx()
	if is_aimed(mode) and fx.get("no_aimed_shot", false):
		return "can't aim"   # Hurricane, Flamethrower, EMG-86, Helix (p348-349)
	if fx.get("autofire_only", false) and mode != Mode.AUTOFIRE:
		return "autofire only"   # Helix (p349)
	if fx.get("shell_only", false):
		return "shells only"     # Flamethrower (p348): use SHELL
	if weapon.is_melee():
		if mode == Mode.AUTOFIRE:
			return "no autofire"
		return "out of reach" if distance_m > MELEE_REACH_M else ""
	if mode == Mode.AUTOFIRE:
		if weapon.autofire_mult() == 0:
			return "no autofire"
		if weapon.ammo < weapon.autofire_ammo():
			return "need %d rounds" % weapon.autofire_ammo()
	elif weapon.uses_ammo() and weapon.ammo < 1:
		return "empty"
	if RulesDB.range_dv(_range_key(weapon, mode), distance_m, mode == Mode.AUTOFIRE) < 0:
		return "out of range"
	return ""


# --- Area attacks ---------------------------------------------------------
# Geometry (who is in the cone/blast, who is behind cover that survives) is the caller's job;
# these functions take the already-selected targets.

const SHOTGUN_SHELL_DV := 13  # p174
const SHOTGUN_SHELL_DICE := 3
const SHOTGUN_SHELL_RANGE_M := 6.0
const SUPPRESSIVE_RANGE_M := 25.0


## Shotgun Shell (p174): one attack vs DV13; on a hit every target in the cone takes the same 3d6.
## Returns {ok, reason, hit, check, faces, results: [{target, dodged, through, crits}]}.
static func shotgun_shell(dice: Dice, attacker: Combatant, weapon: Weapon, targets: Array) -> Dictionary:
	var out := {"ok": false, "reason": "", "hit": false, "check": null, "faces": PackedInt32Array(), "results": []}
	if not weapon.def.get("shotgun_shell", false):
		out.reason = "no shotgun shells"
		return out
	if weapon.jammed:
		out.reason = "jammed"
		return out
	if handling_reason(weapon, attacker) != "":
		out.reason = handling_reason(weapon, attacker)
		return out
	if grapple_reason(weapon, attacker) != "":
		out.reason = grapple_reason(weapon, attacker)
		return out
	if shield_reason(weapon, attacker) != "":
		out.reason = shield_reason(weapon, attacker)
		return out
	if hand_reason(weapon, attacker) != "":
		out.reason = hand_reason(weapon, attacker)
		return out
	if weapon.ammo < 1:
		out.reason = "empty"
		return out
	out.ok = true
	weapon.spend(1)
	var check := Check.vs_dv(dice, attack_base(attacker, weapon, Mode.SINGLE), SHOTGUN_SHELL_DV,
		attacker.awareness_level("fumble_recovery") > 0)
	out.check = check
	_maybe_jam(weapon, check, out)
	out.hit = check.success
	if out.hit:
		out.faces = dice.roll_each(SHOTGUN_SHELL_DICE, 6)
		out.results = _area_hit(dice, check.total, out.faces, targets, false, weapon.fx())
	return out


## Explosive (p174): damage rolled once for everyone in the blast. If the attack missed, the caller
## scatters the blast centre and passes the targets around the new centre; damage still applies.
## REF 8+ targets dodge by rolling higher than the attack total.
static func explosion(dice: Dice, attack_total: int, damage_dice: int, targets: Array) -> Dictionary:
	var faces := dice.roll_each(damage_dice, 6)
	return {"faces": faces, "results": _area_hit(dice, attack_total, faces, targets, true)}


## The same with the damage already rolled (the caller needs it first, to decide which cover the
## blast destroys and so who is still covered, p174).
static func explosion_rolled(dice: Dice, attack_total: int, faces: PackedInt32Array, targets: Array, fx: Dictionary = {}) -> Array:
	return _area_hit(dice, attack_total, faces, targets, true, fx)


## Suppressive Fire (p174): every on-foot, uncovered target in LOS within 25 m rolls
## WILL + Concentration vs the attacker's REF + Autofire. Losers must move to cover next turn.
## Returns the targets who failed. Interpretation: ties go to the defender (general rule, p172).
static func suppressive_fire(dice: Dice, attacker: Combatant, weapon: Weapon, targets: Array) -> Dictionary:
	var out := {"ok": false, "reason": "", "suppressed": []}
	if not weapon.def.get("suppressive", false):
		out.reason = "no suppressive fire"
		return out
	if weapon.jammed:
		out.reason = "jammed"
		return out
	if weapon.ammo < AUTOFIRE_AMMO:
		out.reason = "need 10 rounds"
		return out
	if grapple_reason(weapon, attacker) != "":
		out.reason = grapple_reason(weapon, attacker)
		return out
	if shield_reason(weapon, attacker) != "":
		out.reason = shield_reason(weapon, attacker)
		return out
	if hand_reason(weapon, attacker) != "":
		out.reason = hand_reason(weapon, attacker)
		return out
	out.ok = true
	weapon.spend(AUTOFIRE_AMMO)
	var base := attacker.skill_base("autofire") - attacker.action_penalty()
	for t in targets:
		var resist: int = t.skill_base("concentration") - t.action_penalty()
		if Check.opposed(dice, base, resist).success:
			out.suppressed.append(t)
	return out


## Chance one target resists suppression (for the UI).
static func suppressive_resist_chance(attacker: Combatant, target: Combatant) -> float:
	var base := attacker.skill_base("autofire") - attacker.action_penalty()
	return 1.0 - Check.chance_opposed(base, target.skill_base("concentration") - target.action_penalty())


static func _area_hit(dice: Dice, attack_total: int, faces: PackedInt32Array, targets: Array, dodge_strict: bool, fx: Dictionary = {}) -> Array:
	var damage := 0
	for f in faces:
		damage += f
	var results := []
	for t: Combatant in targets:
		var res := {"target": t, "dodged": false, "damage": damage, "location": "body", "through": 0, "crits": []}
		if t.can_dodge_ranged():
			var ev: int = Check.roll_die(dice).die + t.skill_base("evasion") - t.action_penalty()
			res.dodged = ev > attack_total if dodge_strict else ev >= attack_total
		if not res.dodged:
			apply_damage(dice, t, res, false, false, faces.count(6) >= 2, fx)
		results.append(res)
	return results
