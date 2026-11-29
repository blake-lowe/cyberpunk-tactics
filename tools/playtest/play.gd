extends SceneTree
## DEV ONLY play harness: a persistent game session a person (or an agent) drives turn by turn
## through the same entry points the screens and the HUD use: real key presses, clicks on the
## screens' buttons, the greybox's own click handlers for map squares. It prints what the player is
## shown (every visible label and button, the hover card, the log) and an ASCII map of what the
## crew can see. Run it under xvfb (tools/playtest/start.sh) so screenshots work; send commands
## with tools/playtest/send.sh. `help` lists the commands.
##
## Session files in --dir: cmd.txt (one command per line: "<id>\t<command>", appended by send.sh)
## and out.txt (each command's output between "## begin <id>" and "## done <id>").

const GB := preload("res://src/tactical/greybox.gd")
const TITLE := "res://scenes/title.tscn"
const BASE := "res://scenes/base.tscn"
const GLYPH_TILE := {0: " ", 1: ".", 2: "#", 3: "+", 4: ">", 5: "E", 6: ".", 7: "~", 8: ",", 9: "="}

var dir := ""
var cmd_path := ""
var out_path := ""
var read_upto := 0          ## commands already taken from cmd.txt
var queue: Array = []       ## [id, command] waiting
var cur_id := ""            ## the command running ("" none)
var cur_cmd := ""
var settle := 0             ## frames to wait before the command's report
var buf: Array[String] = [] ## the running command's output
var buttons: Array = []     ## the last `ui` dump's buttons, by index
var log_seen := 0           ## enc.log lines already printed
var last_enc: Object = null
var after: Callable         ## the report to print once the game settles
var poll_t := 0.0
var shot_dir := ""
var wait_frames := 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dir="):
			dir = a.get_slice("=", 1)
		elif a.begins_with("--speed="):
			Engine.time_scale = float(a.get_slice("=", 1))
	if dir == "":
		push_error("play.gd: --dir=<session dir> is required")
		quit(1)
		return
	cmd_path = dir.path_join("cmd.txt")
	out_path = dir.path_join("out.txt")
	shot_dir = dir
	if Engine.time_scale == 1.0:
		Engine.time_scale = 4.0
	SaveSlots.dir = "user://playtest/"   # never the player's own slots
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://playtest/"))
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_line("## harness up")
	f.close()
	change_scene_to_file(TITLE)


func _process(delta: float) -> bool:
	poll_t += delta / maxf(0.01, Engine.time_scale)
	if poll_t > 0.1:
		poll_t = 0.0
		_poll()
	if wait_frames > 0:
		wait_frames -= 1
		return false
	if cur_id != "":
		if not _ready():
			return false
		if settle > 0:
			settle -= 1
			return false
		if after.is_valid():
			var cb := after
			after = Callable()
			cb.call()
			if after.is_valid() or settle > 0 or wait_frames > 0:   # a step queued another wait
				return false
		_finish()
		return false
	if not queue.is_empty() and _ready():
		var q: Array = queue.pop_front()
		cur_id = String(q[0])
		cur_cmd = String(q[1])
		buf.clear()
		settle = 2
		_run(cur_cmd)
	return false


func _poll() -> void:
	if not FileAccess.file_exists(cmd_path):
		return
	var t := FileAccess.get_file_as_string(cmd_path)
	var lines := t.split("\n", false)
	while read_upto < lines.size():
		var l := lines[read_upto]
		read_upto += 1
		var i := l.find("\t")
		if i > 0:
			queue.append([l.substr(0, i), l.substr(i + 1)])


func _finish() -> void:
	var f := FileAccess.open(out_path, FileAccess.READ_WRITE)
	f.seek_end()
	f.store_line("## begin " + cur_id)
	for l in buf:
		f.store_line(l)
	f.store_line("## done " + cur_id)
	f.close()
	cur_id = ""


