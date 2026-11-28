class_name Drone
extends RefCounted
## Security drones (CPR core p.213, Active Defenses: the Ground Drone): a small robot that acts on
## its own within the site, tracked or wheeled, MOVE 4 and 30 HP, carrying two of a Very Heavy
## Pistol (8 Armor-Piercing rounds), an SMG (30 Basic rounds) and an Observation Camera; its trigger
## is anyone in the area without a pass. Run by the site's Demon (p.212: Combat Number 14, attack
## and defence with what it controls at CN + 1d10; Demons have no DEF). Countering it by hand is
## Electronics/Security Tech DV21, 5 minutes (not modelled: too long for a firefight).
##
## In an encounter a drone is one of the guards (Encounter.setup, a doctrine's `drones` by level:
## Security.site_roster), `drone` on its unit: it patrols, spots with its camera and fights as a
## guard does, but it never breaks (Morale), carries no keycard and has no pockets to search.
## Ours: always the camera plus one gun (the doctrine's drone_weapon: an SMG by default, NC2045
## p.50's Protective Lightning drones carry SMGs); not a Control Node a Netrunner can take (not
## modelled yet).

const COMBAT_NUMBER := 14   # CPR core p.212: a Demon's Combat Number (Imp, Efreet, Balron all 14)
const HP := 30              # CPR core p.213: Ground Drone, 30 HP
const MOVE := 4             # CPR core p.213: Ground Drone, MOVE 4
const PERCEPTION := 8       # HOUSE-RULE: its Observation Camera watched as a site camera's feed is (Encounter.CAMERA_PERCEPTION)
const COUNTER_DV := 21      # CPR core p.213: Electronics/Security Tech DV21, 5 minutes (by hand: not modelled)
const SKILLS := ["handgun", "autofire", "shoulder_arms"]
const WEAPONS := {"smg": {}, "very_heavy_pistol": {"special": "ammo/armor_piercing_ammo"}}   # CPR core p.213: SMG (30 Basic), VH Pistol (8 AP)


## A Ground Drone as a combatant: its gun Skills at the Demon's Combat Number (REF 0, so STAT +
## Skill is the Combat Number alone), MOVE 4, 30 HP, no armour, Perception for its camera.
## RULES-UNVERIFIED: the book gives an Active Defense no Initiative; REF 0 rolls it on 1d10 alone.
static func make(n: int, weapon_id := "smg") -> Combatant:
	var skills := {"perception": PERCEPTION}
	for s in SKILLS:
		skills[s] = COMBAT_NUMBER
	var c := Combatant.new("Drone %d" % n, {"INT": 0, "REF": 0, "DEX": 0, "TECH": 0, "COOL": 0, "WILL": 0, "LUCK": 0, "MOVE": MOVE, "BODY": 0, "EMP": 0}, skills)
	c.hp_max_override = HP
	c.hp = HP
	c.role = "drone"
	c.tracks_humanity = false
	if not WEAPONS.has(weapon_id):
		weapon_id = "smg"
	var w := Weapon.from_id(weapon_id)
	var special := String(WEAPONS[weapon_id].get("special", ""))
	if special != "":
		w.load_special(Items.fx(special), w.mag())
	c.weapons.append(w)
	return c
