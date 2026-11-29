# Cyberpunk RED: Lifepath (implementation reference)

Source: the core rulebook's Lifepath chapter (CPR core p.43-50). Each table below is the book's d10
table with our own short paraphrase of every row (never rulebook text): only the die positions and
the shape of each table are the book's. The game reads the generated data, `data/rules/lifepath.json`
(`python3 tools/gen_lifepath_data.py`; `tools/test.sh` fails when the two drift).

RULES-UNVERIFIED: these tables were written from memory of the chapter, not checked line by line
against the PDF. The page numbers per table are approximate (the chapter as a whole is p.43-50), and
a row's wording or position may be off by one. Check each against the book before milestone sign-off.

How the game uses it (src/meta/lifepath.gd, Lifepath): every recruit, and every crew member from
before Lifepaths, rolls one. The dossier on the HIRE tab shows its lines; a fixer knows only some of
them (data/gen/hiring.json). An Enemy can turn up on a gig against their faction or on their turf
(Campaign._enemy_hook, Twist row lifepath_complication). Everything else is flavour.

Format, read by the generator: a `### <table id> · <label shown in the game>` heading, a `cite:`
line, an optional `dice:` line (how many entries, default one), then the table. `d10` holds one
roll or a range (`1-2`); `id` is the data key; `text` is what the player reads; extra columns are
kept as data.

## Who they are

### origin · From
cite: CPR core p.44 (Cultural Origins; RULES-UNVERIFIED page)

HOUSE-RULE: the game does not roll this table: the recruit's origin is the row whose `cultures`
column holds the culture their name was drawn from (Names, data/gen/names.json), so a name and its
origin always agree. The die column is kept for reference.

| d10 | id | text | cultures |
|---|---|---|---|
| 1 | north_american | North American | anglo |
| 2 | latin_american | South or Central American | latino, lusophone |
| 3 | western_european | Western European | european |
| 4 | eastern_european | Eastern European | eastern_european |
| 5 | middle_eastern | Middle Eastern or North African | middle_eastern |
| 6 | african | Sub-Saharan African | african |
| 7 | south_asian | South Asian | south_asian |
| 8 | southeast_asian | Southeast Asian | southeast_asian |
| 9 | east_asian | East Asian | japanese, chinese, korean |
| 10 | pacific | Oceanian or Pacific Islander | pacific |

### personality · Personality
cite: CPR core p.44 (Your Personality; RULES-UNVERIFIED page)

| d10 | id | text |
|---|---|---|
| 1 | shy | Quiet, keeps secrets |
| 2 | rebel | Rebellious, antisocial, violent |
| 3 | arrogant | Arrogant, proud, aloof |
| 4 | moody | Moody, rash, headstrong |
| 5 | fussy | Picky, fussy, nervous |
| 6 | stable | Stable and serious |
| 7 | silly | Silly, scatterbrained |
| 8 | sneaky | Sneaky, deceptive |
| 9 | cerebral | Intellectual, detached |
| 10 | friendly | Friendly, outgoing |

### values · Values most
cite: CPR core p.45 (What Do You Value Most?; RULES-UNVERIFIED page)

| d10 | id | text |
|---|---|---|
| 1 | money | Money |
| 2 | honour | Honour |
| 3 | word | Keeping their word |
| 4 | honesty | Honesty |
| 5 | knowledge | Knowledge |
| 6 | vengeance | Vengeance |
| 7 | love | Love |
| 8 | power | Power |
| 9 | family | Family |
| 10 | friendship | Friendship |

### feelings · On people
cite: CPR core p.45 (How Do You Feel About Most People?; RULES-UNVERIFIED page)

| d10 | id | text |
|---|---|---|
| 1-2 | neutral | Takes them as they come |
| 3 | likes | Likes almost everyone |
| 4 | hates | Hates almost everyone |
| 5 | tools | People are tools to use |
| 6 | valued | Every person counts |
| 7 | obstacles | People are in the way |
| 8 | distrust | Trusts nobody |
| 9 | wipe_out | Would see them all gone |
| 10 | wonderful | People are wonderful |

## Where they come from

### family · Family
cite: CPR core p.46 (Original Background; RULES-UNVERIFIED page)

| d10 | id | text |
|---|---|---|
| 1 | corp_execs | Corporate executives |
| 2 | corp_managers | Corporate managers |
| 3 | corp_techs | Corporate technicians |
| 4 | nomads | A Nomad pack |
| 5 | gang | A gang that called itself family |
| 6 | combat_zoners | Combat Zoners |
| 7 | homeless | Homeless in the city |
| 8 | warren | Megabuilding warren rats |
| 9 | reclaimers | Reclaimers |
| 10 | edgerunners | Edgerunners |

### childhood · Raised
cite: CPR core p.46 (Childhood Environment; RULES-UNVERIFIED page)

| d10 | id | text |
|---|---|---|
| 1 | street | On the street, nobody watching |
| 2 | corp_suburb | In a safe corp suburb |
| 3 | nomad_road | On the road with a Nomad pack |
| 4 | nomad_sea | With Nomads who ran ships and planes |
| 5 | faded | In a faded neighbourhood fending off boosters |
| 6 | combat_zone | In the Combat Zone, in a gutted building |
| 7 | megabuilding | In a megabuilding warren |
| 8 | ruins | In a dead town the Reclaimers took |
| 9 | drift | On a floating city off the coast |
| 10 | tower | In a corp tower, high over the city |