func p(s: String) -> void:
	buf.append(s)


## The game can take the next step: a scene is up and the gig view isn't playing events back.
func _ready() -> bool:
	var s := current_scene
	if s == null or not s.is_node_ready():
		return false
	if s is GB:
		var gv0 := s as GB
		if gv0.busy or gv0.enc == null:
			return false
	return true


func g() -> GB:
	return current_scene as GB if current_scene is GB else null


func base() -> BaseView:
	var s := current_scene
	if s is BaseView:
		return s
	if s != null:
		for ch in s.get_children():
			if ch is BaseView:
				return ch
	return null


# --- Commands -------------------------------------------------------------------------------

func _run(line: String) -> void:
	var a := Array(line.strip_edges().split(" ", false))
	if a.is_empty():
		return
	var c := String(a.pop_front())
	match c:
		"help": _help()
		"new": _new_game(int(a[0]) if not a.is_empty() else 1, int(a[1]) if a.size() > 1 else 1)
		"load": _load(int(a[0]) if not a.is_empty() else 1)
		"ui": after = func(): _ui(a.has("all"))
		"press", "click": _press(" ".join(a))
		"hoverbtn": _hover_btn(int(a[0]))
		"tap": _tap(" ".join(a))
		"key": _keys(a)
		"wait": wait_frames = int(a[0]) if not a.is_empty() else 30
		"speed": Engine.time_scale = float(a[0])
		"shot": _shot(String(a[0]) if not a.is_empty() else "shot")
		"camp": _camp()
		"room": _base_call("open_room", String(a[0]))
		"screen": _base_call("open_screen", String(a[0]))
		"close": _base_close()
		"expr": _eval(" ".join(a))
		"st", "status": after = func(): _status(int(a[0]) if not a.is_empty() else 14)
		"map": after = func(): _map_out(int(a[0]) if not a.is_empty() else -99, int(a[1]) if a.size() > 1 else 99)
		"units": after = _units
		"foes": after = _foes
		"log": after = func(): _log_all(int(a[0]) if not a.is_empty() else 30)
		"hover": _hover(a)
		"inspect": _inspect(a)
		"move": _click(MOUSE_BUTTON_RIGHT, a)
		"goto": _goto(a)
		"lclick": _click(MOUSE_BUTTON_LEFT, a)
		"aim": _aim(a, false)
		"attack": _aim(a, true)
		"tool": _gig_call("_on_hud", ["tool", String(a[0])])
		"hud": _gig_call("_on_hud", [String(a[0]), _arg(a.slice(1))])
		"view": _gig_call("_set_view_floor", [int(a[0])])
		"up": _gig_call("_on_hud", ["go_floor", 1])
		"down": _gig_call("_on_hud", ["go_floor", -1])
		"end": _keys(["SPACE"])
		"withdraw": _keys(["M"]); after = func(): _keys(["M"])
		"opts": after = _opts
		_: p("?? unknown command %s (help)" % c)
	if not after.is_valid() and g() != null and c not in ["expr", "camp", "help", "speed", "wait"]:
		after = _report


func _arg(a: Array) -> Variant:
	if a.is_empty():
		return null
	if a.size() == 1:
		return int(a[0]) if String(a[0]).is_valid_int() else String(a[0])
	return a.map(func(x): return int(x) if String(x).is_valid_int() else x)


