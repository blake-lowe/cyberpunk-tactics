class_name GameOverScreen
extends SafehouseScreen
## The campaign is over (Campaign.check_over: nobody on the crew is left and there's no money to
## hire another; owner approved 2026-11-29). In place of the safehouse: how it ended, the wall of
## the fallen, and the two ways on, NEW GAME (a fresh campaign in the same save slot) and TITLE.
## The save says it's over, so loading it comes back here.

signal new_game
signal to_title


func _init() -> void:
	show_back = false


func title() -> String:
	return "Campaign over"


func build_body(body: VBoxContainer) -> void:
	var top := UiKit.panel(Hud.RED, 18)
	top.name = "Over"
	body.add_child(top)
	var v := UiKit.vbox(10)
	top.add_child(v)
	v.add_child(UiKit.head("THE CREW IS GONE", 44, Hud.RED))
	v.add_child(UiKit.body(summary(camp), 17, Hud.TEXT))
	v.add_child(UiKit.body("Nobody is left to take a gig, and there isn't the money to sign a new crew. The campaign ends here.", 16, Hud.DIM))
	var wall := UiKit.vbox(6)
	wall.add_child(UiKit.label("THE WALL", 13, Hud.DIM))
	for f in camp.fallen:
		var row := UiKit.hbox(14)
		row.add_child(UiKit.label(String(f.get("name", "")).to_upper(), 16, Hud.TEXT))
		row.add_child(UiKit.label(String(f.get("role", "")).capitalize(), 14, Hud.DIM))
		row.add_child(UiKit.label("DAY %d" % int(f.get("day", 0)), 14, Hud.DIM))
		var g := String(f.get("gig", ""))
		if g != "":
			row.add_child(UiKit.label(g, 14, Hud.DIM))
		wall.add_child(row)
	if camp.fallen.is_empty():
		wall.add_child(UiKit.body("Nobody's name is on it.", 14, Hud.DIM))
	var p := UiKit.panel(Hud.CYAN, 12)
	p.add_child(UiKit.scroller(wall))
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(p)
	var bottom := UiKit.hbox(12)
	body.add_child(bottom)
	bottom.add_child(UiKit.spacer())
	var t := UiKit.button("TITLE", UiKit.NAV, func(): to_title.emit(), true, 17)
	t.custom_minimum_size = Vector2(180, 44)
	bottom.add_child(t)
	var n := UiKit.button("NEW GAME  ›", UiKit.PRIMARY, func(): new_game.emit(), true, 17)
	n.name = "NewGame"
	n.custom_minimum_size = Vector2(220, 44)
	bottom.add_child(n)


## "Day 12. 5 gigs played, 3 of the crew lost."
static func summary(c: Campaign) -> String:
	var g := int(c.over.get("gigs", c.gigs_done))
	var n := c.fallen.size()
	return "Day %d. %d gig%s played, %d of the crew lost." % [int(c.over.get("day", c.day)), g, "" if g == 1 else "s", n]
