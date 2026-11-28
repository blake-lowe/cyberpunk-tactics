# Locations

Named places in Night City: who owns them, what neighbourhood or site they are, how well guarded,
and which jobs happen there. When a gig's target faction owns a location that fits the job, the
fixer board sends the crew there (`Campaign._place_for`); otherwise the gig gets a generic place as
before. Data blocks build `data/world/locations.json`.

Status: being filled from the Night City 2045 sourcebook (M9 phase 1), one doc per district (`docs/world/nc_<district>.md`). Numbers and short paraphrases only.

## Schema

Each entry, at `locations.locations.<id>` (id: `<district id>_<number>` for numbered places, e.g.
`little_europe_15`; `outskirts_7`, `playland_<land>_<n>`), written in `docs/world/nc_<district>.md`:

- `name`, `district` (a `city.districts` id), `number` (its map pin; `null` if none).
- `type`: one of the vocabulary below; it decides which generator plays the place.
- `owner`: a faction id (gang, corp, crime family, provider) when a faction owns or runs it, else `""`;
  `owner_name`: the owning person or company as printed, e.g. `"Rosa Ito (Fixer 5)"`.
- `security_code`: `{"n": 6, "faction": "<faction id>", "intensity": "light|medium|heavy", "hardened": true}`
  as printed for the location (p.7). `utility_code`: the number if it differs from the district's, else `null`.
  Two optional keys keep what the printed responder says beyond one faction id:
  - `or_faction`: the second responder of a code printed "A/B" (Outskirts #5 and #10 "Petrochem/SovOil",
    Kabuki #18 Kimen-Gumi/G3, South Night City #11 "Tyger Claws/Kanzaki"); each time the code responds
    one of the two answers, 1d2 (SecurityCode.respondent). `faction` is the first as printed and holds
    the posts (SecurityCode.guarded_by).
  - `responder`: on a `locals` code, the venue placeholder as printed: `patrons`, `staff`, `residents`,
    `various`, `gangs` (printed "Various Gangs") or `unknown` (printed "??"). It decides who the venue
    sends (SecurityCode.respondent: the owner's people, armed locals from the district's civilian
    blocks, or a district gang). RULES-UNVERIFIED: where an entry's paraphrase doesn't quote the word,
    it comes from an earlier, unreviewed pass; check it against the book's location box.
- `npcs`: named people as printed, `"Name (Role Rank)"`, short.
- `hooks`: rumours, secrets, feuds or jobs in the entry, each `{"text": "<one-line paraphrase>",
  "gigs": [<gig kinds it could become>]}`; gig kinds: data_theft, gang_hit, corp_extraction,
  assassination, rescue, sabotage.
- `gigs`: gig kinds that fit the place overall (from its owner and hooks); `[]` for places that are
  only scenery (a park, a public square).
- `interior`: one short paraphrase of any layout the book gives (floors, wings, guards, vaults), or `""`.
- `cite`: `"NC2045 p.N"`.

`site` / `profile` / `scene` and the old `security` range are derived by the game from `type` and
`security_code` (World.location), so the entries don't repeat them.

### Type vocabulary → generator (`locations.types`)

```world locations.types
{
	"bar": {"site": "bar"}, "club": {"site": "club"}, "casino": {"site": "club"},
	"shop": {"site": "shop"}, "gun_shop": {"site": "gun_shop"}, "chop_shop": {"site": "chop_shop"},
	"market": {"profile": "market_streets"}, "restaurant": {"site": "restaurant"},
	"housing": {"site": "apartments"}, "cube_hotel": {"site": "capsule_hotel"}, "hotel": {"site": "hotel"},
	"megabuilding": {"scene": "megablock"}, "squat": {"site": "squat"}, "villa": {"site": "villa"},
	"corp_office": {"site": "corp_office"}, "corp_hq": {"site": "corp_hq"}, "data_center": {"site": "data_center"},
	"bank": {"site": "bank"}, "media": {"site": "corp_office"}, "lab": {"site": "corp_office"},
	"factory": {"site": "factory"}, "warehouse": {"site": "warehouse"}, "utility": {"site": "substation_booth"},
	"docks": {"scene": "shipyard"}, "ship": {"site": "ship"}, "transport": {"site": "station"}, "rail": {"scene": "rail_yard"},
	"medical": {"site": "clinic"}, "police": {"site": "ncpd_precinct"}, "military": {"scene": "corp_campus"},
	"gang_base": {"site": "gang_hideout"}, "church": {"site": "temple"}, "school": {"site": "school"},
	"civic": {"site": "corp_office"}, "venue": {"site": "club"}, "stadium": {"scene": "street_block"},
	"park": {"scene": "street_block"}, "ruin": {"profile": "hot_zone"}, "farm": {"scene": "badlands"},
	"outskirts_site": {"scene": "badlands"}, "attraction": {"site": "club"}
}
```

Restaurants, hotels, banks and schools have programmed sites of their own (M9 phase 3: sites.json
`restaurant`, `hotel`, `bank`, `school`, laid out room by room from an architectural brief). Types
still without a generator of their own (civic, stadium, park, media, lab) borrow the nearest one.

### Routes: each place gets its own kind of map (`locations.routes`)

The type above is the place's building. Where it stands decides the map around it (owner, Wave 1
"places get their own kind of map"): a bar is played as a few blocks of its district's streets, a
clinic in the middle of its neighbourhood, a tenement as a megablock, a factory among the other
plants of an industrial strip. Each type lists weighted routes; a place takes one of the routes
that fit its district's neighbourhood profile (`only` / `except`: city.json district profiles),
picked once by a stable hash of its id (World.location), so the same place always plays the same
way. A route without `scene` is the type's own entry above (a lone building, or its scene or
profile); `profile: "@district"` is the district's own profile; `site` replaces the building (omit
it to keep the type's). Routes under `"*"` apply to every type not named in their `except_types`.