func _help() -> void:
	p("""commands:
  new <seed> [slot]      start a new campaign (title screen's New Game, seeded)    load <slot>
  ui [all]               every visible label/button on screen; buttons get [n]
  press <n|text>         click button n (or the first whose text has <text>) with a real mouse click
  tap <text>             click the first label with <text> (cards, slots)
  hoverbtn <n>           hover button n (its tooltip)
  key <K> [K...]         press keys (F, R, B, SPACE, TAB, ESCAPE, SHIFT, CTRL, ...)
  shot <name>            screenshot to <dir>/<name>.png
  camp                   crew, money, stash, board summary (the top bar facts)
  room <id> / screen <id> / close   safehouse rooms (intel armory med_bay training bunks workshop) / screens
  st [r]                 gig status: HUD text, map within r squares of the active unit, units seen
  map [floor] [r]        ASCII map            units   seen units   foes  seen foes with the hover's hit chances          log [n]   last log lines
  hover x y [z]          the hover card for a square (move cost, hit chance, hazard)
  inspect x y [z]        Alt inspector card
  goto x y [z] [run]     right-click the furthest square on the way to x,y this turn reaches (run: Run too)
  move x y [z]           right-click a square (move; amber squares Run)
  aim x y [z] [mode]     open the attack stage, arm mode, hover the target: the preview
  attack x y [z] [mode]  ... and left-click it (modes: single autofire aim_head aim_leg aim_held suppress shell melee brawl cover)
  lclick x y [z]         left-click a square (tools: grenade, stabilize, ...)
  tool <id>              arm a tool (melee shell grenade stabilize grab break rig dose)
  hud <action> [arg]     a HUD action by name (interact, door, scan, jack_in, net <a>, net_move <id>, chrome_use, kit 0...)
  up / down              take the stairs (GO UP / GO DOWN)       view <floor>   look at a floor
  end                    end turn (Space)      withdraw   (M twice)
  opts                   move squares / run squares of the active unit
  expr <expr>            DEV: evaluate a GDScript expression (g, enc, camp)
  speed <s>              Engine.time_scale""")


func _new_game(seed_v: int, slot: int) -> void:
	Campaign.slot = slot
	Campaign.current = Campaign.new_game(seed_v)
	Campaign.current.save()
	change_scene_to_file(BASE)
	wait_frames = 20
	after = func(): _ui(false)


func _load(slot: int) -> void:
	var c := Campaign.load_from(SaveSlots.path(slot))
	if c == null:
		p("can't load slot %d" % slot)
		return
	Campaign.slot = slot
	Campaign.current = c
	change_scene_to_file(BASE)
	wait_frames = 20
	after = func(): _ui(false)


func _base_call(fn: String, arg: String) -> void:
	var b := base()
	if b == null:
		p("not in the safehouse")
		return
	b.call(fn, arg)
	wait_frames = 6
	after = func(): _ui(false)


func _base_close() -> void:
	var b := base()
	if b and b._screen:
		b._screen.closed.emit()
	wait_frames = 4
	after = func(): _ui(false)


func _gig_call(fn: String, args: Array) -> void:
	var gv := g()
	if gv == null:
		p("not in a gig")
		return
	gv.callv(fn, args)


# --- What the screen says ------------------------------------------------------------------

func _ui(all: bool) -> void:
	buttons.clear()
	var out: Array[String] = []
	_walk(root, 0, out, all)
	for l in out:
		p(l)


func _shown(n: Node) -> bool:
	if n is CanvasItem:
		var ci := n as CanvasItem
		if not ci.visible or ci.modulate.a < 0.05 or ci.self_modulate.a < 0.02:
			return false
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return false
	return true


