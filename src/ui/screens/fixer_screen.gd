class_name FixerScreen
extends SafehouseScreen
## The Fixer Network room: JOBS (the fixers' gig offers), HIRE (the fixers' word on recruits:
## an inbox and a dossier, Hiring) and the NIGHT MARKET:
## a web shop (MarketTab) selling the Night Market that's up (CPR core p.337-339) and the fixer's
## own stock (everything up to Premium, which needs no Night Market, p.385) in one list with a cart. Each item
## shows its Price Category (p.385). Every purchase, cyberware included, goes to safehouse storage;
## nothing is bought for a crew member and owning one never blocks buying another.

const OBJECTIVE_TEXT := {"data": "Steal the data, then get out",
	"eliminate": "Eliminate every hostile, backup included",
	"snatch": "Recover the package and get it to extraction",
	"assassinate": "Down the target before they escape, then get out",
	"rescue": "Free the captive and get them to extraction",
	"sabotage": "Plant a charge on the target machine, get clear, get out",
	"escort": "Get the client to the rendezvous alive",
	"defend": "Hold the room through every wave",
	"deliver": "Leave the package at the drop point, then get out",
	"plant": "Plant it by hand at the device, or from the NET",
	"distraction": "Raise the alarm, hold out, then get out"}

## A Security Code → tint, read from the crew's side: cool blue (low: a response rarely comes,
## NC2045 p.7) through teal to orange and hot red (high: it almost always does). No yellow or green:
## gold is selection's colour, green is health.
const CODE_RAMP := ["5f7cff", "4f88ff", "3d95ff", "17b5f2", "05d9e8", "2fd3bf", "ff9a3c", "ff7f2a", "ff5a3c", "ff3b4f", "ff1f55"]
## Faction names too long for a card line.
const SHORT_FACTION := {"san_luis_obispo_county_sheriff": "SLO SHERIFF", "norcal_cog_military_police": "NORCAL MP",
	"ncu_campus_security": "NCU SECURITY"}

signal take_gig(index: int)
signal take_timed(index: int)   ## the offer taken on the clock (its window and bonus: Campaign.accept)
## DEV ONLY: the CUSTOM GIG (DEV) card's form (CustomGigCard), developer mode only.
signal take_custom(form: Dictionary)

var focus_gig := -1   ## a job opened from the CITY map: JOBS scrolls to it and marks it gold
## DEV ONLY: the custom gig card's form, kept while the screen is open; a dev launch's gig flags
## (greybox's --setpiece, --objective, ...: CustomGig.from_flags) prefill it.
var custom_form := CustomGig.from_flags(OS.get_cmdline_user_args())
var focus_custom := "--focus=custom" in OS.get_cmdline_user_args()   ## review shots: JOBS opens scrolled to the custom card
var shop := {}   ## NIGHT MARKET: the shop's cart, filters and view while the screen is open (MarketTab.new_state)
## HIRE: the fixer's message open in the dossier (index into Campaign.pitches); review shots pick
## one with --pitch=<n>.
var pitch_sel := _flag_int("--pitch=", 0)


static func _flag_int(prefix: String, fallback: int) -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return int(a.substr(prefix.length()))
	return fallback


func room_name() -> String:
	return "FIXER NETWORK"


func title() -> String:
	return {"jobs": "Jobs", "hire": "Hire", "market": "Night Market", "city": "City"}.get(tab, "Fixer Network")


func tabs() -> Array:
	return [["jobs", "GIGS"], ["hire", "HIRE"], ["market", "NIGHT MARKET"], ["city", "CITY"]]


## CITY: the Night City map (CityTab): pick an offer to plot the drive; its pin or button opens it in JOBS.
func build_body(body: VBoxContainer) -> void:
	if tab != "jobs":
		focus_gig = -1
	match tab:
		"jobs":
			_jobs(body)
			_focus_job(body)
		"hire": _hire(body)
		"market": _market(body)
		"city":
			var city := CityTab.new().setup(camp)
			city.open_job.connect(func(i: int): focus_gig = i; tab = "jobs"; _build.call_deferred())
			body.add_child(city)


