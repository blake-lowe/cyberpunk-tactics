# Roadmap

Check-ins (🔶) are where work pauses for a user decision or review.

| # | Milestone | Status | Check-in |
|---|---|---|---|
| M0 | Skeleton: project, test runner, conventions | ✅ done | — |
| M1 | Rules core (headless): checks, skills, initiative, weapons/ROF/autofire, SP + ablation, aimed shots, damage, Critical Injuries, death saves, Humanity, cyberware, Solo Combat Awareness, recruits | ✅ done (reviewed) | ✅ |
| M2 | Procedural generation: multi-floor maps, cover, hackables, coupled Net Architectures (+ Netrunner Interface rules); debug renders | ✅ done (reviewed through M2f) | ✅ |
| M3a | Tactical core, headless: grid pathfinding (stairs, ladders, bridges), line of sight and binary cover (walls, windows, cover pieces), destructible cover, encounter setup (crew at deploy, guards at posts), enemy AI, Netrunner session (jack in within 6 m, NET actions per turn, Black ICE fights), win/lose | ✅ done (headless) | — |
| M3b | ✅ playtested — Playable greybox in Godot: 3D blockout from TacMap with floor slicing, camera, move grid shown only while planning, hit % and DODGE callouts, initiative bar, unit panel, NET overlay | — | 🔶 user plays locally |
| M4 | Visual pass: pixel post-process, neon lighting/bloom, VFX, tuning controls. M4a-c: off-grid world builder, cutaway, light field, OKLab palette, stylised HUD, juice, cyberspace styles. M4d: animated characters (Quaternius bodies + Mixamo clips, retargeted), gun handling with IK, deaths, blood, debris; sunset badlands (natural terrain, per-scene light and palette) | ✅ M4d reviewed twice; badlands new | 🔶 motion review round 3 + badlands |
| M5 | Gameplay depth (owner's "c"): suppressive fire, shotgun shells, melee/brawling, grenades, stabilisation, reload in play; AI uses them; guards from the book's NPC tiers on the p399 budget | ✅ built overnight | 🔶 overnight review page |
| M6 | Gig loop, first slice: fixer board, gig → encounter → results (pay, rep, IP, injuries, permadeath), rest/treat/train/hire, saves | ✅ first slice built overnight | 🔶 overnight review page |
| M7 | Stealth phase (facing, vision cones, Perception vs Stealth with light, patrols, alarm, backup, NCPD escalation, withdrawal); Medtech Medicine and Tech Maker in play; heat; downtime episodes; gig objectives (data / eliminate / snatch-and-extract); twists; per-fixer rep; night market + salvage; safehouse facilities; ripperdoc + therapy; Role perk trees + Role Rank | ✅ built overnight (second night) | 🔶 overnight review page |
| M7b | Data-driven world (prep for the Night City 2047 overhaul): factions with relations (sides replace team numbers; three-way fights), objectives as plug-in modules, security doctrines, docs/world → data/world pipeline with validation, locations registry (empty until 2047), save versioning + migrations, catalogue renders | ✅ built | 🔶 catalogue review page |
| M9 | Night City 2045 overhaul (owner-approved plan, artifact KP5hcvh5hAj1Zf7vk3VdNe). P1 the city as data: 26 districts, ~500 locations, 73 factions, 112 district stat blocks + the free Hardened Mooks/LTs/Mini Bosses, ~97 fixers. P2 Security and Utility Codes in play (1d10 under the code → the named faction responds; intensity on the p399 budget; Hardened → Hardened blocks; a contractor named by a place's code holds its posts; response time 1 min ≈ 2 rounds, HOUSE-RULE pacing; utilities an optional complication on 1 gig in 3); the Hardened complication tables replace our twists. P3 city map screen, jobs from location hooks via district fixers, new site generators (housing, markets, restaurants, hotels, banks, schools), travel time by district band. P4 set pieces as layout recipes: Fort Sumter, Ziggurat HQ, Main Port/Flotsam (with their own looks: brick school, stepped ziggurat, warship); batch 2 NorCal base (the Potentilla), Totentanz, Hot Zone ruins (Eurasiabank Plaza), MaxTac HQ, TT Tower; batch 3 the Combat Zone (walled set, Net54's bunker, tunnels, contestants) and the Estates (12 named owners); basements; turrets; Totentanz neutral ground; district looks for all 26 districts. **Descoped by the owner:** Playland by the Sea (its offers, park maps and events calendar; the district and its 52 locations stay as world data, no gig is offered there), multi-map operations (chained legs, carry-over, weapons gate; save v13 drops them) and the Combat Zone's MIST (the set plays as an ordinary map) | 🚧 P1-P4 built; open: AV launches, Combat Zone drones | 🔶 review after each phase |
| M10 | Playtest round 3 (owner, 2026-11-06). **Bugs/rules:** "TARGET · HOSTILE" on neutral bystanders (Alt says neutral: unify); NCPD hostile and engaging on sight with no shots fired, hostility colour must be red; "ALARM: BACKUP IN -1 ROUNDS"; heavy pistol unloaded at gig start (ammo carried over?); Mortally Wounded crew can't act on their turn (RAW: pass the Death Save, then act at -4, p186/222); verify autofire damage and DVs. **Death & wounds:** "FLATLINED" instead of "DOWN" (crew and enemies); no Death Saves for NPCs (HOUSE-RULE unless a page says otherwise); visceral sound + popup words on Mortally Wounded and other wound changes (no overlap with injury callouts); slower Seriously Wounded walk. **HUD:** log on the left with a collapse button, action bar tweens right/centre; move bar = "MOVE" + bar, same-width magazine bar (one segment per round; melee shows the weapon name and a stretched italic ∞); initiative portraits of enemies red-outlined, filling with animated blood as they're hurt; simpler help screen (camera + mouse only, one per row); dash animation 2× faster; remove the red target ring. **Readability:** more ambient light and more street/environment lights; unobtrusive effective-range visual for ranged weapons. **Flavour:** weapon/gear quality typography (poor = rust-orange alternating caps, excellent = sheen, exotic = odd fonts; cyberware too); random weather rolls; a better hiring/recruiting experience; more juice and sound on gig failure. | ⏳ planned | 🔶 align on order |
| M11 | Playtest round 4 (external tester, v0.9.2). **Floors (blocker):** ▲/▼ buttons on the floor label plus [ / ] keys; standing on stairs offers GO UP / GO DOWN; right-clicking a stair square paths there; the camera follows a unit to its new floor; unexplored floors show their layout dimmed (fixer intel) instead of black fog; an objective on another floor gets a subtle visual hint, not spelled out (owner: e.g. the marker gains an up/down chevron, the matching floor button pulses, stairs toward it are faintly lit). **Mission start:** start closer to the action where it suits the scene (owner: not for every mission or environment; data-driven per scene/site), camera framed on the way in. **Rescue:** a freed hostage joins the crew as a controllable unit (weak, unarmed) to walk out; fix the freed-captive AI sticking in corners. **Bugs:** camera off-centre after a crew death (recentre on the next controllable unit). **Rules:** Put Out Fire action, shown only while On Fire (an Action ends it, p180). **NET clarity:** controlled devices get usable actions (locks: lock/unlock; cameras: loop/disable); Eye-Dee shows what it found and its value; hover text explains Backdoor = break a Password (p199) and that lasting access is a Virus at the lowest floor (p200, candidate feature). **Onboarding:** first-gig hints for objective, floors and attacking. | ⏳ planned | 🔶 align on order |
| M12 | Towers: band stages (plan docs/plans/towers.md, owner-approved 2026-11-08). Stage 1a sky band (storey numbering, tower data per location, tower_top recipe, lift-lobby deploy, responders from the lift lobby/stairwell, facade impostor over the far city, the tower strip) → V1 visual review; then 1b lobby band, 2 full bands with lift and stairwell transitions (~1 round per 5 floors, re-entry floors only), 3 security + one NET per band + Virus, 4 canon towers. Rare, gated to later progression. | 🚧 stage 1a built (2026-11-08), V1 review renders out | 🔶 V1 after 1a, V2 before release |
| M13 | Single Player Mode systems (RTG CR3121, owner verdicts 2026-11-09). Wave 1: Mission Builder (client, mission type, focus item, payment; twist hook), Closed Question Oracle for complication odds, morale (flee/surrender by tier), corpse loot at reduced rates with leads, bigger name/handle lists and the missing canon fixers. Wave 2: plot twists (~10 rows, not every gig), dice-pool clocks with juicy pip animations, new objectives (escort, defend, deliver, plant, distraction). Wave 3: scene events by district and time of day plus everyday ambient life on maps. Later: legwork before a gig. Skipped: story arcs, capture-not-lost, rivals, auto-resolve. | ✅ waves 1-3 built (Mission Builder, oracle, morale, loot, names; clocks, twists, five new objectives; scene events, everyday life); review out | 🔶 review per wave |
| M14 | Hiring revamp, concept A "The Fixers Call" (owner verdict 2026-11-29: A alone, not C or D's shares; the five open questions left blank, so the page's recommended answers). Fixers the crew has worked for (plus the safehouse district's own) pitch 1-3 recruits per board turnover, in their own voice, gone at the next turnover; the fixer's Rank picks the creation method (Streetrat, Edgerunner, Complete Package 62/70) and how much of the Lifepath they know; MEET THEM (an hour, Human Perception) shows the rest; SIGN pays the recruit's fee plus the fixer's cut once. Lifepath as rules data (docs/rules/lifepath.md → data/rules/lifepath.json), saved on Combatant with Reputation; a crew member's Enemy can turn up on a gig against their faction or on their turf (Ghost From the Past twist). HIRE tab rebuilt as inbox + dossier; save v25. | ✅ built | 🔶 look review (shots) |
| M8+ | Fabrication/Invention, story gigs and fixer betrayals, downtime assignments, civilians/hazards/weather, vehicles, equipment models (owner: keep painted clothes for now), economy tuning, story gigs | — | per feature |

## Decisions log
- 2026-11-29 (owner approved, bot playtest fixes, as recommended): (1) **Game over**: a crew all gone with no affordable pitch and too little eb for the cheapest pitch any contact could send (Hiring.least_cost; no contacts: nobody calls) ends the campaign (Campaign.check_over, after every settled gig and on load). The safehouse opens a GameOverScreen (the wall, NEW GAME in the same slot, TITLE); the save keeps `over` (v26) and the slot list says "Campaign over". (2) **Needs a Netrunner**: objectives.json `needs_role` (data theft only: it is done only in the NET; a plant can be done by hand). The card says NEEDS A NETRUNNER · NONE ON THE CREW and the log says so on taking it; it can still be taken (there is no accept confirmation to add it to). (3) **Cyberpsychosis said**: the episode's first turn logs "<name> loses it: a cyberpsychosis episode..." and the view calls it out (camera, red CYBERPSYCHOSIS callout, banner naming them); attacks during it read "<name> (cyberpsychosis) → ..."; its end is logged. The HIRE dossier tags CYBERPSYCHOSIS RISK in red at psychosis tier 1+ (EMP 2 or less). (4) **Walking cap** (HOUSE-RULE, Objective.WALK_CAP 35 squares, plus FLOOR_WALK 2 per floor between the street and the goal; measured with Nav's real move costs, stairs 1 a floor, ladders 2, because a Manhattan or straight-line count missed the 111-square route two floors up): ObjectiveSpots and Encounter.secure_cell place within it less PLACE_MARGIN 2 (the nearest square when a whole building is past it); an escort's rendezvous is the farthest exit within it (else a pickup); a data job whose every access point is past it gets the File on a terminal of its own; GigSetup.apply_exit keeps the deploy zone as the way out when the other exit is past the cap; a defend whose deploy zone is past it leaves by the map exit nearest the room; a "far" deploy is the farthest spawn within 24 squares' walk of the main door (SceneGen.FAR_DEPLOY_WALK), else open ground 10-22 from it, else public ground that far (tunnels), else the nearest spawn. Set pieces are exempt (their authored anchors and approach were owner-reviewed: Fort Sumter's armory is past the cap), and on program sites the cap wins over a room the site's recipe names when that room is past it. tests/unit/tactical/test_walk_cap.gd surveys board gigs over 12 seeds and the soak checks it every gig (walk-cap). (5) **Day cost**: the card's WHEN line reads from today ("TOMORROW 01:00 · AFTER MIDNIGHT", "DAY 6 · ..."), in gold when it isn't today; a taken offer remembers when the crew got there (`arrived`), and taking it again with the clock unmoved costs no drive and no wait. (6) **The running mark**: from its first run the log warns ("... running for an exit ... about N rounds"), a banner and RUNNING callout, and the round tab counts TARGET ESCAPES IN N ROUNDS (walking distance to the nearest exit over Move + Run a round). (7) **Pay by Security Code** (HOUSE-RULE, gigs.json pay_code): 1000 eb at Security 5, doubling every 4 points, times 1.0 / 1.4 / 2.0 for Light / Medium / Heavy, rounded to 50, times the unique / famous / tower multiplier; it never pays less for a higher code or a heavier intensity. Board averages by level stay near the old 1000/2000/4000 (level 1 about +9%). (8) **Defend waves by crew** (HOUSE-RULE): a wave is sized for a crew of 4 (as before) and scaled to the crew there, one at least (2 crew: 2, 3, 3; 4: 4, 5, 6), officers at most one fewer than the crew. Minor: complication rows with nothing modelled are never drawn (no "Not modelled yet" in the log, no phantom booby trap); BYPASS and therapy buttons show their odds; GO UP says elevator / ladder / stairs and names a unit at the other end as the reason; Enter/Space are dead for 1.55 s once the end panel is up; no weather over a basement view; a Poor cyberdeck keeps its capitals ("Cyberdeck (Poor Quality)", rust); a finished gig's round tab reads GIG FAILED / GIG COMPLETE / WITHDREW; the Therapy card drops a treated Critical Injury; doors work from a diagonal square (adjacent as the rules count it) when the square between on your side is floor; the move and Run hovers warn when a Foreign Object or Broken Ribs would re-open.
- 2026-11-29 (owner verdict, hiring revamp): **Concept A, The Fixers Call, built alone** (no C "met on the job", no D shares or loyalty). The five open questions were left blank, so the review page's recommended answers stand: (1) pay is one signing payment, the recruit's fee plus the fixer's cut, the cut growing with the fixer's Role Rank; no wages or shares; (2) the fixer's Rank decides how many Lifepath lines the dossier shows, and MEET THEM (an hour at the fixer's place, the crew's best Human Perception against DV 13) shows the rest (a failed read shows one more); (3) the fixer's Rank picks the creation method: Rank 1-3 Streetrat, 4-6 Edgerunner, 7-8 Complete Package 62, 9-10 Complete Package 70; (4) only Solo, Netrunner, Medtech and Tech, matched to the fixer's deals_in tags (data/gen/hiring.json trades); (5) a Lifepath per recruit; of its lines only the Enemy comes up on gigs for now (Friends, personality and the rest are flavour): an Enemy on a gig against their faction or in their turf turns up 3 times in 10 (twist row lifepath_complication, at most once a gig, never over another twist); the rest is flavour. Built: Hiring (src/meta/hiring.gd), Lifepath (src/meta/lifepath.gd, docs/rules/lifepath.md → data/rules/lifepath.json via tools/gen_lifepath_data.py, drift-checked in tools/test.sh), Campaign contacts/pitches/turnover/sign/pass_on/meet (the old flat ECON.hire is gone; the pool now refills at every board turnover, fixing refresh_recruits running only in new_game), the HIRE tab as inbox + dossier, save v25 (old recruits dropped and pitched afresh, the crew's Lifepaths rolled), DemoState's inbox (--pitch, --met=1, --pitches=0) and the soak's hiring checks. Fees (HOUSE-RULE): signing 250/400/600/800 eb by tier plus 50 eb per point of the recruit's Reputation; the fixer's cut 50 eb per Rank. Lifepath tables are RULES-UNVERIFIED (written from the chapter without the PDF to hand).
- 2026-11-11 (owner playtest, gig actions; built): **Esc mid-gig** opens a pause menu (Resume, Options: the title screen's volumes, display, shake and reduced motion, Title, Quit; no Save, a gig is never saved half-played) once nothing is open to back out of (a tool, the attack or chrome menu, a focused building, the F2 panel); the safehouse's Esc menu gains Options too. **Scan** (Scanner, CPR core p.199) replaces the passive access-point sensing: the Netrunner's role button (V), a Meat Action, Interface + 1d10, every access point within the total x 2 m through walls is found and marked (port icons on the runner's turn, the idle data lines; HOUSE-RULE for the GM's "how much and how far"). **Cameras** (HOUSE-RULE): a camera's first sighting of someone flags them and rolls the detection clock ("CAMERA SPOTTED PATCH · FLAGGED"); the same camera catching them again on a later round sends the nearest guard, who calls the alarm in ("… AGAIN · GUARD 3 IS ON THE WAY"); the camera's hover card lists who it has flagged. **JACK IN** shows only within jack-in range of an access point (6 m, no wall, p.198) or while jacked in. **OPEN / CLOSE DOOR** (O, shared with RELEASE, which only shows while holding someone; every letter is taken and B already carries six context actions): beside a door, free (HOUSE-RULE: the book's Action lists have no door action and walking through one already opens it); a locked door shows the button dimmed with why; it won't shut on someone in the doorway; a closed door blocks sight at once. The AI is unchanged (it opens doors by walking through them, and has no reason to close them yet). **Disable camera** (was CAMERA): on the camera's square or beside it, DV9 Electronics/Security Tech (the book's Observation Camera counter DV, p.213, was DV13 RULES-UNVERIFIED), an Action (HOUSE-RULE: the book says a minute); SPOOF's reach is the same 1 square (was 3); hovering the B button outlines the camera (or alarm panel) it would work on. **Chrome melee weapons**: every installed weapon piece (Wolvers, Big Knucks, Rippers, Scratchers, Slice 'N Dice, Talon Foot, Cybersnake, Vampyres) is its own weapon, named for the piece ("Wolvers", not "Heavy Melee Weapon"), beside whatever is carried (it no longer replaces a carried knife or a weaker claw); saves keep them in place and older saves get back any the old one-claw rule dropped. **Surrender removed** (owner: "only let them flee or hide"): Morale breaks run for an exit or, with none, hide out of the way (off doorways, stairs and 1-wide ways); both stay on their side, so attacks on them float damage as usual; the debrief says FLED · HID; the odds stay the book's (Mook 90%, Hardened Mook 80%, Lieutenant 60%, Mini-Boss 40%, committed 20% a stress point), docs/rules/solo-mode.md.
- 2026-11-11 (owner, cyberware phase 3): **Jumping is rules as written, no cap.** A running-start jump costs 2 squares of movement per square jumped and is limited only by the movement left; a standing jump clears half the distance a running start could with the same movement, still at 2 for 1; Jump Booster keeps its book effect (no jumping penalty, 1 per square). The earlier 6 m / 3 m house-rule caps are removed.
- 2026-11-11 (owner, cyberware phase 3): **The Grapple Hand can't grapple ledges or mantle** ("to keep things simple"). The FIRE LINE chrome entry, ledge highlighting, climb move and AI use are removed; the Grapple Hand has no modelled effect, so it is unmodelled and not sold, though still shown by name if installed.
- Cyberware plan (owner verdicts, 2026-11-10; phases 0-4 and the silhouette UI built):
  - **Rules as written whenever possible** ("Abide by rules as written whenever possible").
  - **Full slots and pairs** (phase 0, built): every installed piece records where it sits (Combatant.implants: {id, loc}; Cyber in src/core/cyber.gd). Foundations hold the book's Option Slots (Neural Link 5, Cybereye 3 per eye, Cyberaudio Suite 3, Cyberarm 4, Cyberleg 3; Fashionware, Internal and External 7 each, CPR core p.111). Two Cybereyes, two Cyberarms, two Cyberlegs, left and right. Paired options (Anti-Dazzle, Image Enhance, LL/IR/UV, Virtuality, Grip/Jump/Skate/Web Foot) need two eyes or legs, are bought twice with Humanity Loss for each, one per side, and work only with both (p.360-361, p.366-367). One Speedware, one Cyberaudio Suite. Meat-arm pieces (Big Knucks, Rippers, Scratchers, Wolvers, Slice 'N Dice, Subdermal Grip, Tool Hand, Standard Hand) and the Talon Foot / Standard Foot in a meat leg, one each (the Standard Hand/Foot doesn't count). Chipware takes no Neural Link slot; each Chipware Socket holds one chip (p.359). A blocked install says why in a few words ("No free slot in the left eye"). Installs stay free; chrome is never moved to someone else; removing a piece destroys it (only the max-Humanity cap returns).
  - **Hide inert pieces** (built, then reversed 2026-11-11, see below): a piece whose effect isn't played stays in the data for NPC blocks and recruits. Sales gate like gear's: sold exactly when modelled (Cyber.modelled, tests/unit/core/test_cyber_data.gd); the hand-kept Ripperdoc list is gone.
  - **Unplayed chrome is shown** (owner ruling, 2026-11-11: "Regarding cyberware which isn't implemented yet, don't worry, we'll get to it all so don't need to hide it temporarily while we implement."): every installed piece shows with its real name on the crew screen, the HUD inspector, the debrief's lost gear, storage, the Med Bay and the loadout screen; its pips are ordinary filled ones, removal reasons name it, and it can be removed (and reinstalled from storage) like any piece, so a foundation holding one empties normally. Cyber.shown/shown_names, the "Occupied" row and pip and MedBayScreen.plain_reason are gone (Cyber.names lists pieces). Only the sales gate stays: the Night Market sells Cyber.modelled pieces only.
  - **Fixes** (built): Skin Weave and Subdermal Armor mend 1 SP a day of rest (p.364); Vampyres are Excellent Quality (p.363); the Microwaver can knock out any piece, a Hardened Shielding limb excepted (p.348, p.367); the Skill Chip makes its Skill trained at +3 unless already higher (p.360).
  - **Chrome menu** (phase 1): a separate menu like the attack menu, Tab to switch between pieces, for activated chrome.
  - **Skill Chip** (phase 1): its skill is chosen at purchase; swapped only at the safehouse.
  - **Sandevistan as written** (phase 1): once per gig, lasts the rest of the fight, initiative re-sorts.
  - **Phase 1, combat chrome** (built, 2026-11-10; rules as written, cites in code): Sandevistan (an Action, +3 Initiative for 20 rounds, once a gig; Initiative.adjust re-sorts the queue at the start of the next Round, so nobody acts twice or loses a turn in the Round it kicks in; the tie-break key is kept). Popup Melee/Ranged Weapon (p.365: one-handed Light/Medium/Heavy melee, or a one-handed gun "provided by the user", so the market sells it with the gun at 500eb + the gun), Popup Grenade Launcher (one grenade) and the Cybereye Dartgun (one dart, an Armor-Piercing one: the Dartgun fires Non-Basic arrows only and AP is the arrow the game plays); concealed until first used (a foe's stay off the inspector), drawn and stowed free (they're tabs in the attack menu), reloaded with an Action like their weapons. Popup Shield: a Bulletproof Shield (10 HP, gear.json) out or away free while it has HP; out, it's cover (suppression passes it by), takes any attack its holder sees (no dodge; RULES-UNVERIFIED: a melee attack always reaches it; blasts don't), blocks two-handed weapons and the Human Shield; at 0 HP it's stuck out until a new Bulletproof Shield (100eb) goes in after the gig. Skill Chip: bought for one Skill (the market stocks 3 random chips per listing, HOUSE-RULE; (x2) Skills 1,000eb, p.360), trained at +3 unless higher; chips come out whole at the Med Bay and re-installing a used one costs no Humanity (p.359). Medscanner/Techscanner in the arm: +2, never stacking with the carried ones. TeleOptics: +1 to single shots and Aimed Shots at 51 m+. Linear Frames Sigma/Beta: BODY 12/14 (HP, Death Save, BODY 11 weapons follow), need BODY 6/8 and one/two Grafted Muscle and Bone Lace (now installable twice; one frame), installed at the Med Bay. Hardened Shielding sold. Chrome menu: key C (was 1; moved 2026-11-11, see Gig keys below), Tab between pieces, C again or a click to use; listed on the H panel. Guards pop their better gun, put a shield out with a one-hander, and kick in the Sandevistan when they have no shot worth 50%.
  - **Interface Plugs required to jack in** (phase 4, NET); Netrunner recruits get them free.
  - **Phase 3, movement** (built, 2026-11-11; owner verdicts: Grip Foot, Skate Foot, Jump Booster as written, Grapple Hand later ruled out (see decisions); Web Foot unsold while water isn't modelled). Grip Foot (paired): a ladder or fire escape costs 1 a floor like the stairs instead of the climbing 2 (p.169, p.366; Nav.climb_free, per unit). Jumping is new (p.169): Nav links across any width of open air on an upper floor (roof to roof across an alley, a light well) at 2 squares per square jumped, limited only by the movement left (owner ruling, rules as written, no cap: the HOUSE-RULE caps of 6 m running and 3 m standing are gone); a standing jump clears half the distance a running start could with that same movement (it needs twice its own cost left), a running start being a walkable square behind the take-off (the book defines none; the path isn't checked); the view plays a leap. Jump Booster (paired): jumps at 1 a square (p.366). Skate Foot (paired): a Run gives 3 more squares, +6 m (TurnState.run). Grapple Hand: unmodelled and unsold (owner ruling: "to keep things simple, you can't grapple ledges/mantle"); the FIRE LINE ledge-climb is removed, and an installed one still shows by name. Guards: they price climbs and jumps by their own chrome, and run further on skates.
  - **Phase 4, NET and downtime** (built, 2026-11-11). A Netrunner needs working Interface Plugs (and so a Neural Link) to jack in (p.196, p.359); a non-Netrunner with plugs still can't run; the JACK IN button says why ("Needs Interface Plugs", "Interface Plugs offline"). Save v20 gives any Netrunner without plugs a free pair (and a Neural Link if missing), no Humanity cost. Enhanced Antibodies: BODY x 2 a day of rest (p.362; Campaign.rest and the days-to-recover estimate). The heavily chromed Mini Boss (complication 5, 600eb) gets combat chrome the game plays, chosen without dice in a fixed order (Kerenzikov if a Neural Link is in, Skin Weave over thinner armour, two Cybereyes with Anti-Dazzle, Wolvers, Nasal Filters, Toxin Binders, Big Knucks, Scratchers) while it adds something, fits and the eb lasts; the log names it. Tactile Boost guards: a guard standing post keeps a hand on the wall and turns toward crew movement within 20 m (spotting is still Perception vs Stealth); in a fight the AI lifts the hand. Not built: the Cyberdeck in a Cyberarm (+1 Program/Hardware slot, p.365) waits for a deck model (the game plays two Programs and no deck slots), so it stays unsold.
  - **Phase 2 rulings** (owner, 2026-11-11; built): Nasal Filters don't stop teargas (it works on meat eyes; two Cybereyes stop it); poison and biotoxin grenades are breathable gas (filters stop them); both pinned in tests/unit/core/test_cyber_phase2.gd. Low Light/Infrared/UV "does what makes physical sense" (HOUSE-RULE, Weather.optics_sight): darkness and smoke 0 as written (p.360); of the weather, thermal sees through smog, ash and dust (`optics_sight` 0 in atmospheres.json) but heavy rain, thunderstorms and blood rain keep their full penalty (water scatters and absorbs infrared). Infrared cameras (HOUSE-RULE; the book's p.214 Observation Cameras all see LL/IR/UV): a camera marked IR (Security.ir_camera, the doctrine's `ir_cameras` by the building's security: none at 1, half at 2, most at 3; Militech more, gangs fewer) ignores darkness and smoke; a crimson illuminator ring round its lens and an "Infrared" line on its hover card; looping still blinds it.
  - **Cyberdecks and Programs** (built, 2026-11-11; docs/rules/cyber-net.md 3.1). A Netrunner carries a Poor, Standard or Excellent deck (5/7/9 slots, p.196; +1 in a Cyberarm, p.364; a Bodyweight Suit adds a Hardware slot, p.208) and loads Programs and Hardware onto it at the Armory; the L loadout shows it. Played: See Ya, Worm, Speedy Gonzalvez, Armor, Sword, Banhammer, your own Killer/Sabertooth/Dragon; Backup Drive, Hardened Circuitry, Insulated Wiring, KRASH Barrier, Range Upgrade. Anti-Program Black ICE now hunts the Rezzed Programs; destroyed Programs are gone for good unless backed up. Sold at the book's prices (Premium and under always; the rest at Night Market rows). Save v21 gives older Netrunners the p.103 kit (Standard deck, Armor, Sword, See Ya, Sword, Worm). Not played (no enemy Netrunners in the game's NETs): Eraser, Flak, Shield, the Anti-Personnel Attackers and Black ICE, DNA Lock.
  - **Silhouette** (built, awaiting the owner's look review): a Cyberpunk 2077-style human silhouette (ChromeBody: an engraved anatomical plate as cyan light with a horizontal glitch, the man or the woman by the crew member's body (BodyAnatomy, 2026-11-11), always the skeleton hybrid (the bones through a faint body; her raised arm lowered: owner, 2026-11-11), chromed parts violet with barer, brighter bones and a circuit spine, meat cyan, the picked place gold) with a callout card per location joined to the body by a leader line: the foundation and pieces, and the Option Slots as pips (filled, empty, locked until the foundation; the grey-hatched "occupied" pip for a hidden piece went with the 2026-11-11 ruling). Med Bay ripperdoc: click a place (or ↑↓) to list what's installed there (REMOVE asks on the page: DESTROY IT / KEEP IT) and what in storage goes there (INSTALL, or the reason in a few words); "+N" on a card where storage fits now. LoadoutScreen (read-only): the same silhouette with weapons, armour and kit to the side and what the chrome does; in a gig on L (was M until 2026-11-11) or a click on a crew card (hotbar or Alt roster), and from the Armory (FULL LOADOUT).
  - **Gig keys** (owner ruling, 2026-11-11): C opens the chrome menu (C again or a click uses the piece shown, Tab cycles; key 1 retired); L opens the loadout screen (and closes it); M withdraws; U gets up or puts out the fire (both take the Action: when both are offered, U puts out the flames, which burn every turn; Get Up is a click on its own button). Standing rules unchanged: left-click attacks, right-click moves, Shift/Ctrl change floor, B interacts.
  - **Backlog:** limb damage (dismemberment, a knocked-out cyberlimb acting as a dismembered one) and the big Borgware (Linear Frames, Artificial Shoulder Mount, MultiOptic Mount, Sensor Array).