func _walk(n: Node, depth: int, out: Array[String], all: bool) -> void:
	if not _shown(n):
		return
	if n is SubViewport:
		return
	if n is Control and not root.get_visible_rect().intersects((n as Control).get_global_rect()) and (n as Control).get_global_rect().size != Vector2.ZERO:
		return   # slid off screen (the Alt roster)
	var ind := "  ".repeat(mini(depth, 8))
	var d := depth
	if n is Control:
		var c := n as Control
		var s := ""
		if n is Button:
			var b := n as Button
			var t: String = String(b.get("title")) if b.get("title") != null else b.text
			if t == "" and b.get("glyph") != null:
				t = "(" + String(b.get("glyph")) + ")"
			var k: Variant = b.get("key")
			var pct: Variant = b.get("pct")
			s = "[%d] %s" % [buttons.size(), t.strip_edges().replace("\n", " ")]
			if k != null and String(k) != "":
				s += " <%s>" % k
			if pct != null and int(pct) >= 0:
				s += " %d%%" % int(pct)
			if b.disabled:
				s += " (off)"
			if b.toggle_mode and b.button_pressed:
				s += " (on)"
			if b.tooltip_text != "":
				s += "  {%s}" % b.tooltip_text.replace("\n", " / ")
			buttons.append(b)
		elif n is RichTextLabel:
			s = (n as RichTextLabel).get_parsed_text().strip_edges()
		elif n is Label:
			s = (n as Label).text.strip_edges()
		elif n is LineEdit:
			s = "<edit: %s>" % (n as LineEdit).text
		elif n.get_class() == "Control" and n.get_script() != null and n.get("tag") != null and n.get("hp") != null:   # Hud.Slot
			s = "{%s%s %d%%%s}" % ["> " if n.get("active") else "", String(n.get("tag")), roundi(float(n.get("hp")) * 100), " FOE" if n.get("foe") else ""]
		elif all and c.tooltip_text != "":
			s = "(tip) " + c.tooltip_text
		if s != "":
			out.append(ind + s.replace("\n", "\n" + ind + "  "))
		if n is PanelContainer:
			d += 1
	for ch in n.get_children():
		_walk(ch, d, out, all)


func _press(what: String) -> void:
	var b: Button = null
	if what.is_valid_int():
		var i := int(what)
		if i >= 0 and i < buttons.size() and is_instance_valid(buttons[i]):
			b = buttons[i]
	else:
		_ui(false)
		buf.clear()
		for x in buttons:
			var t: String = String(x.get("title")) if x.get("title") != null else x.text
			if t.to_lower().contains(what.to_lower()) and not x.disabled:
				b = x
				break
	if b == null:
		p("no such button (ui first)")
		return
	if b.disabled:
		p("(button is disabled; clicking anyway)")
	var sc: Node = b.get_parent()
	while sc != null and not (sc is ScrollContainer):
		sc = sc.get_parent()
	if sc != null:
		(sc as ScrollContainer).ensure_control_visible(b)
	wait_frames = 3
	after = func(): _click_button(b)


## A real mouse click on the button's centre (what's on top there gets it).
func _click_button(b: Button) -> void:
	if not is_instance_valid(b):
		p("(button went away)")
		return
	var at := b.get_global_rect().get_center()
	var vr := root.get_visible_rect()
	if not vr.has_point(at):
		p("(button is off screen at %s)" % at)
	var mv := InputEventMouseMotion.new()
	mv.position = at
	root.push_input(mv)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.pressed = down
		root.push_input(ev)
	wait_frames = 8
	after = func():
		if g() != null:
			_report()
		else:
			_ui(false)


## Click the centre of the first shown label whose text has `what` (cards and slots that take clicks).
func _tap(what: String) -> void:
	var found: Array = []
	_find_label(root, what.to_lower(), found)
	if found.is_empty():
		p("no label with " + what)
		return
	var l: Control = found[0]
	var at := l.get_global_rect().get_center()
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.pressed = down
		root.push_input(ev)
	wait_frames = 8
	after = func(): _ui(false)


func _find_label(n: Node, what: String, out: Array) -> void:
	if not out.is_empty() or not _shown(n) or n is SubViewport:
		return
	if n is Label and (n as Label).text.to_lower().contains(what):
		out.append(n)
		return
	for ch in n.get_children():
		_find_label(ch, what, out)


func _hover_btn(i: int) -> void:
	if i < 0 or i >= buttons.size():
		return
	var b: Button = buttons[i]
	var mv := InputEventMouseMotion.new()
	mv.position = b.get_global_rect().get_center()
	root.push_input(mv)
	wait_frames = 60
	after = func(): _ui(true)