## The job picked on the CITY map: its card edged in gold and scrolled into view.
func _focus_job(body: VBoxContainer) -> void:
	var scs := body.find_children("*", "ScrollContainer", true, false)
	if focus_gig < 0 or scs.is_empty():
		return
	var sc: ScrollContainer = scs[0]
	var list := sc.get_child(0)
	if focus_gig < list.get_child_count():
		var card := list.get_child(focus_gig) as PanelContainer
		card.add_theme_stylebox_override("panel", CutBox.make(Color(0.07, 0.06, 0.02, 0.95), Hud.GOLD, 12, 0b0101, Hud.GOLD, 12))
		sc.ensure_control_visible.call_deferred(card)


# --- Jobs -----------------------------------------------------------------------------------

## What HIRE and the debrief say when nobody on the crew is left and the campaign goes on.
const WIPED_LINE := "The crew is gone. Sign someone new to keep going."


## Why the board can't be taken, and what to do: rest the wounded, or hire when nobody is left
## (playtest: after the whole crew flatlined it said "Rest in the Bunks first").
static func unfit_note(c: Campaign) -> String:
	if c.alive_crew().is_empty():
		return "Nobody's left on the crew. Hire someone new on the HIRE tab."
	return "Nobody on the crew is fit to work. Rest in the Bunks first."


func _jobs(body: VBoxContainer) -> void:
	var ready := camp.alive_crew().any(func(c): return c.can_act() and c.wound_state() < Combatant.Wound.MORTAL)
	var head := UiKit.hbox(12)
	head.add_child(UiKit.body("%d offers. Better gigs come with Reputation." % camp.board.size(), 15, Hud.DIM, false))
	body.add_child(head)
	if not ready:
		body.add_child(UiKit.body(unfit_note(camp), 16, Hud.RED))
	var list := UiKit.vbox(8)
	for i in camp.board.size():
		list.add_child(_gig_card(i, ready))
	if camp.board.is_empty():
		list.add_child(none("No offers today."))
	var card: Control = null
	if shows_custom():   # DEV ONLY: never offered without developer mode
		card = CustomGigCard.new().setup(camp, ready, custom_form)
		card.name = "CustomGig"
		(card as CustomGigCard).take.connect(func(f: Dictionary): take_custom.emit(f))
		list.add_child(card)
	var sc := UiKit.scroller(list)
	body.add_child(sc)
	if card and focus_custom:
		(func(): sc.scroll_vertical = int(card.position.y)).call_deferred()


## Is the dev-only custom gig card on JOBS? Only in developer mode (GameSettings.dev_mode).
static func shows_custom() -> bool:
	return GameSettings.dev_mode()