### crisis · What broke
cite: CPR core p.46 (Family Crisis; RULES-UNVERIFIED page)

| d10 | id | text |
|---|---|---|
| 1 | betrayed | The family lost it all to a betrayal |
| 2 | mismanaged | The family lost it all to bad decisions |
| 3 | exiled | The family was driven out of home |
| 4 | jailed | The family was locked up; they alone got out |
| 5 | vanished | The family vanished; they are the last |
| 6 | killed | The family was killed; they alone lived |
| 7 | conspiracy | The family was tangled in a long conspiracy |
| 8 | scattered | The family scattered on bad luck |
| 9 | feud | An old feud hangs over the family |
| 10 | debt | They inherited the family's debt |

### goal · Life goal
cite: CPR core p.47 (Life Goals; RULES-UNVERIFIED page)

Every row starts with a verb, so a fixer's pitch can say "Wants to ..." before it.

| d10 | id | text |
|---|---|---|
| 1 | clear_name | Shake off a bad name |
| 2 | power | Take power and hold it |
| 3 | off_street | Get off the street, whatever it costs |
| 4 | hurt_back | Make whoever crosses them pay |
| 5 | forget | Bury the past and stay clear of it |
| 6 | hunt | Find the people who wrecked their life |
| 7 | rightful | Take back what is theirs |
| 8 | rescue | Save someone left behind |
| 9 | fame | Make a name the city knows |
| 10 | feared | Be feared and respected |

## The people in their life

### friends · Friend
cite: CPR core p.47 (Friends; RULES-UNVERIFIED page)
dice: d10-7

How many: roll 1d10 and take 7 off; zero or less is none (so 0-3). Each Friend rolls who they are.

| d10 | id | text |
|---|---|---|
| 1 | older_sibling | Like an older sibling |
| 2 | younger_sibling | Like a younger sibling |
| 3 | mentor | A teacher or mentor |
| 4 | partner | An old partner from work |
| 5 | ex_lover | An old flame, still close |
| 6 | old_enemy | An old enemy, now a friend |
| 7 | parent_figure | Like a parent |
| 8 | childhood | A childhood friend |
| 9 | street | Someone from the street |
| 10 | same_cause | Someone after the same thing |

### enemies · Enemy
cite: CPR core p.47-48 (Enemies; RULES-UNVERIFIED page)
dice: d10-7

How many: as Friends, 1d10 - 7. Each Enemy rolls who they are, what started it and what they can
bring (the three tables below). The book's two further enemy rolls (who was wronged, what to do
about it) are left out: the game has no use for them yet.

| d10 | id | text |
|---|---|---|
| 1 | ex_friend | an ex-friend |
| 2 | ex_lover | an ex-lover |
| 3 | relative | an estranged relative |
| 4 | childhood | a childhood enemy |
| 5 | employee | someone who once worked for them |
| 6 | boss | an old boss |
| 7 | coworker | a former partner |
| 8 | corp_exec | a corporate exec |
| 9 | official | a city official |
| 10 | booster | a boosterganger |

### enemy_cause · Cause
cite: CPR core p.48 (Enemies: what caused it; RULES-UNVERIFIED page)

| d10 | id | text |
|---|---|---|
| 1 | face | lost face over it |
| 2 | loss | a death between them |
| 3 | humiliation | a public humiliation |
| 4 | coward | called a coward |
| 5 | betrayal | a betrayal |
| 6 | turned_down | a turned-down offer |
| 7 | dislike | bad blood, no reason |
| 8 | love_rivals | rivals in love |
| 9 | business_rivals | rivals in business |
| 10 | frame | a frame-up |

### enemy_backing · Can bring
cite: CPR core p.48 (Enemies: what can they throw at you; RULES-UNVERIFIED page)

`people`: HOUSE-RULE, how many turn up with them when the Enemy shows on a gig (the Enemy counted).
`backed`: what stands behind them (none, a gang, a corp): it picks the Enemy's faction.

| d10 | id | text | people | backed |
|---|---|---|---|---|
| 1-2 | alone | comes alone | 1 | none |
| 3-4 | friend | brings a close friend | 2 | none |
| 5-6 | friends | brings a few friends | 3 | none |
| 7-8 | gang | has a whole gang behind them | 4 | gang |
| 9 | small_corp | has a small corp behind them | 3 | corp |
| 10 | big_corp | has a powerful corp behind them | 4 | corp |

### loves · Lost love
cite: CPR core p.48 (Tragic Love Affairs; RULES-UNVERIFIED page)
dice: d10-7

How many: 1d10 - 7, as Friends. Each rolls how it ended.

| d10 | id | text |
|---|---|---|
| 1 | accident | Died in an accident |
| 2 | vanished | Vanished without a word |
| 3 | fizzled | It just didn't work out |
| 4 | vendetta | A vendetta came between them |
| 5 | kidnapped | Was kidnapped |
| 6 | cyberpsycho | Lost their mind to chrome |
| 7 | suicide | Took their own life |
| 8 | killed | Killed in a fight |
| 9 | cut_out | A rival cut them out |
| 10 | locked_up | Locked up or exiled |