func _keys(names: Array) -> void:
	for nm in names:
		var code := OS.find_keycode_from_string(String(nm))
		if code == KEY_NONE:
			p("unknown key " + String(nm))
			continue
		for down in [true, false]:
			var ev := InputEventKey.new()
			ev.keycode = code
			ev.physical_keycode = code
			ev.pressed = down
			Input.parse_input_event(ev)
	wait_frames = 4


func _shot(name: String) -> void:
	wait_frames = 10
	after = func():
		var img := root.get_texture().get_image()
		var path := shot_dir.path_join(name + ".png")
		img.save_png(path)
		p("saved " + path)


func _eval(src: String) -> void:
	var ex := Expression.new()
	var gv := g()
	var names := ["g", "enc", "camp", "tree"]
	if ex.parse(src, names) != OK:
		p("parse: " + ex.get_error_text())
		return
	var r: Variant = ex.execute([gv, gv.enc if gv else null, Campaign.current, self], null, true)
	p(str(r) if not ex.has_execute_failed() else "failed: " + ex.get_error_text())


func _camp() -> void:
	var c := Campaign.current
	if c == null:
		p("no campaign")
		return
	p("day %d · eb %d · gigs %d · slot %d" % [c.day, c.eb, int(c.get("gigs_done")) if c.get("gigs_done") != null else -1, Campaign.slot])
	for m in c.crew:
		p("  %s (%s r%d) hp %d/%d%s  wpn %s  kit %s  inj %s" % [m.display_name, m.role, int(m.get("role_rank")) if m.get("role_rank") != null else 0, m.hp, m.max_hp(),
			" DEAD" if m.dead else "", ", ".join(m.weapons.map(func(w): return w.display_name())), str(m.kit), str(m.injuries.map(func(i): return i.get("name", i.get("id", "?"))))])


# --- In a gig --------------------------------------------------------------------------------

func _cell(a: Array) -> Vector3i:
	var gv := g()
	var z: int = gv.enc.cur.pos.z if not gv.enc.cur.is_empty() else gv.view_floor
	if a.size() >= 3 and str(a[2]).is_valid_int():
		z = int(a[2])
	return Vector3i(int(a[0]), int(a[1]), z)


func _set_hover(v: Vector3i) -> void:
	var gv := g()
	gv.hover = v
	gv.mouse = Vector2(640, 300)
	gv._hover_bld = -1
	gv._on_hover_changed()
	gv._update_hover()


func _tip() -> String:
	var gv := g()
	var h: Hud = gv.hud
	if h._tip == null or not h._tip.visible:
		return "(no hover card)"
	return "%s\n%s" % [h._tip_head.text, h._tip_label.get_parsed_text()]


func _hover(a: Array) -> void:
	if g() == null or a.size() < 2:
		return
	_set_hover(_cell(a))
	after = func(): p(_tip())


func _inspect(a: Array) -> void:
	if g() == null or a.size() < 2:
		return
	var v := _cell(a)
	g()._inspect(v)
	after = func(): p(_tip())


func _click(btn: int, a: Array) -> void:
	var gv := g()
	if gv == null or a.size() < 2:
		p("usage: move x y [z]")
		return
	var v := _cell(a)
	_set_hover(v)
	p(_tip())
	var run: NetRun = gv._net_active()
	var t: Dictionary = gv._unit_at(v)
	match ClickIntent.of(btn, run != null, gv.tool, gv.cover_mode, not t.is_empty() and gv._targetable(t), -1, gv._aim_armed(), not t.is_empty() and not gv._targetable(t)):
		ClickIntent.MOVE: gv._click_move()
		ClickIntent.TOOL: gv._click_tool()
		ClickIntent.COVER: gv._click_attack(true)
		ClickIntent.ATTACK: gv._click_attack(false)
		var other: p("(click does nothing here: %s)" % other)


