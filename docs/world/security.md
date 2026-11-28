# Security doctrines

How a faction guards its own site: guard budget, officers, patrols, radio, Trauma Team cards, keycards. Factions name their doctrine in `factions.md`. Data blocks build `data/world/security.json`. All numbers are **HOUSE-RULE** tuning: the Night City 2045 book has no per-faction guard detail.

**Who answers trouble is not a doctrine any more** (M9 P2): it comes from the Security Codes (NC2045 p.7, `src/world/security_code.gd`). When the alarm goes up (a guard who knows the crew is there calls it in; gunfire rouses guards, who then call it in), the gig's site code is rolled once: 1d10 under `n` and its faction arrives after 1d6 (code 7+, our reading of "higher codes are faster") or 1d10 minutes, 1 minute = 2 rounds (HOUSE-RULE pacing), sized by intensity on the p.399 budget (Light: the crew counts 1-2 smaller, Mooks and the odd Lieutenant; Medium: as is, Lieutenants and occasionally a Mini Boss; Heavy: at least 1 larger, anything) and built from Hardened blocks if the code is Hardened. The district's code (city.json) is rolled too, for a street-level second response (often NCPD) that arrives after the first, unless it names the same faction as the site code: a location's code replaces its district's for that place (p.7), so that faction answers once. The doctrine's old `backup` and `escalation` blocks are gone. Who a code sends is rolled when it responds (SecurityCode.respondent; HOUSE-RULE, owner ruling 2026-11-04): a code printed with two responders ("Kimen-Gumi/G3", `or_faction`) sends one of them, 1d2; a venue's own code (`locals`, by its printed `responder`) sends armed locals drawn from the district's civilian blocks for patrons and residents, the owner's people for staff (else armed locals), a district gang for "Various Gangs". Day/night codes are unchanged: the day code is used and the night one noted.

**Who holds the posts** (`SecurityCode.guarded_by`): a location's code is either its on-site protection or the authorities' interest in it (p.7). When the code's faction is the target's own, the target's people hold the posts; when it is a security provider guarding an owned place (Lazarus at Night Corp HQ), that contractor's people hold them, playing their own doctrine on the opposition's side, and the target's people are the staff and VIPs the objective needs. HOUSE-RULE: the public police (NCPD) and gangs or patrons count as an outside authority, except that NCPD guards the city's own buildings. Under an outside authority's code the target's people hold the posts at their ordinary strength and the code only says who answers a call. A code's intensity reaches the posts once, through the gig's 1-3 security level (Light 1, Medium 2, Heavy 3, kept only when the code guards the place); the intensity table's crew-size shift (`SecurityCode.budget_crew_size`) sizes responses only. A Hardened code puts Hardened people on the posts only when it guards the place. Utility Codes (p.8) are an optional complication in the book; we roll them on one gig in three (HOUSE-RULE pacing, as for complications): power out kills cameras, turrets and lights; CitiNet out doubles response times; water out is flavour.

```world security._doc
"Security doctrines (Security.doctrine): how a faction guards a site and answers trouble. A faction names its doctrine in factions.json; anything a doctrine leaves out comes from 'default'. All numbers are HOUSE-RULE (the Night City 2045 book has no per-faction guard detail). budget: the guard roster is crew_size x (base + per_level x security) edgerunners' worth (CPR p399 costs: Mook 1, Lieutenant 2, Mini Boss 3), with officers by security level and at least min_mooks Mooks. outer_patrols: pairs of Mooks out in the open, one pair per area_per_pair squares over area_start, at most max_pairs. A Security Code's intensity reaches this budget through the security level only (Campaign.location_levels, NC2045 p.7). alarm: radio_range rouses the caller's side within that many squares, shout_range spreads an alert on a floor. Who responds to the call, and when, comes from the gig's Security Codes (SecurityCode), not the doctrine. trauma_cards: the mark holds one (mark), officers (Lieutenants and Mini Bosses) at this chance. keycards: guards carry their zone's keycard. ir_cameras: the chance, by the camera's building's 1-3 security level, that a camera is infrared (sees in the dark and through smoke; Encounter.camera_ir), decided per camera from the map seed (Security.ir_camera). Opposition gigs only (Encounter.opposition: campaign gigs and dev maps; tests and tools keep the flat budget): site_size {ref, min, max}: the budget and officers scale by the target building's walkable squares over ref, within [min, max] (Security.size_mult); officers_per_crew {level: {tier: per crew member}}: the p399 battle's officers (at least one of each named); mooks: false fills the budget with Lieutenants; drones {level: n}: that many Mooks are Ground Drones (CPR core p.213, Drone); drone_weapon: their gun (smg or very_heavy_pistol); patrols {share, stops, gap, reach}: the share of posted guards that walk a beat of that many stops (Security.patrols); turrets {level: n}: at least that many automated turrets in the target building (CPR core p.214); cameras {keep: the share of the site's cameras that work, extra {level: n}: cameras added}; response_mult: the site code's response time scaled. variants {doctrine: [{doctrine, sites, unless_sites, unless_scenes, scenes, kinds, min_security}]}: the site's own variant of a faction's doctrine (Security.for_site_varied), the first that applies."
```