func _gig_card(i: int, ready: bool) -> PanelContainer:
	var g: Dictionary = camp.board[i]
	var p := UiKit.panel(Hud.CYAN, 12)
	var row := UiKit.hbox(18)
	p.add_child(row)
	var left := UiKit.vbox(4)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.6
	row.add_child(left)
	var t := UiKit.head(String(g.title), 30, Hud.TEXT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 100
	left.add_child(t)
	# Who's hiring (Mission Builder step 1, SPM p.28): the client behind the fixer; older offers name the fixer.
	var client := MissionBuilder.client_text(g)
	left.add_child(UiKit.label("Client: " + client if client != "" else "Fixer: " + String(g.fixer), 14, Hud.CYAN))
	var where := [Campaign.place_name(g), Campaign.district_name(g)].filter(func(s): return s != "")
	var drive := Travel.label(camp.travel_minutes(g))   # NC2045 p.18: from the safehouse district
	if drive != "":
		where.append(drive)
	left.add_child(UiKit.label(" · ".join(where), 12, Hud.DIM))   # place · district · drive; the hook is the blurb
	left.add_child(UiKit.rich(blurb_bbcode(g), 15))   # the focus item (SPM p.73) picked out in gold where the blurb names it
	var mid := UiKit.vbox(6)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(mid)
	mid.add_child(UiKit.body("★ " + String(OBJECTIVE_TEXT.get(Campaign.objective_for(g), "")), 15, Hud.TEXT))
	var need := camp.missing_role(g)
	if need != "":   # a job nobody on the crew can do (objectives.json needs_role): it can still be taken
		var nl := UiKit.label("NEEDS A %s · NONE ON THE CREW" % need.to_upper(), 14, Hud.RED)
		nl.name = "NeedsRole"
		mid.add_child(nl)
	if camp.when_label(g) != "":   # when the job is (Campaign.offer_hour), from today; the crew may put it off a day (reschedule)
		var when := UiKit.hbox(10)
		var wl := UiKit.label("WHEN  " + camp.when_label(g), 13, Hud.GOLD if camp.start_in_days(g) > 0 else Hud.CYAN)
		wl.name = "When"
		when.add_child(wl)
		if Campaign.can_reschedule(g):
			when.add_child(UiKit.button(Campaign.reschedule_label(g), UiKit.NEUTRAL, func(): if camp.reschedule(i): _build.call_deferred(), true, 12, true))
		mid.add_child(when)
	if g.get("famous", false):
		mid.add_child(UiKit.body("A famous place. The way in is lightly held, but its security still answers an alarm in full.", 14, Hud.GOLD))
	if g.has("intel"):   # paid for in information: the Oracle asked ahead (Campaign.foresee)
		var trouble := String(g.intel) == "trouble"
		mid.add_child(UiKit.body("Intel: expect a complication" if trouble else "Intel: it should run clean", 14, Hud.RED if trouble else Hud.GREEN))
	if g.get("unique", false):
		mid.add_child(UiKit.body("Personal gig from %s. Double pay." % String(g.fixer), 14, Hud.CYAN))
	for line in SetPieces.briefs(String(g.get("setpiece", ""))):   # the place's house rules (Totentanz: no fighting on the floor)
		mid.add_child(UiKit.body(line, 13, Hud.GOLD))
	if g.get("deadline") is Dictionary:   # a window the crew may take it on (TAKE ON THE CLOCK)
		mid.add_child(UiKit.label("WINDOW · %d ROUNDS" % int(g.deadline.rounds), 15, Hud.GOLD))
		mid.add_child(UiKit.body("Take it on the clock: done inside %d rounds pays +%s eb. Miss it and the bonus is gone and the response comes in force." % [int(g.deadline.rounds), UiKit.money(int(g.deadline.bonus))], 14, Hud.TEXT))
	var right := UiKit.vbox(6)
	right.custom_minimum_size.x = 240
	row.add_child(right)
	right.add_child(code_block(g, 17, 13))   # NC2045 p.7 Security Code
	right.add_child(UiKit.label("PAY", 12, Hud.DIM))
	right.add_child(UiKit.label("%s eb" % UiKit.money(int(g.pay)), 22, Hud.TEXT))
	var extra := MissionBuilder.payment_extra(g.get("payment", {}) if g.get("payment") is Dictionary else {})
	if extra != "":   # paid partly in information, a favour or goods (SPM p.28 step 4)
		var x := UiKit.body("+ " + extra, 14, Hud.GOLD)
		x.custom_minimum_size.x = 220
		right.add_child(x)
	var b := UiKit.button("TAKE THE GIG", UiKit.PRIMARY, func(): take_gig.emit(i), ready)
	right.add_child(b)
	if g.get("deadline") is Dictionary:   # opt in to the window: its bonus on top
		right.add_child(UiKit.button("ON THE CLOCK · +%s" % UiKit.money(int(g.deadline.bonus)), UiKit.NEUTRAL, func(): take_timed.emit(i), ready))
	return p


## An offer's blurb as BBCode with its focus item (SPM p.73: what the job is about) in gold, inline
## (owner verdict 2026-11-09: no "Focus:" line of its own). The pitch names the item by its label
## ("a tech prototype"), as "the tech prototype" or just "prototype" (MissionBuilder.item_slots):
## the first of those found, as a whole phrase, is coloured. A blurb that doesn't name it gets a
## short sentence that does.
static func blurb_bbcode(g: Dictionary) -> String:
	var text := String(g.get("blurb", ""))
	var fc: Dictionary = g.get("focus", {}) if g.get("focus") is Dictionary else {}
	if fc.is_empty() or String(fc.get("label", "")) == "":
		return UiKit.bb_escape(text)
	var gold := "[color=#%s]" % Hud.GOLD.to_html(false)
	var slots := MissionBuilder.item_slots(fc)
	for k in ["item", "the_item", "item_short"]:
		var at := phrase_at(text, String(slots[k]))
		if at >= 0:
			var n := String(slots[k]).length()
			return UiKit.bb_escape(text.left(at)) + gold + UiKit.bb_escape(text.substr(at, n)) + "[/color]" + UiKit.bb_escape(text.substr(at + n))
	var label := String(fc.label)
	return UiKit.bb_escape(text) + " It's about " + gold + UiKit.bb_escape(label) + "[/color]."


## Where phrase `w` first stands in `text` as whole words, any case (-1 none).
static func phrase_at(text: String, w: String) -> int:
	if w == "":
		return -1
	var from := 0
	while true:
		var at := text.findn(w, from)
		if at < 0:
			return -1
		var before := text.substr(at - 1, 1) if at > 0 else " "
		var after := text.substr(at + w.length(), 1) if at + w.length() < text.length() else " "
		if not _word_char(before) and not _word_char(after):
			return at
		from = at + 1
	return -1


static func _word_char(c: String) -> bool:
	return c != "" and (c.unicode_at(0) == 95 or c.is_valid_identifier() or c.is_valid_int())


## A gig's Security Code in two lines, tinted by the code: "SECURITY 4" over
## "GOLD DRAGONS · HARDENED LIGHT" (the site's own people when the code names nobody).
static func code_block(gig: Dictionary, big: int, small: int) -> Control:
	var c := SecurityCode.normalise(gig.get("security_code"))
	if c.is_empty():
		c = SecurityCode.from_level(int(gig.get("security", 1)), String(gig.get("faction", "")))
	var who := String(c.faction) if String(c.faction) != "" else String(gig.get("faction", ""))
	var col := code_colour(int(c.n))
	var v := UiKit.vbox(0)
	v.add_child(UiKit.label("SECURITY %d" % int(c.n), big, col))
	var how := ("HARDENED " if bool(c.hardened) else "") + String(c.intensity).to_upper()
	v.add_child(UiKit.label("%s · %s" % [short_faction(who), how] if who != "" else how, small, col.lightened(0.25)))
	return v


static func code_colour(n: int) -> Color:
	return Color(CODE_RAMP[clampi(n, 0, CODE_RAMP.size() - 1)])


## "NCPD", "WHITEWATER", "SLO SHERIFF": a faction short enough for a card line.
static func short_faction(id: String) -> String:
	if SHORT_FACTION.has(id):
		return SHORT_FACTION[id]
	var n := SecurityCode.faction_name(id).to_upper().trim_prefix("THE ")
	var paren := RegEx.create_from_string("\\(([A-Z0-9]+)\\)").search(n)
	if paren:
		return paren.get_string(1)
	if n.length() <= 12:
		return n
	var words := n.split(" ", false)
	return words[0] if words[0].length() >= 4 or words.size() < 2 else words[0] + " " + words[1]


# --- Hire -----------------------------------------------------------------------------------

## HIRE (owner verdict 2026-11-29, concept A, The Fixers Call): the fixers' word on recruits. Down
## the left an inbox, one message per fixer who sent word this turnover (Campaign.pitches); on the
## right the selected recruit's dossier: the fixer's message, who they are, their Lifepath lines
## (the ones the fixer doesn't know shown hidden until MEET THEM), what signing costs, and MEET,
## SIGN and PASS.
func _hire(body: VBoxContainer) -> void:
	pitch_sel = clampi(pitch_sel, 0, maxi(0, camp.pitches.size() - 1))
	if camp.wiped():   # nobody left: say so, and open on the word the crew can afford (Campaign.ensure_hire)
		body.add_child(UiKit.body(WIPED_LINE, 16, Hud.RED))
		if camp.sign_block(pitch_sel) != "" and camp.cheapest_pitch() >= 0:
			pitch_sel = camp.cheapest_pitch()
	var w := get_viewport_rect().size.x if is_inside_tree() else 1280.0
	var row := UiKit.hbox(12)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(row)
	var left := UiKit.vbox(8)
	left.custom_minimum_size.x = 300.0 if w < 1500.0 else 360.0
	row.add_child(left)
	var head := UiKit.hbox(8)
	head.add_child(UiKit.label("WORD FROM YOUR FIXERS · %d" % camp.pitches.size(), 13, Hud.CYAN))
	head.add_child(UiKit.spacer())
	var full := camp.crew.size() >= Campaign.CREW_MAX
	head.add_child(UiKit.label("CREW %d OF %d" % [camp.crew.size(), Campaign.CREW_MAX], 13, Hud.GOLD if full else Hud.DIM))
	left.add_child(head)
	var list := UiKit.vbox(8)
	for i in camp.pitches.size():
		list.add_child(_message(i))
	if camp.pitches.is_empty():
		list.add_child(none("No word from your fixers this time."))
	left.add_child(UiKit.scroller(list))
	left.add_child(UiKit.body(hire_footer(camp), 13, Hud.DIM))
	var col := UiKit.vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(_no_dossier() if camp.pitches.is_empty() else _dossier(pitch_sel, col))


## One fixer's message in the inbox: who sent it, their one line, where and what. The selected one
## edged in gold.
func _message(i: int) -> PanelContainer:
	var p: Dictionary = camp.pitches[i]
	var on := i == pitch_sel
	var card := UiKit.selected_panel(10) if on else UiKit.panel(Hud.CYAN, 10)
	var v := UiKit.vbox(3)
	card.add_child(v)
	var top := UiKit.hbox(6)
	top.add_child(UiKit.fit(UiKit.label("%s · FIXER %d" % [String(p.fixer), int(p.rank)], 14, Hud.GOLD if on else Hud.CYAN)))
	if bool(p.get("met", false)):
		top.add_child(UiKit.chip("MET", Hud.GREEN))
	v.add_child(top)
	v.add_child(UiKit.body("\"%s\"" % String(p.short), 14, Hud.TEXT))
	v.add_child(UiKit.body("%s · %s" % [String(p.role).capitalize(), Hiring.cap(String(p.venue))], 12, Hud.DIM))
	var idx := i
	UiKit.clickable(card, func(): pitch_sel = idx; _build())
	card.mouse_filter = Control.MOUSE_FILTER_PASS   # the wheel still scrolls the list
	return card


## The right-hand panel when nobody's been pitched.
func _no_dossier() -> PanelContainer:
	var p := UiKit.panel(Hud.CYAN, 18)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UiKit.vbox(8)
	p.add_child(v)
	v.add_child(UiKit.head("Nobody on offer", 30, Hud.DIM))
	var known := camp.contacts.size()
	v.add_child(UiKit.body("Your fixers send word of people looking for crew work when the board turns over: take a gig or rest a day and see who calls. Take gigs from new fixers and more of them will know your name.", 15, Hud.DIM))
	v.add_child(UiKit.label("%d FIXER%s IN YOUR CONTACTS" % [known, "" if known == 1 else "S"], 13, Hud.CYAN))
	return p


## The dossier for pitch `i`, in column `col`: as tall as it needs, MEET, SIGN and PASS right under
## it; when it is taller than the column, its middle scrolls and the buttons stay in view.
func _dossier(i: int, col: Control) -> PanelContainer:
	var p: Dictionary = camp.pitches[i]
	var r: Combatant = camp.recruits[i]
	var panel := UiKit.selected_panel(14)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var outer := UiKit.vbox(12)
	panel.add_child(outer)
	var inner := UiKit.vbox(12)
	var sc := UiKit.scroller(inner)
	sc.size_flags_vertical = Control.SIZE_FILL
	outer.add_child(sc)
	# The fixer's message, in their voice.
	var quote := UiKit.hbox(10)
	var bar := ColorRect.new()
	bar.color = Hud.CYAN
	bar.custom_minimum_size = Vector2(2, 0)
	quote.add_child(bar)
	var qv := UiKit.vbox(2)
	qv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qv.add_child(UiKit.body("\"%s\"" % String(p.pitch), 15, Color(Hud.TEXT, 0.9)))
	qv.add_child(UiKit.label("%s · %s" % [String(p.fixer), Hiring.cap(String(p.venue))], 13, Hud.CYAN))
	quote.add_child(qv)
	inner.add_child(quote)
	var cols := UiKit.hbox(22)
	inner.add_child(cols)
	# Who they are.
	var who := UiKit.vbox(8)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_stretch_ratio = 0.85
	cols.add_child(who)
	var top := UiKit.hbox(12)
	top.add_child(UiKit.portrait(portraits, r, 1000 + maxi(0, r.look_seed), 68))
	var nm := UiKit.vbox(0)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.add_child(UiKit.fit(UiKit.head(r.display_name, 30)))
	if r.real_name != "":
		nm.add_child(UiKit.fit(UiKit.label(r.real_name, 13, Hud.DIM)))
	nm.add_child(UiKit.label("%s · RANK %d" % [r.role, r.role_rank], 14, Hud.CYAN))
	var hr := UiKit.hbox(12)
	hr.add_child(UiKit.label("HP %d" % r.max_hp(), 14, Hud.GREEN))
	hr.add_child(UiKit.label("REP %d" % r.reputation, 14, Hud.GOLD))
	nm.add_child(hr)
	if risk_tag(r) != "":   # EMP low enough for episodes on a gig (Combatant.psychosis_tier, HOUSE-RULE odds)
		nm.add_child(UiKit.label(risk_tag(r), 14, Hud.RED))
	top.add_child(nm)
	who.add_child(top)
	who.add_child(stat_grid(r))
	var sk: Array = r.skills.keys().filter(func(k): return int(r.skills[k]) > 0)
	sk.sort_custom(func(a, b): return r.skill_base(a) > r.skill_base(b))
	who.add_child(UiKit.body(", ".join(sk.slice(0, 6).map(func(k): return "%s %d" % [String(RulesDB.skill(k).get("name", k)), r.skill_base(k)])), 14, Color(Hud.TEXT, 0.8)))
	var guns: Array = r.weapons.filter(func(x): return not x.builtin).map(func(x): return x.display_name())
	who.add_child(UiKit.body(", ".join(guns) if not guns.is_empty() else "No guns", 14, Hud.DIM))
	var chrome := Cyber.names(r.implants)
	if not chrome.is_empty():
		who.add_child(UiKit.body(", ".join(chrome), 14, Hud.VIOLET.lightened(0.35)))
	# What the fixer knows of their past.
	var life := UiKit.vbox(6)
	life.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(life)
	var met := bool(p.get("met", false))
	life.add_child(UiKit.label("LIFEPATH · %s" % ("AFTER THE MEETING" if met else "WHAT %s KNOWS" % String(p.fixer)), 13, Hud.DIM))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 5)
	for l in Hiring.dossier_lines(r, p):
		var k := UiKit.label(String(l.label), 12, Hud.DIM)
		k.custom_minimum_size.x = 96
		k.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		g.add_child(k)
		if bool(l.known):
			g.add_child(UiKit.body(String(l.text), 14, Hud.RED if String(l.kind) == "enemy" else Hud.TEXT))
		else:
			g.add_child(UiKit.body("????????", 14, Color(Hud.DIM, 0.45)))
	life.add_child(g)
	if met:
		var m: Dictionary = p.get("meet", {})
		var pr := Hiring.object_pronoun(p)
		life.add_child(UiKit.body(("%s read %s right." if bool(m.get("success", false)) else "%s got little out of %s.") % [String(m.get("by", "The crew")), pr],
			13, Hud.GREEN if bool(m.get("success", false)) else Hud.DIM))
	# What it costs, and what to do.
	var foot := UiKit.hbox(10)
	outer.add_child(foot)
	var cost := UiKit.rich("Signing [color=#%s]%s eb[/color] + %s's cut [color=#%s]%s eb[/color]" % [Hud.TEXT.to_html(false), UiKit.money(int(p.fee)),
		UiKit.bb_escape(String(p.fixer)), Hud.TEXT.to_html(false), UiKit.money(int(p.cut))], 14, Hud.DIM)
	cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(cost)
	var why := camp.sign_block(i)
	if why != "":
		var wl := UiKit.label(why, 13, Hud.GOLD)
		wl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foot.add_child(wl)
	var pr2 := Hiring.object_pronoun(p).to_upper()
	var mb := UiKit.button("MEET %s · 1 HOUR" % pr2, UiKit.NAV, Callable(), not met and Hiring.reader(camp.alive_crew()) != null)
	var do_meet := func() -> Array:
		var res := camp.meet(i)
		if not bool(res.get("ok", false)):
			return []
		return ["Read %s right" % pr2.to_lower(), Hud.GREEN] if bool(res.success) else ["Hard to read", Hud.GOLD]
	mb.pressed.connect(func(): _act_result(mb, do_meet))
	foot.add_child(mb)
	var nm2 := r.display_name
	var sb := UiKit.button(UiKit.price_text("SIGN", Hiring.cost(p)), UiKit.PRIMARY, Callable(), why == "")
	sb.pressed.connect(func(): act(sb, func(): camp.sign(i), "Signed %s" % nm2))
	foot.add_child(sb)
	var pb := UiKit.button("PASS", UiKit.NEUTRAL, Callable())
	pb.pressed.connect(func(): act(pb, func(): camp.pass_on(i), "Passed", Hud.DIM))
	foot.add_child(pb)
	var fit := func() -> void:   # the scroll area as tall as the dossier, up to what the column leaves
		if is_instance_valid(sc) and is_instance_valid(col) and is_instance_valid(foot):
			var room := col.size.y - foot.get_combined_minimum_size().y - 12 - 28
			sc.custom_minimum_size.y = minf(inner.get_combined_minimum_size().y, maxf(140.0, room)) if col.size.y > 0 else inner.get_combined_minimum_size().y
	inner.minimum_size_changed.connect(fit)
	col.resized.connect(fit)
	if is_inside_tree():
		fit.call_deferred()
	return panel