## The player's long walk: click as far along the path to x,y as this turn allows.
func _goto(a: Array) -> void:
	var gv := g()
	if gv == null or a.size() < 2:
		return
	var run := a.has("run")
	a.erase("run")
	var e := gv.enc
	var goal := _cell(a)
	var mo: Dictionary = e.move_options() if e.turn.can_move() else {}
	var ro: Dictionary = e.run_options() if run else {}
	var path: Array = e._with_locks(func(): return e.nav.path(e.cur.pos, goal, e.occupied(e.cur)))
	if path.is_empty():
		path = e._with_locks(func(): return e.nav.path(e.cur.pos, goal))
	var pick := Vector3i(-1, -1, -1)
	for v in path:
		if mo.has(v) or ro.has(v):
			pick = v
	if pick.x < 0:
		p("(no square on the way within reach; path %d long)" % path.size())
		return
	p("goto: %d,%d,%d (%d squares left on the path)" % [pick.x, pick.y, pick.z, path.size() - path.find(pick) - 1])
	_click(MOUSE_BUTTON_RIGHT, [pick.x, pick.y, pick.z])


func _aim(a: Array, fire: bool) -> void:
	var gv := g()
	if gv == null or a.size() < 2:
		return
	var mode := ""
	if a.size() >= 3 and not String(a[-1]).is_valid_int():
		mode = String(a.pop_back())
	if gv.stage != "attack":
		gv._on_hud("stage", "attack")
	if mode != "" and gv.atk_mode != mode:
		gv._on_hud("atk_mode", mode)
	var v := _cell(a)
	_set_hover(v)
	p(_tip())
	if fire:
		var t: Dictionary = gv._unit_at(v)
		if gv.tool != "":
			gv._click_tool()
		elif gv.cover_mode:
			gv._click_attack(true)
		elif not t.is_empty() and gv._targetable(t):
			gv._click_attack(false)
		else:
			p("(nothing to attack there)")


func _opts() -> void:
	var gv := g()
	if gv == null or gv.enc.cur.is_empty():
		return
	var e := gv.enc
	var mo := e.move_options() if e.turn.can_move() else {}
	var ro := e.run_options()
	p("move %d squares reachable, run %d more (squares left %d)" % [mo.size(), ro.size(), e.turn.squares_available()])
	_map_out(-99, 12, mo, ro)


## After an action: what changed (new log lines, toasts), then the status.
func _report() -> void:
	var gv := g()
	if gv == null:
		_ui(false)
		return
	_new_log()
	if gv.enc.state != "playing":
		p("== GIG OVER: %s" % gv.enc.state)
		_ui(false)
		return
	_status(10)


func _new_log() -> void:
	var gv := g()
	var e := gv.enc
	if e != last_enc:
		last_enc = e
		log_seen = 0
	for i in range(log_seen, e.log.size()):
		p("  | " + String(e.log[i]))
	log_seen = e.log.size()


func _log_all(n: int) -> void:
	if g() == null:
		return
	var e := g().enc
	for i in range(maxi(0, e.log.size() - n), e.log.size()):
		p("  | " + String(e.log[i]))


func _status(r: int) -> void:
	var gv := g()
	if gv == null:
		_ui(false)
		return
	_ui(false)
	p("-- turn: %s (team %s) round %d · view floor %d" % [gv.enc.cur.c.display_name if not gv.enc.cur.is_empty() else "-",
		str(gv.enc.cur.get("team", "-")), gv.enc.init.round_num, gv.view_floor])
	_map_out(-99, r)
	_units()