## Doctrines

### Private security (`default`)

The baseline every doctrine starts from: the tuned numbers (HOUSE-RULE).

**Infrared cameras** (`ir_cameras`). The book's Observation Cameras all see in Low Light, Infrared and UV (CPR core p.214, Environmental Defenses). HOUSE-RULE (owner ruling 2026-11-11: "some cameras can see in the dark, only if they're infra red"): only some do, more the better guarded the place: none at security 1, half at 2, most at 3. An infrared camera ignores darkness and, by the same physics as Low Light/Infrared/UV optics, smoke. A militarised corp fits more of them, a gang fewer.

```world security.doctrines.default
{
	"name": "Private security",
	"budget": {
		"base": 0.5,
		"per_level": 1.0,
		"min_mooks": 2
	},
	"officers": {
		"2": [
			"lieutenant"
		],
		"3": [
			"mini_boss",
			"lieutenant"
		]
	},
	"outer_patrols": {
		"area_start": 1500,
		"area_per_pair": 2500,
		"max_pairs": 4
	},
	"alarm": {
		"radio_range": 20,
		"shout_range": 8
	},
	"trauma_cards": {
		"mark": false,
		"officers": 0.0
	},
	"keycards": true,
	"ir_cameras": {
		"1": 0.0,
		"2": 0.5,
		"3": 0.85
	},
	"site_size": {
		"ref": 1600,
		"min": 1.0,
		"max": 2.0
	},
	"officers_per_crew": {
		"2": {
			"lieutenant": 0.5
		},
		"3": {
			"mini_boss": 0.25,
			"lieutenant": 0.5
		}
	},
	"mooks": true,
	"drones": {},
	"drone_weapon": "smg",
	"patrols": {
		"share": 0.4,
		"stops": 3,
		"gap": 5,
		"reach": 18
	},
	"turrets": {},
	"cameras": {
		"keep": 1.0,
		"extra": {}
	},
	"response_mult": 1.0
}
```

**Battles, not a flat count** (opposition gigs). The book sizes one fight to the crew (CPR core p.399: Mooks one for one, or two to one against a fighting crew; one Lieutenant per two edgerunners, each worth two; a Mini Boss worth three, leading Lieutenants and Mooks), and escalates the fights: Mooks first, then Lieutenants, then the Mini Boss. We read the site's 1-3 security level as which of those fights it is (security 1 Mooks, 2 a Lieutenant per two of the crew, 3 a Mini Boss with them), its budget the doctrine's `budget`, and a bigger target building as more of that fight: the budget and officers scale by its walkable squares over `site_size.ref` (HOUSE-RULE: never less than one fight; a lone two-storey building is about one and a quarter, a megablock two). A share of the posted guards walk a beat of a few stops round their floor (`patrols`), the rest stand their post; a doctrine's Ground Drones (p.213) take Mooks' places, and its turrets (p.214) and cameras are fitted to the target building.

### Corporate security (`corp_standard`)

Corporate site security: the baseline, plus Trauma Team cards for the mark and half the officers. From security 2 a corp fits automated turrets (CPR core p.214) and runs a Ground Drone (p.213) among its guards, more at 3, and an extra camera or two (HOUSE-RULE counts).

```world security.doctrines.corp_standard
{
	"name": "Corporate security",
	"trauma_cards": {
		"mark": true,
		"officers": 0.5
	},
	"drones": {
		"2": 1,
		"3": 2
	},
	"turrets": {
		"2": 1,
		"3": 2
	},
	"cameras": {
		"extra": {
			"2": 1,
			"3": 2
		}
	}
}
```