- Backlog (cyberware plan, 2026-11-10): the fashion, social and utility cyberware as possible expansions if social, recording or underwater systems arrive: Fashionware, AudioVox, Voice Stress Analyzer, the recorders (Audio Recorder, MicroVideo, Braindance Recorder, Shoulder Cam), radios (Radio Communicator, Radio Scanner/Music Player, Scrambler/Descrambler), detectors (Bug Detector, Radar Detector, Radiation Detector), Homing Tracer, Memory Chip, Chemical Analyzer, Gills, Independent Air Supply, Web Foot, Subdermal Pocket, Hidden Holster.
- Gig variety (owner-approved plan, 2026-11-28; waves 1-2 built): routing and offer hours, famous places, plot shapes (PlotGen), objective spots, site-sized opposition; terrain hazards (fire, water, radiation, toxic spills, falls, dark floors), opt-in timed windows (a bonus, never a loss), more street escorts, rival-crew and gang-war twists. Wave 3 (multi-stage gigs, chases) rejected. Stealth-only offers built then cut (owner, 2026-11-29: not wanted). Hazards turn up on ~10% of maps; raise data/gen/hazards.json chances if they feel rare.
- Weather pass (2026-11-10, built; awaiting the owner's look review): every gig with sky over it has weather (data/gen/atmospheres.json; Atmosphere, Weather, WeatherFx), not only tower bands. Odds from the official free Night City Weather supplement (NCW p.3: four seasonal 1d6 Current Conditions tables, Strange Weather on a 6), averaged over the year since the campaign has no calendar (HOUSE-RULE): clear 25%, overcast 29%, light rain 21%, heavy rain 8%, each Strange Weather row 1.7% (radioactive windstorm, ash storm, flooding, blood rain, acid rain, thunderstorm, inversion smog, cold snap or heat wave, dust storm, blackout); district leanings on top (Heywood Industrial's yellow smog about half its gigs, NC2045 p.256; the Outskirts' dust storms, NC2045 p.297; the Hot Zone's radioactive wind). Looks: rain streaks catching the neon, drifting ash and ice glints, blown dust, low haze over the open ground lit by the signs, wet streets with spreading puddles and rain rings, frost and black ice, standing flood water, lightning on the sky and the wet street; all over open sky only (indoors dry, hidden with the cutaway roofs), never the post palette or the play area's lights. Mechanics behind data (NCW p.4-5, GM's discretion; `effects` turns them off): -2 (inversion smog -4, blood rain -1) to Perception to see and to ranged attacks past 6 m out under the open sky, a heat wave's +2 armor penalty, a blackout's power outage; a round-tab line names them. The Outskirts dust storm scene event and the Weather Turns twist now play.
- Backlog (owner, 2026-11-10: "those all sound cool"): the guard complication rows (CPR core p.399 tables, data/rules/npcs.json `complications`) that roll but aren't played yet; each now logs "Not modelled yet, skipped" until it is. Lieutenant: 2 Human shield (the tactic: a guard grabs a bystander or crew member as cover; the shield kit already lands), 5 Dug in behind cover (the hold_cover tactic: they don't leave cover, fortify it), 7 Booby trap (a hidden explosive with a Perception DV15 spot and a Demolitions DV9 disarm), 8 They've studied your crew (the row has no fx yet: e.g. they counter the crew's best skill or role), 9 stare-down (Facedown on contact, and the reputation part), 10 Coordinated squad (the command tactic). Mini boss: 3 Teamwork (the Exec role ability, rank 3; the extra team member already arrives), 6 notorious (Reputation 5, feeding Facedown). Facedown and Reputation in combat are one shared piece of work.
- Weather (owner, weather review 2026-11-10): blackout cut (a real night blackout leaves too little to see, and the neon stayed lit); it rerolls. The Weather Turns callout is one line: "THE WEATHER TURNS" and what blew in ("An ash storm rolls in."). Rules effects stay on. Backlog: rain and thunder sounds; the job board showing the gig's weather.
- Backlog (owner, playtest of v0.10.1, 2026-11-10): legwork/intel gathering before a gig can reveal the target building's floor plan (its layout shown as known-but-unseen, like the dimmed fixer-intel floors), alongside the SPM legwork idea (complication or twist foreknowledge).
- Scene events and everyday life (owner verdicts, 2026-11-09, built):
  - **Scene events:** the street around a gig (SPM p.77-84 Random Encounters, all twelve tables in data/gen/scene_events.json; SceneEvent). Rolled when a gig starts, from its seed and the hour (about half the gigs); keyed by the lower of the place's and the district's Security Code (0-3 Combat Zone, 4-7 Moderate, 8-11 Corporate; badlands and the Outskirts district: Outskirts) and the clock (day 06-18, night 18-24, after midnight 00-06; a tower's sky wins). Spawnable rows use the existing systems (bystander crowds, witness sides, at-war gangs, the site's patrols, Trauma Team, a cyberpsycho with MaxTac, an outage, the alarm at 1); text rows log a line and may dress the street. Shown, not told (owner verdict 2026-11-09): one quiet log line at deploy, no callout or HUD line. A street fight doesn't put the site on alert; a gang war is neutral to the crew until the crew hits one of its own, and bystanders scatter from gunfire (run, hide indoors or cower, fewer the further off).
  - **Everyday life:** StreetLife gives bystanders something to do (vendors, queues, talkers, smokers, walkers, patrons in bars and clubs, office workers) and keeps them out of 1-wide ways, doorways and the objective's rooms; AmbientFx adds steam, litter, holo-ads, hazard lights, sky traffic, failing signs; district beds and far-off street sounds.
  - **Weather:** built in the weather pass (2026-11-10): the dust storm row plays.