func _units() -> void:
	var gv := g()
	if gv == null:
		_ui(false)
		return
	var e := gv.enc
	var me: Vector3i = e.cur.pos if not e.cur.is_empty() else Vector3i.ZERO
	for u in e.units:
		var seen: bool = int(u.team) == 0 or e.vision.visible.has(u.pos)
		if not seen or u.get("fled", false) or u.get("carried", false):
			continue
		var d := Vector2(u.pos.x - me.x, u.pos.y - me.y).length()
		p("  %s %-18s %-14s hp %d/%d %s @%d,%d,%d  %.0fm%s%s" % [_ch(u), u.c.display_name.substr(0, 18), _who(u), u.c.hp, u.c.max_hp(),
			["ok", "light", "serious", "MORTAL", "dead"][u.c.wound_state()] if not u.c.dead else "DEAD", u.pos.x, u.pos.y, u.pos.z, d * 2.0,
			"" if int(u.team) == 0 or not e.is_guard(u) else (" alerted" if u.alerted else " calm"), (" " + String(u.broke)) if u.has("broke") else ""])
	for id in gv._last_known:
		var u: Dictionary = e.units[int(id)]
		if not e.vision.visible.has(u.pos) and not u.c.dead:
			var lk: Vector3i = gv._last_known[id]
			p("  ? %s last seen @%d,%d,%d" % [u.c.display_name, lk.x, lk.y, lk.z])


## The foes in sight with what hovering each would say: the hit chance per attack mode of the
## drawn weapon (Encounter.preview, as the target card), or why not.
func _foes() -> void:
	var gv := g()
	if gv == null or gv.enc.cur.is_empty() or int(gv.enc.cur.team) != 0:
		return
	var e := gv.enc
	var w: Weapon = e.cur.c.weapons[0] if not e.cur.c.weapons.is_empty() else null
	for u in e.units:
		if u.c.dead or not e.vision.visible.has(u.pos) or not gv._targetable(u):
			continue
		var parts: Array[String] = []
		if w != null:
			for md in Encounter.attack_modes(w):
				if gv.ATK_ENUM.has(md) and md != "cover":
					var pv := e.preview(u, w, gv.ATK_ENUM[md])
					parts.append("%s %s" % [md, ("%d%%" % roundi(pv.chance * 100)) if pv.ok else String(pv.reason)])
		p("  %s %s @%d,%d,%d hp %d/%d: %s" % [_ch(u), u.c.display_name, u.pos.x, u.pos.y, u.pos.z, u.c.hp, u.c.max_hp(), ", ".join(parts)])


func _who(u: Dictionary) -> String:
	var gv := g()
	var e := gv.enc
	if int(u.team) == 0:
		return "CREW " + String(u.c.role)
	if u.get("civ", false):
		return "civilian"
	if int(u.team) == Encounter.CAPTIVE:
		return "captive"
	return Hud.stance(e, int(u.team)).to_lower() + (" " + String(u.c.role) if String(u.c.role) != "" else "")


func _ch(u: Dictionary) -> String:
	var e := g().enc
	if int(u.team) == 0:
		var i := 0
		for o in e.units:
			if int(o.team) == 0:
				i += 1
				if o == u:
					return str(i)
	if u.c.dead:
		return "%"
	if u.get("civ", false):
		return "v"
	if int(u.team) == Encounter.CAPTIVE:
		return "H"
	if e.hostile(Encounter.CREW, int(u.team)):
		return String.chr(97 + int(u.id) % 26)   # a..z by unit id
	return "n"