## The dossier's warning for a recruit at risk of cyberpsychosis episodes (Combatant.psychosis_tier:
## EMP 2 or lower), in plain words; "" for none.
static func risk_tag(r: Combatant) -> String:
	return "CYBERPSYCHOSIS RISK" if r.psychosis_tier() > 0 else ""


## Run `cb` (which returns [toast text, colour], or [] for nothing to say), rebuild, then toast at
## the button's place (act, with the message known only after the action).
func _act_result(b: Button, cb: Callable) -> void:
	var r := b.get_global_rect() if b.is_inside_tree() else Rect2()
	var out: Array = cb.call()
	refresh()
	if out.size() >= 2 and is_inside_tree():
		var marker := Control.new()
		add_child(marker)
		marker.position = r.position
		marker.size = r.size
		toast(marker, String(out[0]), out[1])
		marker.queue_free.call_deferred()


## The ten STATs in two rows of five (the book's stat block layout, p.412).
static func stat_grid(c: Combatant) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 0)
	for st in ["INT", "REF", "DEX", "TECH", "COOL", "WILL", "LUCK", "MOVE", "BODY", "EMP"]:
		var h := UiKit.hbox(3)
		h.add_child(UiKit.label(st, 11, Hud.DIM))
		h.add_child(UiKit.label(str(c.stat(st)), 13, Hud.TEXT))
		g.add_child(h)
	return g


# --- Night Market ---------------------------------------------------------------------------

## NIGHT MARKET: the shop (MarketTab; owner's verdict: the dark web portal with a list view and a
## cart). Its state, cart included, lives while the screen is open; a checkout saves and rebuilds.
func _market(body: VBoxContainer) -> void:
	if shop.is_empty():
		shop = MarketTab.new_state()
	var w := get_viewport_rect().size.x if is_inside_tree() else 1280.0
	var t := MarketTab.new().setup(camp, shop, w)
	t.name = "Market"
	t.bought.connect(refresh)
	body.add_child(t)


## The HIRE tab's footer: who sends word. Before the crew has worked for anyone (only the district's
## fixers it starts with, Campaign.starting_contacts), it doesn't claim fixers they've worked for
## (playtest 2: day 1 said so).
static func hire_footer(camp: Campaign) -> String:
	var known := Campaign.starting_contacts(camp.safehouse_district)
	var who := "The fixers who work your district" if camp.contacts.all(func(f): return f in known) else "Fixers you know or have worked for"
	return "%s send word when the board turns over. An offer stands until it turns over again." % who