### Corporate black site (`corp_black_site`)

A corp's secret place: the data centre, the headquarters floor or the prototype plant at security 3. Night City's worst-kept places are mazes of turrets, traps and drones (NC2045 p.131, Kaifū Corner; p.215, the Combat Zone: security, drones and automated turrets), so this one is too: twice the corp's turrets and drones, cameras everywhere, every one infrared, more officers (a Lieutenant per crew member), half its guards on the move and a response that comes in half the time (HOUSE-RULE counts).

```world security.doctrines.corp_black_site
{
	"name": "Corporate black site",
	"budget": {
		"base": 0.75,
		"per_level": 1.0,
		"min_mooks": 3
	},
	"officers_per_crew": {
		"3": {
			"mini_boss": 0.25,
			"lieutenant": 1.0
		}
	},
	"outer_patrols": {
		"area_start": 1000,
		"area_per_pair": 1800,
		"max_pairs": 5
	},
	"alarm": {
		"radio_range": 40,
		"shout_range": 10
	},
	"trauma_cards": {
		"mark": true,
		"officers": 1.0
	},
	"ir_cameras": {
		"1": 1.0,
		"2": 1.0,
		"3": 1.0
	},
	"drones": {
		"2": 2,
		"3": 4
	},
	"drone_weapon": "very_heavy_pistol",
	"patrols": {
		"share": 0.5,
		"stops": 4,
		"gap": 6,
		"reach": 24
	},
	"turrets": {
		"2": 2,
		"3": 4
	},
	"cameras": {
		"extra": {
			"2": 3,
			"3": 5
		}
	},
	"response_mult": 0.5
}
```

### Militarised corporate security (`corp_military`)

A militarised corp (Militech): more guards and patrols, wider radio net, every officer carded.

```world security.doctrines.corp_military
{
	"name": "Militarised corporate security",
	"budget": {
		"base": 0.75,
		"per_level": 1.0,
		"min_mooks": 3
	},
	"outer_patrols": {
		"area_start": 1200,
		"area_per_pair": 2000,
		"max_pairs": 5
	},
	"alarm": {
		"radio_range": 30,
		"shout_range": 10
	},
	"trauma_cards": {
		"mark": true,
		"officers": 1.0
	},
	"ir_cameras": {
		"2": 0.75,
		"3": 1.0
	},
	"drones": {
		"2": 2,
		"3": 3
	},
	"patrols": {
		"share": 0.5,
		"stops": 4,
		"gap": 6,
		"reach": 22
	},
	"turrets": {
		"2": 2,
		"3": 3
	},
	"cameras": {
		"extra": {
			"2": 2,
			"3": 3
		}
	},
	"response_mult": 0.75
}
```

### Elite contractor (`elite_pmc`)

Lazarus: there are no Mooks in Lazarus, only recruits kept out of the field (NC2045 p.50), so the budget is all Lieutenants, a Mini Boss leading at security 3; militarised otherwise (corp_military's numbers), with drones from security 2 and a quick response.

```world security.doctrines.elite_pmc
{
	"name": "Elite contractor",
	"budget": {
		"base": 0.75,
		"per_level": 1.0,
		"min_mooks": 3
	},
	"outer_patrols": {
		"area_start": 1200,
		"area_per_pair": 2000,
		"max_pairs": 5
	},
	"alarm": {
		"radio_range": 30,
		"shout_range": 10
	},
	"trauma_cards": {
		"mark": true,
		"officers": 1.0
	},
	"ir_cameras": {
		"2": 0.75,
		"3": 1.0
	},
	"mooks": false,
	"drones": {
		"2": 1,
		"3": 2
	},
	"patrols": {
		"share": 0.5,
		"stops": 4,
		"gap": 6,
		"reach": 22
	},
	"turrets": {
		"2": 1,
		"3": 2
	},
	"response_mult": 0.75
}
```

### Drone security (`drone_security`)

Protective Lightning prefers drones to people, so there are fewer agents than you'd expect, and the drones carry SMGs, dart guns or now and then a grenade launcher (NC2045 p.51-52). Corporate security otherwise; at every level most of the Mooks are Ground Drones (CPR core p.213; ours carry the SMG, the dart gun's poison being unmodelled).