## ASCII map of `floor` (-99: the active unit's / viewed floor) within `r` squares of the active unit.
## Only what the player knows: unexplored squares blank (blueprint floors show walls and doors).
func _map_out(floor: int, r: int, mo: Dictionary = {}, ro: Dictionary = {}) -> void:
	var gv := g()
	if gv == null:
		return
	var e := gv.enc
	var m := gv.m
	var me: Vector3i = e.cur.pos if not e.cur.is_empty() and int(e.cur.team) == 0 else Vector3i(m.w / 2, m.h / 2, gv.view_floor)
	var f := floor if floor != -99 else (me.z if not e.cur.is_empty() and int(e.cur.team) == 0 else gv.view_floor)
	var x0 := maxi(0, me.x - r)
	var x1 := mini(m.w - 1, me.x + r)
	var y0 := maxi(0, me.y - r)
	var y1 := mini(m.h - 1, me.y + r)
	var marks := {}
	for mk in e.obj.shown_marks(true):
		if mk.get("extract", false):
			continue
		var c: Vector3i = mk.cell
		marks[c] = String(mk.get("label", "OBJ"))
	var units := {}
	for u in e.units:
		if u.get("fled", false) or u.get("carried", false):
			continue
		if int(u.team) == 0 or e.vision.visible.has(u.pos):
			if not units.has(u.pos) or not u.c.dead:
				units[u.pos] = _ch(u)
	var lk := {}
	for id in gv._last_known:
		var u2: Dictionary = e.units[int(id)]
		if not e.vision.visible.has(u2.pos) and not u2.c.dead:
			lk[gv._last_known[id]] = "?"
	var devs := {}
	for d in m.devices:
		var dv := Vector3i(d.pos.x, d.pos.y, int(d.floor))
		if e.vision.explored.has(dv) or e.scanned.has(dv):
			devs[dv] = {"camera": "c", "terminal": "T", "turret": "Y", "door_lock": "", "access_point": "T"}.get(String(d.type), "d")
	var cov := {}
	for cv in m.cover:
		if int(cv.floor) == f:
			var cvv := Vector3i(cv.pos.x, cv.pos.y, f)
			if e.los.cover_hp.get(cvv, 0) > 0:
				cov[cvv] = "O" if bool(cv.get("thick", false)) else "o"
	var hdr := "   "
	var tens := "   "
	for x in range(x0, x1 + 1):
		hdr += str(x % 10)
		tens += str((x / 10) % 10) if x % 10 == 0 or x == x0 else " "
	p("floor %d (%s)  x %d..%d y %d..%d   [1-9 crew, a-z foes, n neutral, v civilian, H captive, %% body, ? last seen, * objective, X extract, # wall, + door / open ' L locked, > stairs, o/O cover, ^ hazard, c camera, T terminal, Y turret, : blueprint]" % [f, gv.floor_label(m, f) if m.floors > 0 else "", x0, x1, y0, y1])
	p(tens)
	p(hdr)
	for y in range(y0, y1 + 1):
		var row := "%2d " % (y % 100)
		for x in range(x0, x1 + 1):
			var v := Vector3i(x, y, f)
			var st := e.vision.state(v)
			var bp: bool = gv._blueprint.has(f)
			var ch := " "
			var tt := m.t(f, x, y)
			if st == 0 and not bp:
				ch = " "
			else:
				ch = GLYPH_TILE.get(tt, "?")
				if tt == TacMap.T.DOOR:
					ch = "L" if e.nav.locked.has(v) else ("'" if e.los.open_doors.has(v) else "+")
				if st == 0:   # the fixer's blueprint: layout only
					ch = ch if ch in ["#", "+", "'", "L", ">", "E"] else (":" if tt != TacMap.T.VOID else " ")
				else:
					if cov.has(v):
						ch = cov[v]
					if m.hazard(v) != "" or e.blacked_out(v):
						ch = "^"
					if devs.has(v) and devs[v] != "":
						ch = devs[v]
					if e.extract_cells.has(v):
						ch = "X"
			if mo.has(v):
				ch = "-" if ch == "." or ch == "X" else ch
			elif ro.has(v):
				ch = "=" if ch == "." or ch == "X" else ch
			if marks.has(v):
				ch = "*"
			if lk.has(v):
				ch = "?"
			if units.has(v):
				ch = units[v]
			row += ch
		p(row)
	for v2 in marks:
		p("  * %s @%d,%d,%d" % [marks[v2], v2.x, v2.y, v2.z])
	for v3 in e.extract_cells:
		if v3.z != f:
			p("  (extract zone is on floor %d)" % v3.z)
			break
