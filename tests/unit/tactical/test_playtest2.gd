extends TestCase
## Bugs found by the second bot playtest (2026-11-30), tactical side.


const GREYBOX := preload("res://src/tactical/greybox.gd")


func _job(kind: String, seed := 11) -> Encounter:
	var m := SceneGen.generate(seed, "lone_building", {"security": 2, "site": "corp_office"})
	var dice := Dice.new(7)
	var crew: Array[Combatant] = [Recruit.generate(dice, "solo", "edgerunner", "Vex"), Recruit.generate(dice, "netrunner", "edgerunner", "Patch")]
	return Encounter.setup(m, dice, crew, kind)


## END TURN after a ROF 2 weapon's first hit (Wolvers) left the attack stage armed, and the next
## crew member's turn opened on MELEE ATTACK · BRAWLING.
func test_the_attack_stage_closes_when_the_turn_ends() -> void:
	var e := _job("eliminate")
	var a: Dictionary = e.units[0]
	var b: Dictionary = e.units[1]
	var t1 := TurnState.begin(e.dice, a.c)
	t1.action_available = false
	t1.attacks_left = 1   # the second hit of a ROF 2 weapon
	assert_false(GREYBOX.attack_stage_over(a, t1, t1), "the same turn with an attack left keeps it armed")
	var t2 := TurnState.begin(e.dice, b.c)
	assert_true(GREYBOX.attack_stage_over(b, t2, t1), "a new crew member's turn starts on the main bar")
	t1.attacks_left = 0
	assert_true(GREYBOX.attack_stage_over(a, t1, t1), "spent")


## A mark that got away is `dead` to the rules (off the map) but the unit card read FLATLINED.
func test_an_escaped_unit_reads_got_away_not_flatlined() -> void:
	var e := _job("eliminate")
	var u: Dictionary = e.units[0]
	assert_eq(Hud.condition_word(u), "UNHURT")
	u.c.dead = true
	assert_eq(Hud.condition_word(u), "FLATLINED")
	u["fled"] = true
	assert_eq(Hud.condition_word(u), "GOT AWAY")
