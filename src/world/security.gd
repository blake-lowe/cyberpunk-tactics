class_name Security
extends RefCounted
## Security doctrines (data/world/security.json): how a faction guards its own site.
## Pure lookups; Encounter reads a doctrine at setup and the numbers drive guards, patrols, radio
## and shouting range, Trauma Team cards and keycards. Who answers a call comes from the gig's
## Security Codes (SecurityCode, NC2045 p.7), not from the doctrine.

const CORP_SITES := ["corp_office", "corp_hq", "data_center", "clinic", "bank", "hotel"]
const CORP_SCENES := ["arcology", "corp_campus"]


## A doctrine with the defaults filled in, one level deep: a doctrine's block (budget, alarm,
## outer_patrols, ...) replaces only the keys it names.
static func doctrine(id: String) -> Dictionary:
	var all: Dictionary = RulesDB.world("security.json")["doctrines"]
	var out: Dictionary = (all["default"] as Dictionary).duplicate(true)
	var d: Dictionary = all.get(id, {})
	for k in d:
		if out.get(k) is Dictionary and d[k] is Dictionary:
			(out[k] as Dictionary).merge(d[k], true)
		else:
			out[k] = d[k]
	out["id"] = id if all.has(id) else "default"
	return out


static func ids() -> Array:
	return (RulesDB.world("security.json")["doctrines"] as Dictionary).keys()


## The doctrine a faction runs at a site: its own, except that faction-less private security
## guards corporate sites the corporate way.
static func for_site(faction: String, site: String, scene: String) -> Dictionary:
	var id := String(World.faction(faction).get("doctrine", "default"))
	if faction == World.DEFAULT_OPFOR and (site in CORP_SITES or scene in CORP_SCENES):
		id = "corp_standard"
	return doctrine(id)


## The guard roster (NPC tiers, strongest first) for a crew of `crew_size` at `security`:
## crew_size x (base + per_level x security) edgerunners' worth on CPR p399 costs (Mook 1,
## Lieutenant 2, Mini Boss 3), officers by level, the rest Mooks (at least min_mooks).
static func roster(d: Dictionary, crew_size: int, security: int) -> Array[String]:
	const COST := {"mook": 1, "lieutenant": 2, "mini_boss": 3}
	var b: Dictionary = d.budget
	var budget := int(round(crew_size * (float(b.base) + float(b.per_level) * security)))
	var out: Array[String] = []
	var lv := mini(security, 3)
	for k in range(lv, 0, -1):   # the highest level's officer list that applies
		if (d.officers as Dictionary).has(str(k)):
			for t in d.officers[str(k)]:
				out.append(String(t))
				budget -= int(COST.get(String(t), 1))
			break
	for i in maxi(int(b.get("min_mooks", 2)), budget):
		out.append("mook")
	return out


## How many outer patrol pairs a map of `area` squares gets.
static func patrol_pairs(d: Dictionary, area: int) -> int:
	var p: Dictionary = d.outer_patrols
	return clampi(int((area - int(p.area_start)) / int(p.area_per_pair)), 0, int(p.max_pairs))


## Is camera `device_id` on map seed `map_seed` infrared, at its building's `security` level
## (1-3), under doctrine `d`? HOUSE-RULE (owner ruling 2026-11-11): the book's Observation Cameras
## all see in Low Light, Infrared and UV (CPR core p.214); ours only some, by the doctrine's
## `ir_cameras` chance per level (none at 1, about half at 2, most at 3). Rolled on a Dice of its own
## seeded from the map and the camera, so the gig's dice are untouched and a reload agrees.
static func ir_camera(d: Dictionary, map_seed: int, device_id: int, security: int) -> bool:
	var chance := float((d.get("ir_cameras", {}) as Dictionary).get(str(clampi(security, 1, 3)), 0.0))
	if chance <= 0.0:
		return false
	if chance >= 1.0:
		return true
	var s := map_seed * 1000003 + device_id * 7919 + 6271
	return Dice.new(s if s != 0 else 1).rng.randf() < chance


# --- Opposition with texture (Encounter.opposition: campaign gigs and dev maps) -----------------

const TIER_COST := {"mook": 1, "lieutenant": 2, "mini_boss": 3, "drone": 1}   # CPR p399: Mook 1, Lieutenant 2, Mini Boss 3 edgerunners; HOUSE-RULE: a Ground Drone stands in for a Mook