- Tower weather (owner verdicts, 2026-11-09): all five moods, the outward crown signs, the darker hotel, the odds and the terracotta day dust approved. Moods no longer swap the frame's palette (owner: weather mustn't tint indoors); they change only the air outside (fog, sky, smog, the far city). Weather goes to every map in a dedicated weather-system pass with more effects than fog (owner: building it shortly).
- Single Player Mode (owner verdicts, 2026-11-09): build the Mission Builder, oracle, twists (about 10 rows first; not every gig gets one), all five new objectives over time, morale, clocks (visible dice pips with juicy animations), scene events plus more everyday events across maps, corpse loot (the book's tables but lower drop rates: not every enemy drops), and names/people with expanded lists. Later: legwork. Skip: Beat Chart arcs, capture instead of lost, rivals/loose ends, Quick and Dirty combat. The book's text stays in the scratchpad; cite as SPM p.<printed>.
- Night Market shop revamp (owner verdicts, 2026-11-09):
  - **Direction:** the dark web portal frame (address bar, category rail, filters, search and sort) around a list view only: the ledger's dense rows with quantity steppers, no cards or grid toggle (owner, revised). The cart is always open, with total, wallet-after and one checkout.
  - **Quality:** one entry per quality, as today.
  - **Item art:** none.
  - **One shop:** market and fixer stock together, market items badged, with a Market only filter.
  - **Flavour:** light, with plain wording: "available for N days" / "LAST DAY", not "node goes dark".
    Superseded (owner playtest 2026-11-11): stock, not days ("3 IN STOCK"); no filters on the rail
    (Market only, afford, owned are gone); a cart line is one row (name, − qty +, ×, price) with no tier,
    unit price, wallet-after or storage note.
  - **Poor quality:** never italic.
- Towers V1 (owner verdicts, 2026-11-09):
  - **Approved:** the night look, strip, lift, the fog and drop, the target's lift-only exit, the public sky lobby, the gate and pay, and the heights.
  - **Changes:** remove the cyan dashed storey outlines; make the band's exterior continuous with the facade below (the owner worried about an unrealistic transition); play some tower gigs by day.
  - **Next:** a skyscraper visual pass (per-tower colour identity, greebles, a richer skyline).
- Access-point way-finding (owner verdicts, 2026-11-08): all three on by default. Alt-held port icons are violet and the objective's triangle steps aside for them while Alt is held. A pulsing port LED on each access point, which comes in four models (desk terminal, wall access unit, wall jack box on a conduit, server pillar). An idle Netrunner's data lines run from every access point they sense, with packets flowing in to the runner. HOUSE-RULE: a Netrunner senses access points within Interface × 4 m in a straight line, through walls and seen or not (owner: a role-ability stat and straight-line distance instead of MOVE + run reach).
- Floor controls (owner-approved hybrid H1 + H3, built 2026-11-08): every building is cut on its own (FloorNav.slices: the selected unit's building at its floor, other crewed buildings at their crew's floor, the focused one at the floor stack's; the rest keep their roofs; outdoors never cut). One floor stack on the right (crew squares, seen-foe diamonds; ▲ SHIFT / ▼ CTRL key hints; where each crew member stands is on the Alt roster's cards, "BD PARLOR · 2") drives the focused building; a left-click on a building with nothing under the cursor focuses it (corner brackets + name tag), Home / Esc / the next crew turn hand it back. Shift / Ctrl view a floor up / down (alone; held, they repeat); PgUp/PgDn and [ ] stay. Shift+left-click no longer shoots cover (the attack stage's COVER does). Pointing into a building no longer opens it (crewless buildings keep their roofs unless focused). Shift+Wheel dropped (owner).
- Floor navigation (owner, 2026-11-08, after research of 25 games): no auto-floor-on-hover. Keep: lit stair step edges; Alt-held fire-escape/exit icons over stairs and external doors; one global floor-stack selector. Per-building slicing is needed but without per-building floor tabs (control scheme being explored). Explore seriously: highrise verticality via elevators with only some floors playable and a cross-section strip as navigator.
- Backlog (owner, 2026-11-07): Virus at the lowest floor (CPR core p.200 examples: disable a Black ICE, make a Control Node malfunction, delete Black ICE, halve floors...), and a netrunning pass on accessibility, readability and juice.
- Backlog (owner, 2026-11-06): Trauma Team and MAX-TAC need no clear landing zone: they rappel on cables or jump from the hovering AV onto any open square (replaces the walk-in-from-the-edge fallback and the landing-zone search).
- Descoped (owner, 2026-11-04): Playland by the Sea as gigs, multi-map operations and the Combat Zone's MIST are removed, not disabled. Playland's district and 52 locations stay in the world data as book facts (Campaign.NO_GIGS keeps jobs out); save v13 drops any operation in progress and its offers, returning van-held weapons to storage.
- NC2045 plan (owner, 2026-11-04): book-only factions (Valentinos, Wraiths, Kang Tao, Zetatech removed); compact district stat blocks converted by deriving the missing stats (BODY = Death Save, REF from INIT, WILL from the HP formula, weapon skills from COM #, the rest from the tier's core block; RULES-UNVERIFIED); security response time 1 minute ≈ 2 rounds (HOUSE-RULE pacing, the book leaves it to the GM, p.7); the Hardened complication tables + Utility Codes replace our invented twists; weapon licences/justice deferred; jobs stay in the Fixer Network room (the Afterlife is a map location). The books are never committed; numbers and short paraphrases with PDF-page cites only (NC2045 pdf p.N = printed p.N-1).
- Godot 4.7.2, GDScript, Forward+ renderer.
- Custom minimal test runner instead of an addon (no external dependency, fast headless).
- Rules data is generated from `docs/rules/*.md` by `tools/gen_rules_data.py` (skills, cyberware, roles); weapons/armor/crits are hand-written JSON verified against printed pages.
- Ranged defenders with REF 8+ dodge automatically whenever dodging lowers the hit chance (no prompt, keeps turns fast).
- At most one Critical Injury per attack, even if both the double-6 and Mortally Wounded triggers apply.
- Solo Damage Deflection reduces HP damage after armor and the head multiplier.
- HOUSE-RULE: unconscious melee targets get no Evasion; recruit loadouts are pared down from the book's gear lists.
- HOUSE-RULE cyberpsychosis episodes (approved): at EMP ≤ 2, check at the start of each combat turn: 5% at EMP 2, 15% at EMP 1, 30% at EMP 0. Episode = AI control for 1-2 turns, attacking the nearest target (friend or foe). Humanity < 0 = permanent AI control.
- Auto-dodge must be legible: the UI shows a "DODGE" callout/animation on the defender whenever the dodge choice is taken (attack result carries `dodged`). → M3.
- Backlog (scoped, not scheduled): full per-Role starting gear lists (p98-103) replacing the pared-down Recruit.LOADOUT; needs the inventory/gear system (M5+).
- Deferred within the rules core: Martial Arts special moves, weapon quality/attachments/special ammo, vehicles, Medtech/Tech Role Abilities (roadmap priority 2-3), non-core Roles.
- Rules coverage backlog (audit 2026-11-06, core-book combat actions p168-169 against src/core, encounter.gd and the HUD bar). In: Move, Run, Attack (Single, Aimed head/leg/held, Autofire, Suppressive, Shotgun Shell, melee, Brawling, Martial Arts damage), thrown grenades, Reload, Stabilize, draw (free), Ranged dodge (auto), Stealth/Perception, NET Actions, putting out fire, kit use, Electronics bypass and Jury-Rig as objective/role actions. Missing (not scheduled):
  - DONE 2026-11-06 **Grappling** (src/core/grapple.gd, Encounter grappling section, AI._grapple_first, HUD close-quarters bar X/Y/I/O/U/P with hover cards from data/rules/action_help.json, tests/unit/tactical/test_grapple.gd):
    **Grab** (p168, p177; DEX+Brawling both sides, ties to the defender; -2 to all Actions for both, Defender has no Move Action and is dragged by the Attacker's, no two-handed weapons for either; Release free, Escape/Break Hold an Action + won Grab roll vs the Attacker), **Choke** (BODY to HP, no armour or ablation; >1 HP taken below 0 → 1 HP + Unconscious; 3 successive Rounds → Unconscious), **Throw** (BODY to HP, ends it, target Prone in a free square beside the thrower), **Human Shield** (p169, p184; cover vs ranged attacks the holder sees except Aimed head shots, no dodge, corpse shield HP = BODY, dropping it an Action), **Get Up / Prone** (p168-169; Throw is the first source; GET UP on the bar, AI gets up). Not modelled: Grab's "take an object they hold" option; Iron Grip / Grab Escape Special Moves. RULES-UNVERIFIED calls are tagged in grapple.gd and encounter.gd (KO length 1 minute, choke landing exactly on 0, landing square, third-party reach, damage alone not ending it, area attacks ignoring a Human Shield, a long gun slung on Grab). Animation gap: no grapple, throw, prone or get-up clips in the library; the view holds a jab frame (holder), a flinch frame (held) and the death fall's last frame (Prone).
  - **Shields** (p168, p183): equip/drop an Action, interpose instead of dodging, shield HP. Gear data + a cover hook in Attack.preview.
  - **Hold Action** (p169): wait for a declared trigger or queue number. Needs an interrupt hook in Encounter.next_turn/move_to and an AI policy (overwatch-style).
  - **Throw an object** (p169, p177): thrown knives/melee weapons (DEX+Athletics, Grenade Launcher DV row, no SP halving). The grenade path generalises to it.
  - **Use an Object / stow** (p169-170): stowing a weapon or dropping a shield as an Action, picking up a dropped weapon (Aimed held-item makes them drop). Needs ground items.
  - **Use a Skill** (p169): only bespoke uses (bypass, tamper, jury-rig, stabilise). A generic skill action (e.g. Conceal/Reveal, Persuasion on a guard) needs per-skill effects; probably stays bespoke.
  - **Martial Arts Special Moves** (p179-180): Recovery, Disarming Combination, Counter Throw, Armor Breaking Combination, Bone Breaking Strike, Iron Grip, Grab Escape, Pressure Point Strike, Flying Kick. Per-turn hit tracking (which attacks hit whom) and Grab/Prone first.
  - **Non-Basic ammunition** (p344-347): the fx exist (turrets, complications' Incendiary) but the crew can't buy or load AP/Incendiary/Rubber/etc. Shop entries + a Reload choice of ammo type (no mixing, p170).
  - **Vehicles: Get into, Start, Maneuver** (p168-169; vehicle rules not in docs/rules): out of scope until vehicles exist (M8+).
  - **Facedown** (Reputation; page not in docs/rules, RULES-UNVERIFIED): COOL+Reputation contest before a fight. Complication `facedown` fx is skipped; needs Reputation in the meta and a pre-combat prompt.
  - **Hide** (Stealth as an active Action, p169 Use a Skill): stealth is a passive check while moving; no "hide in place" to break sight once seen. Needs a lose-track rule for alerted guards.
- M2 review page: `tools/map_viewer/` (build.py + template.html) turns an `export_maps.gd` dump into a comparison page. Reuse it for future generator reviews.
- HOUSE-RULE (pending review): guaranteed minimum Black ICE per zone (NetGen.MIN_ICE), because map content usually fills the 3d6 floor budget.
- Principle (user): the NET is not bound by the tabletop architecture rules. Keep the book's node types, DVs, Interface abilities and Black ICE stats for familiarity, but structure (floor order, 3d6 size, d10 branching, lobby table) is ours to redesign for video-game play. Current tree generator is a baseline, pending the Subnets/Graph decision.

### M2 review verdicts (user)
- Layouts: hybrid by site type — treemap for corporate, growth for clubs/squats/gang hideouts, BSP for warehouses/industrial.
- NET structure: a graph. Low security = simple subnets (zone clusters joined by firewalls); high security = complex graph (more subnets, loops, multiple routes, patrolling ICE). One generator, complexity scales with security.
- Physical access may skip some layers, but not 1:1: entry points are probabilistic, and some nodes/data are net-only (no physical shortcut reaches them).
- Black ICE from a per-site budget (security × gig threat) instead of the book's floor tables. Replaces the MIN_ICE stopgap.
- Cover: lighter by default, density varies by area/room type.
- Process: review artifacts must let the user record and save verdicts on the page itself.
- M2b review page: same URL as M2 (https://claude.ai/artifact/USi3z8E9Nzg5U8D4oiJpo3). Verdicts save to the page's db collection `verdicts` (one doc per decision key: choice, note, updated) — read them with ArtifactData list before acting on the review.

### M2b review verdicts (user)
- Cover density right (walls count as cover → M3: walls get HP by material, fences see-through).
- ICE budget right; tune later. NET complexity right; intro gigs even simpler → net_scale "intro".
- Jack-in: deterministic — each access point wired to one specific node → per-terminal port nodes.
- Site layouts: buildings fine, but need outdoor areas, multiple buildings, purpose-built scenes, larger maps → SceneGen (street block, megablock, shipyard, badlands, rail yard, corp campus).

### M2c review verdicts (user)
- Scene types approved; keep adding over time. Add verticality → roofs (hatch/ladder access), skybridges, footbridges over roads and rail.
- Scene size right for gigs; bigger city as a tech demo → city_district (4x3 blocks).
- NETs: mostly separate, sometimes linked; ~1.5-1.75x too complex → trimmed ~1.6x, related-structure links 30-50%.
- Ports approved; too busy in the viewer → hidden by default with per-hub counts.
- Walls/doors use the book's cover values (p182-183); fences stop movement, not bullets.

### M2d review verdicts (user)
- Verticality approved.
- NETs still big: not everything needs all security levels → per-site `levels`; rename levels L1, L2, L3… (display); not every building needs a NET → per-site `net_chance`; NETs should be impactful, not volume.
- Linked NETs as "sockets": a node pointing into the other NET; taking it moves the runner there.
- City district size fine but too grid-like → diagonal avenues, cut corners. Too much cover in roads → curb parking only; barriers rarer. Cars are rare in the Time of the Red.
- Asked what's missing → added windows, deployment zone, guard posts, explosive barrels; proposed lighting/stealth, civilians, sewers, vehicles, hazards, weather for prioritisation.
- One more generation pass before M3 (this M2e).

### M2e review verdicts (user)
- NETs right in size, but too many devices per hub → content in branches of ≤3 behind junction rings (graphs, readable).
- Sockets: make them bidirectional; hard to find → paired sockets, links more frequent.
- Break grids more, everywhere; think wider about Night City establishments; aim for parameters per neighbourhood → DistrictGen + 8 profiles (data/gen/districts.json), 13 new establishments + outdoor uses, footprint shapes, decay.
- Windows/deploy/posts/barrels approved. One more pass before M3 (this M2f).

### M2f review verdicts (user)
- NET branching: branch *down* a level (Y), not sideways within a level (T) → junction rings removed; a level with >4 items splits into small subnets, each behind its own firewall from a subnet one level up; L1 stays a single trunk; no same-level hub links.
- Sockets: only between nodes of the same level (no bypassing) → enforced.
- Profiles, establishments approved; shapes right; decay varies by neighbourhood (profile ranges).
- Start M3. (Missing-elements ranking still open: lighting/stealth, civilians, sewers, vehicles, hazards, weather.)
- M3a decisions: guards carry keys to their own security doors (the crew must hack or shoot them); doors stay open once walked through; rank-and-file guards skip cyberpsychosis episodes; AI steers by walking distance (bucket-queue Dijkstra), ~200 ms per turn on the cloud CPU.
- M3 playtest page: https://claude.ai/artifact/TYxEY3nRMqu1doZGhq8wQt (verdicts in its db collection `verdicts`, keys m3_*).

### M3 playtest verdicts (user)
- It runs. Next: visuals first, a huge overhaul per the spec; questions welcome.
- Guards spawned too far away → test on a much smaller map → `skirmish` scene (30×24), now the greybox default.
- UI too barebones → aim for Baldur's Gate 3 → view/hud.gd (party portraits, initiative strip, hotbar, tooltip, log, NET panel).
- Guards not in the turn order until they join the encounter → alert system (sight 15 sq, gunfire 12 sq, shout 8 sq).
- Show building interiors only when visible to squad members → Vision (cell sight; explored remembered and dimmed; guards drawn only in sight).
- M4a look review page: https://claude.ai/artifact/918gYH5UnmSbw4vCoovnEm (db collection `verdicts`, keys m4_*).

### M4a review notes (user, chat)
- The grid should only drive movement; render the scene as if it weren't on a grid (marching cubes if needed) → WorldBuilder (continuous walls, merged floors, marching squares, shaped props, off-grid clutter).
- Not one vertical slice: draw every floor and roof → XCOM-style near-side cutaway; skyline.
- Fonts generic, UI must be more stylised, no rounded elements → CutBox chamfered chrome, Jersey 10 + VT323, pixel portraits.
- Ask a subagent for visual improvements at least twice before the next approval → two critique rounds, both applied (see commits 9419a99, 1fa4f05).
- M4b review page: https://claude.ai/artifact/Vs8526BGY2RDEK7VpBKE8X (db collection `verdicts`, keys m4b_*). The M4a page's verdicts were never saved; its questions carry over.

### M4b-c chat notes (user)
- Two more critique rounds (3 and 4) applied; then smooth (non-blocky) character models.
- Lighting on squad models; portrait polish; a juice pass incl. combat; a game-feel review applied.
- Muzzle flashes: realistically large, very short-lived, weapon-specific; no laser-like trails for
  ballistic weapons → per-weapon flash profiles, travelling rounds, brass, smoke.
- Turn banner moved under the turn-order strip (style kept).
- Run Action: the owner thought CPR had none; the core book has it (p127 Actions table, "Run: take an
  additional Move Action"), so it stays rules-as-written and is now clickable, pending the m4c_run verdict.
- Cyberspace view: a stylised environment background (six styles to pick from) under a holographic
  NET showing only linked nodes, with firewalls blocking.
- Units blend in (no extra lighting, no rings or glows); only the active unit gets a white outline.
  ROUND / UNDETECTED top right. Turn-order portraits no longer stretch. Portraits rendered from 3D.
- Review page updated in place: https://claude.ai/artifact/Vs8526BGY2RDEK7VpBKE8X (new keys m4c_*).

### M4c review verdicts (user)
- Cyberspace: wireframe reads best → variants (crisp full-res default, blueprint, scan, pixel); keep the other
  styles for transitions and weapon/item/ability effects.
- Units blend in: right, but replace the white outline with an amber caret above the active unit → done.
- Portraits: shorter necks, more hair and face variation, no busy backdrop, softer light, smaller → done
  (facial realism is limited by primitive models; real character meshes come with the asset route).
- Combat feel: good so far, needs playtesting. Combat log → top right with hover-to-expand (done). Armour /
  Friday Night Firefight spot check: core resolution matches the book; not yet in play: Suppressive Fire,
  shotgun shells, melee/brawling, grenades, Medtech stabilisation.
- Run: keep (rules as written).
- Off-grid world: right direction. Add XCOM-style cover shields on hover while moving (done) and an
  inspector for material/stats (done as hold-Alt; the owner worried a dwell timer would be annoying).
- Palette: good; later, palettes vary by neighbourhood/zone (backlog).
- Camera orthographic; cutaway keep; HUD right direction.
- Assets: CC0 packs; main worry is stiff, unrealistic animation. Plan: Quaternius Universal Base Characters +
  Universal Animation Library (CC0, humanoid rig, glTF) retargeted in Godot. The itch.io download can't be
  scripted from the cloud container; owner to download and add (or share a Drive link).
- Next: VFX + motion (done in M4c), then characters/animation (b), then gameplay (c).

### M4d review verdicts (user, two rounds)
- Motion review page (videos of every clip and combat beat): https://claude.ai/artifact/Vs8526BGY2RDEK7VpBKE8X
- Round 1 → fixed: single-shot outcomes never played (rounding bug), destroyed cover redrawn, doors only
  opened after playback, flashes larger/brighter with light, barrel follows the aim point, blood spray and
  floor splats, deaths swapped/blended, pistols, smaller guns, flat sling, steady reloads, CPR compressions,
  stand to fire (never into own cover), cleaner cyberspace.
- Round 2 → fixed: guards seen "walking through walls" were on upper storeys above the cutaway (now hidden
  while moving there; the view lifts for guards firing from above); dying units drop their gun; dodge is a
  snap duck into the crouch; pistols held upright; cover breaks into debris that stays; cyberspace readable
  again without light rings. Found on the way: failed Death Saves now play a death; screen shake was
  unstable at low frame rates.
- Deferred with the owner's OK: the rifle reload's magazine (detaching mag, matching the left hand).
- Outfits: keep the painted clothes; modelled equipment later (M6+).

### Badlands (owner, overnight brief)
- "A sunset badlands scene to make sure we can handle more natural environments": per-scene looks (fixed
  sun, sky, rim, lamp strength, palette), a sunset palette without orange/yellow neon ramps (sunlit rock went
  garish), CC0 Stylized Nature models through the world shader (rocks rising into low cliffs, dead/twisted
  trees, scrub, grass, pebbles as decoration only), buttes on the horizon, off-map ground matched to fog.


### Overnight decisions (report to owner)
- Guards: CPR NPC tiers (Mook/Lieutenant/Mini Boss, p411-415, RULES-UNVERIFIED: read from a garbled
  extraction) on the p399 budget; balance check: AI crew of 3 beats an equal number of Mooks 12/12.
- HOUSE-RULES: melee reach covers diagonal neighbours; failed-gig rescue fee, clinic treatment price
  and hire price (Campaign.ECON) are placeholders. (The frag grenade, free armour patching, the Armory
  discount and the IP rubric were removed by the core-book-only ruling below.)
- Board is the main scene; dev flags still open the tactical view directly.
- Fresh-eyes review (subagent): fixed four bugs (jack-in range anchor, NET action validation, ICE/strain
  damage events, all-unconscious hang); its next-step list is on the review page.

### Overnight decisions, night 2 (report to owner)
- Stealth (M7): guards on posts face outward; HOUSE-RULE 120° view cone (VIEW_HALF_ANGLE 60) plus
  2-square all-round awareness; Perception vs Stealth with -4 in darkness ("obscured" task modifier) and
  -2 per 5 squares past 5; badlands counts as daylight; unalerted guards patrol after each crew turn; a
  guard who sees the crew and survives a turn calls it in; backup (HOUSE-RULE 3 rounds) enters at the
  entrance farthest from the crew.
- Objectives by gig kind: data theft = pull the File or clear the site; gang hit = eliminate (not done
  while backup is inbound, HOUSE-RULE); corp extraction = snatch: GRAB (an Action) the package in the
  target building's most secure zone, carry it to the deploy zone; a downed carrier drops it.
- Twists (35% of gigs, HOUSE-RULE): Heavy security (+1 security, pay ×1.25), Blackout (no lights),
  Shift change (alarm on round 6, pay ×1.15).
- Reputation is per fixer (security tiers and pay scale with that fixer's rep); overall street cred
  still gates market stock and board size.
- Night market: book list prices; items ≥ 500 eb cost +20% "via a fixer" (spec); stock gated by
  reputation (stand-in for p337 rolls); resale at half; two guns + one melee weapon per person.
  Salvage after a won gig: 25% of the downed opposition's gear list value. *(Superseded: the book's
  Night Market and storage, see "Owner ruling, part 2".)*
- Safehouse: Med Bay, Armory, Fixer Network, Training Room; two levels each (costs and effects in
  Campaign.FACILITIES). *(Superseded: rooms have no levels or effects.)*
- Ripperdoc: twelve pieces whose effects the rules already use, book foundations (p111-116), price
  includes surgery (p110), Humanity Loss rolled; therapy = 600 eb and a week (p230), crew rests meanwhile.
- Role perks (spec "short skill tree per Role"): two tiers × two choices for Solo, Netrunner, Medtech
  (data/rules/perks.json); tier 1 100 IP, tier 2 200 IP + Role Rank 5; Role Rank at 60 × new Rank (p411).
- Unit readability in bright scenes: left as is, per your "no glows under units" verdict; options on the
  review page.
- Medtech Medicine in play (p149-150): starting split 2 Surgery / 2 Pharmaceuticals (HOUSE-RULE);
  Speedheal and Stim via DOSE; doses per gig = Medical Tech Skill, made free in downtime; a gig = a day.
- Second fresh-eyes review: fixed the backup-arrival freeze, sellable cyber-claws, Overclock on the jack-in
  turn; one stealth roll per guard/sneaker/round (HOUSE-RULE); a call-in rouses every guard on site.
- Escalation: NCPD (Lieutenant + 2 Mooks) 8 rounds after backup if still fighting; backup = 1 + security
  Mooks. p399 baseline unchanged (10/12); with escalation a slow AI crew loses ~half → WITHDRAW from the
  deploy zone (gig fails, no rescue fee, anyone left behind is lost; HOUSE-RULE).
- Review page (night 2) republished at the same URL, keys m7_*.
- Tech Role (spec priority 3): Maker Rank 4 = 8 Specialty ranks, HOUSE-RULE split Field 3 / Upgrade 3 /
  Fabrication 2; RIG (U) jury-rigs an ally's worn armour to full for the gig (Maker-table DV by price,
  RULES-UNVERIFIED vs the p140 repair sidebar); workshop +1 SP armour upgrades between gigs (p148);
  Tech perks; Tech recruits for hire.
- Heat 0-10 (HOUSE-RULE): unseen gig -1, alarm +1, NCPD +2, +1 per 3 bodies, downtime episode +1; rest
  cools 1 per 2 days; heat raises twist odds (+4%/heat) and speeds NCPD (-1 round per 2 heat).
- Cyberpsychosis out of combat: after each gig, crew at risk roll the approved episode chance once; an
  episode hurts a crewmate 2d6 (never below 1 HP).
- Personal jobs: a fixer at rep 3+ sometimes offers one (security 3, double pay, +3 rep). HOUSE-RULE
  setups: 8% of gigs from a fixer at rep 0 are a hidden setup (heavy security, guards waiting); winning
  pays nothing and that fixer stops offering work.
- Review reels added: dose, rig, grab, backup, watch. tools/campaign_autoplay.gd runs the whole loop
  headless (AI crew) as a smoke test.
- Balance (pending owner review): site opposition lowered to crew × (0.5 + security) (was 1.5 + security);
  heavy twist pays ×1.5; a call-in rouses guards within 20 squares only; gentler heat. Evidence: headless
  campaign runs with an AI crew won 0 of 15 gigs. Caveat: the AI crew can't open locked doors or sneak,
  so most gigs stalled until backup/NCPD wore it down; it's a weak proxy for a player.
- Downtime assignments: Recover / Train (+6 IP/day, half healing) / Hustle (60 eb +10/rep per day, half
  healing, 1-in-10 days +1 heat).
- Escalation retuned after measuring (balance_autoplay -- --escalate): backup = security Mooks after 5
  rounds; NCPD only at security 2+, heavy twist, or heat 3+, 12 rounds after backup. With escalation on, an
  AI crew of 3 vs equal Mooks now wins 10/12 (was 2/12), matching the no-escalation baseline.

### Owner ruling: core-book systems only → done
"Use only systems from the core rulebook, don't invent your own." Removed, with what replaced them:
- Campaign heat (gig heat, daily cool-down, twist odds, faster NCPD, MaxTac at high heat): gone. In-gig
  alarm, backup and the NCPD escalation stay, driven only by the security doctrine data (min_security,
  rounds); MaxTac is no longer in any escalation (still callable for dev renders).
- Hustle and Train downtime: gone (no book rule earns eb or IP in downtime; IP come from the GM, p410).
  Downtime is Recover only (natural healing, p223).
- Armory discount: gone; the Armory is a plain room (future storage/loadout room), no levels.
- Frag Grenade: gone (the book has no basic grenade, p94/p344); new games start with empty storage.
- Free armour repair: replaced by Item Repair (p140): the crew's best TECH + Basic Tech rolls vs the
  Price Category DV at the halfway mark of the category's time (failure starts over); work carries over
  between rests; no materials cost listed.
- Addiction therapy with no roll: replaced by p229-230: a crew Medtech (not the patient) pays the 500eb
  materials, a week passes, TECH + Medical Tech vs DV15; failure wastes the week and materials; success
  cures it and that drug's addiction roll auto-fails for a year.
- IP rubric: replaced by the Group column of the p410 table (RULES-UNVERIFIED reading): failed 10,
  won with a crew member lost 20 ("barely"), won with everyone back 30 ("worked together well").
- Per-fixer rep, faction standing, crew-wide rep: replaced by per-character Reputation (p193). A won gig's
  deed Level = 2 x security - 1, +1 if backup was called (RULES-UNVERIFIED reading of the "who knows"
  table); it replaces a character's Reputation only if higher; the board and market gate on the crew's
  best Reputation. Save v5 migrates old saves (rep → each crew member's Reputation; frags and Armory
  levels refunded).
- Still invented and not covered by the ruling (flagged for the owner): setups/twists. (Training Room,
  Med Bay, Fixer Network, salvage, rescue fee and the no-check humanity therapy: removed, see below.)

### Owner ruling, part 2: storage, the book's Night Market → done (model half; screens next)
- Storage for everything: every purchase goes into safehouse storage (Campaign.stash, Items keys:
  kit "<section>/<id>", "weapon/<id>[@poor|@excellent]", "armor/<id>[@upgraded][@sp<N>]"); nothing is
  bought for someone and owning one never blocks another. The crew equip weapons (any number, in
  equip order; built-in cyberware weapons stay) and head/body armour from storage; the replaced piece
  goes back with its upgrade and ablation (repair only works on worn armour). Recruits arrive equipped.
  The old two-guns-plus-one-melee limit, resale at half and the +20% fixer markup are gone.
- Night Market (p337-339, data/rules/night_market.json): 1d6 twice for two categories, 1d10 listings
  each on the d100 columns, repeats rerolled, every Quality Rating of a weapon, a Cyberware Option brings
  its foundations; only items the game plays are on sale. HOUSE-RULE stock (owner playtest 2026-11-11,
  replacing the old 3 days and unlimited supply; save v22): each item not a staple has a stock rolled at
  opening by price (to 100eb 2d6, to 500eb 1d6, to 1,000eb 1d3, dearer 1); each day every piece left
  sells on a d6 of 4+; buying takes from it; at 0 it's gone; the market packs up when all of it has gone
  (or after 7 days) and the next is rolled. Staples never run out. HOUSE-RULE reading: a priced cyberware
  row (e.g. Neuralware Option of 500eb or less) is one type of goods, so one piece of it is on sale (a
  market's chrome is its rows plus their foundations). No Reputation gate
  (p337 gives no number). Cyberware on sale is installed free at the Ripperdoc (p338). Staples (owner's
  design): Teargas and Flashbang grenades are always available from the fixer.
- Removed: Med Bay +2 HP/day and clinic discount, Fixer Network +1 gig / earlier security, Training Room
  +5 IP (rooms have no levels; save v6 refunds levels at their build costs); salvage at 25% (the book has
  no loot rule; the Scavenger perk was removed (owner)); the 500eb rescue fee.
- Humanity therapy: p229-230 like Addiction Therapy: a crew Medtech (not the patient), a week, materials
  100eb (Standard, DV15, 2d6) or 500eb (Extreme, DV17, 4d6), TECH + Medical Tech; failure wastes both.

### Owner notes (morning after night 2) → done
- Badlands fog: out-of-sight terrain only dims (per-scene fog_sat/fog_cool/fog_dim; night scenes unchanged).
- Safehouse as a place: scenes/base.tscn is the main scene (3D warehouse in the pixel pipeline; rooms per
  facility, props by level, crew placed by downtime job and walking between rooms; click to upgrade).
- Netrunning focus: a playtester agent ran ~130 data gigs headless, an auditor checked every NET rule
  against docs/rules/cyber-net.md. Four batches of fixes (b34cfa7, 36ff9e6, 352f84d, ba0c5c0): NET/meat
  Action exclusivity, Jack In as a NET Action, held nodes lost on jack-out, dumps hit with met ICE, Programs
  (Sword, Armor), Slide, Pathfinder, the speed contest, every Black ICE effect, wound penalties on
  Interface, DV cap 12, walls block jack-in, every NET has a File, cameras that spot (and can be held in the
  NET or tampered with by hand, DV13 RULES-UNVERIFIED), patrolling ICE, firewall back-door, re-jack memory,
  Kraken cap, plug pull, NET panel with odds and a revealed-only route list.
  Completion (started at the terminal): sec1 12/24 → 24/24, sec2 21/24 → 19/24 (in 6 NET turns, was 16),
  sec3 10/24 → 16/24 (11 turns, was 22).
  HOUSE-RULES: ICE pins rather than chases; Kraken lock can't renew back to back; camera Perception 10,
  range 8.
- Cyberspace wireframe outline restored (4×4-averaged, brightness-relative edges).
- NET walk-in replays (crew walking to the terminal): sec1 11 → 18/24, sec2 16 → 18/24 (dipped to 11 when
  cameras first went live), sec3 5 → 7/24. Cameras retuned (6 squares, Perception 8, 90° cone facing
  away from the mount, tamper from 3 squares); allies can be passed through (HOUSE-RULE). Open: 4 of 72
  gigs put every target terminal behind locked security doors (shoot the door or come in through the
  NET elsewhere); guns, not ICE, are what down runners now.

### M7b: data-driven world (owner approved the approach)
- Catalogue review page: https://claude.ai/artifact/8TvGyfvdQcxBTKT8AqJVXB (verdicts in its db collection `verdicts`,
  one doc per item `cat_<section>_<id>`, plus `cat_factions__choice` and `cat_sites__choice` for the two open
  questions). Read them with ArtifactData list before acting.
- Open findings on that page: corps look alike (only sleeve colour differs); Maelstrom and MaxTac too dark at night;
  beige bystander jackets read as skin; small site types (shack, booths, ship, train) render as big blocks in raids.
- Rebuild it: `tools/catalogue.gd` (faction looks), greybox `--promo=1` shots with `--site=` / `--profile=`,
  `tools/catalogue_page.py <dir> <out.html> [notes.json]`.