The reading of NC2045 behind them (HOUSE-RULE mapping; the book gives each place a box and a
paragraph, not a map):
- Bars, restaurants, shops, gun and chop shops sit on busy streets of their district
  (`street_block`, the district's own profile: Kabuki's market streets, Watson's tenements, the
  Combat Zone's squats); clubs and casinos are destinations in their own right, so they are more
  often played alone.
- Clinics and police stations are neighbourhood fixtures: in the corporate and executive
  districts the Corporate Center's offices round them, elsewhere mixed residential streets, and in
  the Combat Zones (NC2045's "Combat Zone" districts: New Westbrook, Old Japantown, Old Combat
  Zone, Rancho Coronado, South Night City) the Combat Zone's own streets.
- Housing is mostly the megabuildings and tenement towers NC2045 fills the residential districts
  with (`megablock`); conapt blocks still play alone.
- Factories, warehouses and utilities stand among the other plants of an industrial strip
  (`industrial`).
- Ruins: the Combat Zones' wrecks are Combat Zone streets, sometimes with the fighting still on
  (`warzone`); the Hot Zone's are its own ruins (`hot_zone`).
- Pacifica Playground's places stand in Pacifica's streets (`pacifica`).
- Villas are whole enclaves in NC2045 (Charter Hill's identical rows, Downtown's walled Acacia Way,
  Old Japantown's fenced Kakoi-chō): they stand among the other houses (`executive_zone`).
- Corporate HQs in the better districts sometimes play their public atrium (`arcology`).

```world locations.routes
{
	"bar": [{"w": 1}, {"w": 2, "scene": "street_block", "profile": "@district"}],
	"restaurant": [{"w": 1}, {"w": 2, "scene": "street_block", "profile": "@district"}],
	"shop": [{"w": 1}, {"w": 2, "scene": "street_block", "profile": "@district"}],
	"gun_shop": [{"w": 1}, {"w": 2, "scene": "street_block", "profile": "@district"}],
	"chop_shop": [{"w": 1}, {"w": 2, "scene": "street_block", "profile": "@district"}],
	"club": [{"w": 2}, {"w": 1, "scene": "street_block", "profile": "@district"}],
	"casino": [{"w": 2}, {"w": 1, "scene": "street_block", "profile": "@district"}],
	"venue": [{"w": 2}, {"w": 1, "scene": "street_block", "profile": "@district"}],
	"cube_hotel": [{"w": 1}, {"w": 1, "scene": "street_block", "profile": "@district"}],
	"market": [{"w": 2}, {"w": 1, "scene": "street_block", "profile": "@district", "except": ["market_streets"]}],
	"medical": [{"w": 1},
		{"w": 2, "scene": "neighborhood", "profile": "corporate_center", "only": ["corporate_center", "executive_zone"]},
		{"w": 2, "scene": "neighborhood", "profile": "mixed_residential", "only": ["mixed_residential", "market_streets", "industrial"]},
		{"w": 2, "scene": "neighborhood", "profile": "combat_zone", "only": ["combat_zone", "hot_zone"]}],
	"police": [{"w": 1},
		{"w": 2, "scene": "neighborhood", "profile": "corporate_center", "only": ["corporate_center", "executive_zone"]},
		{"w": 2, "scene": "neighborhood", "profile": "mixed_residential", "only": ["mixed_residential", "market_streets", "industrial"]},
		{"w": 2, "scene": "neighborhood", "profile": "combat_zone", "only": ["combat_zone", "hot_zone"]}],
	"housing": [{"w": 1}, {"w": 3, "scene": "megablock"}],
	"corp_office": [{"w": 2},
		{"w": 1, "scene": "neighborhood", "profile": "corporate_center", "only": ["corporate_center", "executive_zone", "market_streets"]},
		{"w": 1, "scene": "street_block", "profile": "@district", "only": ["mixed_residential", "industrial"]}],
	"media": [{"w": 2}, {"w": 1, "scene": "neighborhood", "profile": "corporate_center", "only": ["corporate_center", "executive_zone", "market_streets", "mixed_residential"]}],
	"civic": [{"w": 2}, {"w": 1, "scene": "neighborhood", "profile": "corporate_center", "only": ["corporate_center", "executive_zone", "market_streets", "mixed_residential"]}],
	"corp_hq": [{"w": 3}, {"w": 1, "scene": "arcology", "only": ["corporate_center", "executive_zone", "market_streets", "mixed_residential"]}],
	"factory": [{"w": 1}, {"w": 2, "scene": "neighborhood", "profile": "industrial"}],
	"warehouse": [{"w": 1}, {"w": 2, "scene": "neighborhood", "profile": "industrial"}],
	"utility": [{"w": 1}, {"w": 2, "scene": "neighborhood", "profile": "industrial"}],
	"ruin": [
		{"w": 2, "scene": "neighborhood", "profile": "combat_zone", "except": ["hot_zone", "pacifica"]},
		{"w": 1, "scene": "warzone", "except": ["hot_zone", "pacifica"]},
		{"w": 3, "scene": "neighborhood", "profile": "hot_zone", "only": ["hot_zone"]},
		{"w": 1, "scene": "neighborhood", "profile": "combat_zone", "only": ["hot_zone"]}],
	"squat": [{"w": 1}, {"w": 2, "scene": "neighborhood", "profile": "@district", "only": ["combat_zone", "hot_zone"]}],
	"gang_base": [{"w": 2},
		{"w": 1, "scene": "neighborhood", "profile": "@district", "only": ["combat_zone", "hot_zone"]},
		{"w": 1, "scene": "street_block", "profile": "@district", "only": ["market_streets", "mixed_residential", "industrial"]}],
	"villa": [{"w": 1}, {"w": 3, "scene": "neighborhood", "profile": "executive_zone"}],
	"church": [{"w": 2}, {"w": 1, "scene": "street_block", "profile": "@district"}],
	"school": [{"w": 2}, {"w": 1, "scene": "street_block", "profile": "@district"}],
	"park": [{"w": 1, "scene": "street_block", "profile": "@district"}],
	"stadium": [{"w": 1, "scene": "street_block", "profile": "@district"}],
	"*": [{"w": 4, "scene": "neighborhood", "profile": "pacifica", "only": ["pacifica"],
		"except_types": ["docks", "ship", "rail", "military", "megabuilding", "corp_hq", "outskirts_site", "farm", "utility"]}]
}
```

### Pins: places whose own description calls for a particular map (`locations.pins`)

A place listed here plays as its pin, not by its type's routes (World.location): the book's own
words for it say what is around it.

```world locations.pins
{
	"_doc": "{location id: {scene, site?, profile?, why}}: the map a place's NC2045 entry describes, over its type's routes.",
	"old_combat_zone_15": {"scene": "undercity", "site": "gang_hideout", "why": "The Underground: a cavernous maintenance depot under the zone, fungus gardens (NC2045 p.172)."},
	"old_japantown_23": {"scene": "undercity", "site": "gang_hideout", "why": "Tartarus: the mall above is wrecked, the stronghold is in the tunnels beneath (NC2045 p.135)."},
	"rancho_coronado_6": {"scene": "undercity", "site": "gang_hideout", "why": "Digital Divinity Ruins: a hole in the ground leading underneath (NC2045 p.290)."},
	"little_china_9": {"scene": "undercity", "site": "warehouse", "why": "Ling Po Imports Wreckage: crews digging under the crater (NC2045 p.101)."},
	"reclamation_zone_14": {"scene": "undercity", "site": "shop", "why": "Reclamation Zone Station: the Underground Market below the platform (NC2045 p.163)."},
	"executive_zone_substations": {"scene": "undercity", "site": "substation_booth", "why": "The substations for power, water and sewer: the way in is the maintenance side (NC2045 p.237)."},
	"hot_zone_2": {"scene": "undercity", "site": "data_center", "why": "The Crater: tunnels into the buried sub-basements (NC2045 p.93)."},
	"watson_development_24": {"scene": "undercity", "site": "bar", "why": "Red Oktober: a bar in a disused subway station (NC2045 p.194)."},
	"kabuki_19": {"scene": "arcology", "site": "corp_hq", "why": "Segotari HQ: nine public floors of arcades and food court under the offices (NC2045 p.206)."},
	"new_westbrook_15": {"scene": "arcology", "site": "corp_hq", "why": "Network 54 Plaza: a self-contained tower of offices, studios, restaurants, clinic and housing, public reception (NC2045 p.218)."},
	"pacifica_playground_4": {"scene": "arcology", "site": "clinic", "why": "Dream Forest Development: a basement mall of shops, spas and rival sculpt clinics (NC2045 p.279)."},
	"north_heywood_6": {"scene": "corp_campus", "why": "Dynalar Campus: a whole block of offices, labs and a plant (NC2045 p.250)."},
	"university_district_3": {"scene": "corp_campus", "why": "Biotechnica Campus: office blocks and domes, guards with security canines (NC2045 p.107)."},
	"new_westbrook_19": {"scene": "corp_campus", "why": "Rocklin Augmentics Campus: offices, workshops and hospital linked to the R&D centre (NC2045 p.219)."},
	"old_japantown_20": {"scene": "corp_campus", "why": "Sanroo Complex: offices, a factory, a shipping yard and warehouses (NC2045 p.134)."},
	"pacifica_playground_18": {"scene": "corp_campus", "why": "Tanson Group HQ: five domes, AA guns on the roofs (NC2045 p.282)."},
	"executive_zone_8": {"scene": "rail_yard", "why": "Monorail Station: the members-only monorail's start point (NC2045 p.237)."}
}
```

## Registry

```world locations
{
	"_doc": "Named Night City locations (World.location / World.locations_for): owner faction, place (profile | site | scene), security range, gig kinds, cite. Generated from docs/world/locations.md.",
	"locations": {}
}
```