## The doctrine a faction runs at this site, with the site's variant (security.json `variants`):
## a gang's den is not its street turf, a corp's black site is not its branch office. A variant
## applies when the target's site is in its `sites` (when it names any) and not in its
## `unless_sites`, the scene in its `scenes` (when it names any), the faction's kind in its `kinds`
## (when it names any), and the security level is at least its `min_security`. The first wins.
static func for_site_varied(faction: String, site: String, scene: String, security: int) -> Dictionary:
	var base := for_site(faction, site, scene)
	var vs: Array = (RulesDB.world("security.json").get("variants", {}) as Dictionary).get(String(base.id), [])
	var kind := World.kind(faction)
	for v in vs:
		var sites: Array = v.get("sites", [])
		var scenes: Array = v.get("scenes", [])
		var kinds: Array = v.get("kinds", [])
		if not sites.is_empty() and not (site in sites):
			continue
		if site in (v.get("unless_sites", []) as Array) or scene in (v.get("unless_scenes", []) as Array):
			continue
		if not scenes.is_empty() and not (scene in scenes):
			continue
		if not kinds.is_empty() and not (kind in kinds):
			continue
		if security < int(v.get("min_security", 0)):
			continue
		return doctrine(String(v.doctrine))
	return base


## How much bigger than the doctrine's reference site this target is: its walkable squares (every
## storey) over site_size.ref, kept within [min, max]. HOUSE-RULE: a building twice the size holds
## about twice the guards (the book sizes one fight, p399; a site is as many fights as it has floors
## and wings to hold).
static func size_mult(d: Dictionary, area: int) -> float:
	var s: Dictionary = {"ref": 1600, "min": 1.0, "max": 2.0}
	s.merge(d.get("site_size", {}), true)
	return clampf(float(area) / maxf(1.0, float(s.ref)), float(s.min), float(s.max))


## The site's roster (strongest first, drones last) for a crew of `crew_size` at `security` on a
## target of `area` walkable squares: the book's battle for that level (CPR p399: security 1 a fight
## with Mooks; 2 with Lieutenants, one per 2 edgerunners; 3 with a Mini Boss leading, Lieutenants
## and Mooks round them), on a budget of crew_size x (base + per_level x security) edgerunners'
## worth (the doctrine's tuning), both scaled by size_mult. officers_per_crew: officers per crew
## member by level (at least one of each it names, while the budget lasts); the rest Mooks (at
## least min_mooks), or Lieutenants for a doctrine with no Mooks (mooks: false: Lazarus, NC2045
## p.49). drones (by level): that many Mooks are the site's Ground Drones (CPR core p.213) instead,
## at least one person always left.
static func site_roster(d: Dictionary, crew_size: int, security: int, area: int) -> Array[String]:
	var b: Dictionary = d.budget
	var lv := clampi(security, 1, 3)
	var mult := size_mult(d, area)
	var budget := int(round(crew_size * (float(b.base) + float(b.per_level) * lv) * mult))
	var out: Array[String] = []
	var per: Dictionary = (d.get("officers_per_crew", {}) as Dictionary).get(str(lv), {})
	for t in ["mini_boss", "lieutenant"]:
		if not per.has(t):
			continue
		var n := maxi(1, int(round(float(per[t]) * crew_size * mult)))
		for i in n:
			if budget < int(TIER_COST[t]) and not out.is_empty():
				break
			out.append(t)
			budget -= int(TIER_COST[t])
	var fill := "mook" if bool(d.get("mooks", true)) else "lieutenant"
	var min_n := int(b.get("min_mooks", 2)) if fill == "mook" else 1
	var k := 0
	while budget > 0 or k < min_n:
		out.append(fill)
		budget -= int(TIER_COST[fill])
		k += 1
	var drones := int((d.get("drones", {}) as Dictionary).get(str(lv), 0))
	var people := out.size()
	for i in range(out.size() - 1, -1, -1):
		if drones <= 0 or people <= 1:
			break
		if out[i] == fill:
			out[i] = "drone"
			drones -= 1
			people -= 1
	var head: Array[String] = []
	var tail: Array[String] = []
	for t in out:
		if t == "drone":
			tail.append(t)
		else:
			head.append(t)
	head.append_array(tail)
	return head


## The doctrine's patrol habits (opposition gigs): {share: of the posted guards that walk a beat,
## stops: squares on the beat, gap: squares between stops, reach: squares of walking it spans}.
static func patrols(d: Dictionary) -> Dictionary:
	var p := {"share": 0.4, "stops": 3, "gap": 5, "reach": 18}
	p.merge(d.get("patrols", {}), true)
	return p


## Fixed defences by the 1-3 security level (opposition gigs): {turrets: at least that many in the
## target building, cameras_extra: cameras added there, cameras_keep: the share of the site's
## cameras that work, response_mult: the site code's response time scaled}.
static func defences(d: Dictionary, security: int) -> Dictionary:
	var lv := str(clampi(security, 1, 3))
	var cams: Dictionary = d.get("cameras", {})
	return {"turrets": int((d.get("turrets", {}) as Dictionary).get(lv, 0)),
		"cameras_extra": int((cams.get("extra", {}) as Dictionary).get(lv, 0)),
		"cameras_keep": float(cams.get("keep", 1.0)),
		"response_mult": float(d.get("response_mult", 1.0))}