```world security.doctrines.drone_security
{
	"name": "Drone security",
	"trauma_cards": {
		"mark": true,
		"officers": 0.5
	},
	"drones": {
		"1": 2,
		"2": 3,
		"3": 4
	},
	"drone_weapon": "smg",
	"patrols": {
		"share": 0.3
	},
	"turrets": {
		"2": 1,
		"3": 2
	}
}
```

### Gang turf (`gang_den`)

Gang turf: more bodies and shouting instead of radios; no keycards.

```world security.doctrines.gang_den
{
	"name": "Gang turf",
	"budget": {
		"base": 0.75,
		"per_level": 1.0,
		"min_mooks": 3
	},
	"outer_patrols": {
		"area_start": 1200,
		"area_per_pair": 2000,
		"max_pairs": 3
	},
	"alarm": {
		"radio_range": 12,
		"shout_range": 10
	},
	"keycards": false,
	"ir_cameras": {
		"2": 0.25,
		"3": 0.5
	},
	"patrols": {
		"share": 0.25,
		"stops": 2,
		"gap": 4,
		"reach": 12
	},
	"cameras": {
		"keep": 0.6
	}
}
```

The book gives every gang its hangouts apart from the turf it holds (NC2045 p.32-39), so a gang plays a den only at its own kind of place (a hideout, a squat, a chop shop, a warehouse, a shack); anywhere else it is on its turf.

### Gang street turf (`gang_turf`)

A gang holding a block, a bar or a shop, not dug in: fewer of them inside, more out on the street in pairs (a pair outside from a small lot up) and walking about, loud (shouting carries, radios are few), most cameras long since busted, no keycards, and the rest of the gang slower to rally (HOUSE-RULE counts).

```world security.doctrines.gang_turf
{
	"name": "Gang street turf",
	"budget": {
		"base": 0.5,
		"per_level": 1.0,
		"min_mooks": 2
	},
	"outer_patrols": {
		"area_start": 400,
		"area_per_pair": 800,
		"max_pairs": 4
	},
	"alarm": {
		"radio_range": 8,
		"shout_range": 12
	},
	"keycards": false,
	"ir_cameras": {
		"2": 0.0,
		"3": 0.25
	},
	"patrols": {
		"share": 0.6,
		"stops": 4,
		"gap": 5,
		"reach": 24
	},
	"cameras": {
		"keep": 0.3
	},
	"response_mult": 1.5
}
```

### Police station (`police_station`)

The law at home: NCPD's courthouse and jail have drones, scanners and automated defences in every room and corridor (NC2045 p.121, the Hall of Justice). A precinct is that, smaller: a Lieutenant (the desk sergeant) at every level, extra cameras, a drone and a turret from security 2, every officer on the radio net and help next door (HOUSE-RULE counts).

```world security.doctrines.police_station
{
	"name": "Police station",
	"officers_per_crew": {
		"1": {
			"lieutenant": 0.5
		}
	},
	"alarm": {
		"radio_range": 40,
		"shout_range": 8
	},
	"patrols": {
		"share": 0.3
	},
	"drones": {
		"2": 1,
		"3": 2
	},
	"turrets": {
		"2": 1,
		"3": 2
	},
	"cameras": {
		"extra": {
			"1": 1,
			"2": 2,
			"3": 3
		}
	},
	"response_mult": 0.5
}
```

## Site variants

A faction names one doctrine; the site picks its variant (`Security.for_site_varied`, opposition gigs): a gang's den doctrine plays as street turf away from its own kind of place, a corp's standard as a black site at its secret places at security 3, and the law's default as a station in a precinct.

```world security.variants
{
	"gang_den": [
		{
			"doctrine": "gang_turf",
			"unless_sites": [
				"gang_hideout",
				"squat",
				"chop_shop",
				"warehouse",
				"shack"
			]
		}
	],
	"corp_standard": [
		{
			"doctrine": "corp_black_site",
			"sites": [
				"data_center",
				"corp_hq",
				"tower_corp",
				"factory"
			],
			"min_security": 3
		}
	],
	"corp_military": [
		{
			"doctrine": "corp_black_site",
			"sites": [
				"data_center",
				"corp_hq",
				"tower_corp",
				"factory"
			],
			"min_security": 3
		}
	],
	"default": [
		{
			"doctrine": "police_station",
			"kinds": [
				"police"
			],
			"sites": [
				"ncpd_precinct"
			]
		},
		{
			"doctrine": "police_station",
			"kinds": [
				"police"
			],
			"scenes": [
				"precinct"
			]
		}
	]
}
```
